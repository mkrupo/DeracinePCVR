"""Reproduce the private US 01.00 held-view night window on a clean Windows build."""
from datetime import datetime, timezone
import hashlib
import json
import math
import os
import re
from pathlib import Path
import statistics
import subprocess
import sys

from replay import FOV, LOG, captured_images, frame_times, route_samples, windows_powershell


def summarize(log):
    flips = frame_times(log)['flip']
    samples = [(flips[i] - flips[i-1]) / 1000 for i in range(4581, 4745)]
    if min(samples) <= 0:
        raise ValueError('Non-monotonic timestamps')
    samples.sort()
    return dict(count=len(samples), rate=1000/statistics.mean(samples),
                within_budget={str(hz): sum(x <= 1000/hz for x in samples) for hz in (60, 90, 120)},
                median=statistics.median(samples),
                p95=samples[math.ceil(.95 * len(samples))-1],
                p99=samples[math.ceil(.99 * len(samples))-1],
                over33=sum(x > 100/3 for x in samples), over50=sum(x > 50 for x in samples))


def validate_cache(log, mode):
    expected = {'0': '0', '1': '1', 'verify': '2'}[mode]
    if f'Sparse copy cache mode {expected}' not in log:
        raise ValueError('Missing or incorrect sparse copy mode')
    if mode == 'verify':
        checks = re.findall(r'Sparse verification calls=(\d+) hits=(\d+) mismatches=(\d+)', log)
        if not checks or 'Sparse range mismatch' in log or any(int(m) for _, _, m in checks):
            raise ValueError('Missing or failed sparse verification')
        calls, hits, _ = max((int(c), int(h), int(m)) for c, h, m in checks)
        if not 0 < hits <= calls:
            raise ValueError('Expected positive cache hits')
        return dict(calls=calls, hits=hits, mismatches=0)


def saves(home):
    files = {str(f.relative_to(home)): hashlib.sha256(f.read_bytes()).hexdigest()
             for f in home.rglob('MGS_*') if f.is_file()}
    if not any('MGS_GameData_' in k for k in files) or not any('MGS_SystemData' in k for k in files):
        raise ValueError('Missing replay checkpoint')
    return files


def main(lab, installation, game, recipe):
    build = Path(__file__).resolve().parents[2]
    modes = {'night-control': '0', 'night-cache': '1', 'night-verify': 'verify',
             'night-capture': '0', 'night-cache-capture': '1'}
    mode = modes[recipe]
    recording = lab / 'performance-captures/music-hall-night-exterior-menu-settle'
    route = lab / 'pcvr020-lab/night-fixed-view.txt'
    selector = lab / 'night-candidate.txt'
    trial = selector.read_text(encoding='ascii').strip() if mode == '1' and selector.is_file() else ''
    if trial == 'credits-decode':
        if recipe != 'night-cache' or not game.resolve().is_relative_to(lab.resolve()):
            raise ValueError('Credits check requires the separate lab game')
        movies = game / 'gameproject/content/movies'
        for name in ('staffroll_na.mp4', 'staffroll.mp4', 'staffroll_eu.mp4'):
            print(f'Checking {name}', flush=True)
            subprocess.run([str(build / 'build/win-x64/pcvr-movie-check.exe'),
                            str(movies / name)], check=True, timeout=600)
        return
    full = trial == 'quality-full-submit'
    resume = trial == 'chapter-continue'
    checkpoint = recording
    captures = (4530, 4750)
    if resume:
        if recipe != 'night-cache-capture':
            raise ValueError('Chapter Continue is a capture-only check')
        checkpoint = lab / 'performance-captures/chapter-continue'
        route = checkpoint / 'vr-route.txt'
        captures = (760, 2440, 3400, 4750)
    if sum(1 for _ in route_samples(route)) != 4820:
        raise ValueError('Expected 4820 inputs')
    if not game.resolve().is_relative_to(lab.resolve()):
        raise ValueError('Use the separate lab game')
    for item in ('eboot.bin', 'gameproject/content/paks/gameproject-ps4.pak'):
        if (game / item).samefile(installation / 'games/CUSA11919' / item):
            raise ValueError('Test game must be independent')
    home = checkpoint / 'initial-home'
    initial = saves(home)
    run = lab / 'performance-captures' / (datetime.now(timezone.utc).strftime('%y%m%d-%H%M%S') + '-' + recipe)
    print('Run folder', run, flush=True)
    env = {k: v for k, v in os.environ.items() if not k.startswith('SHADPS4_')}
    env['SHADPS4_SPARSE_COPY_CACHE'] = mode
    command = [windows_powershell(), '-NoProfile', '-NonInteractive', '-ExecutionPolicy', 'Bypass',
               '-File', build / 'tools/vr/replay.ps1', '-Installation', installation, '-Build', build,
               '-Game', game / 'eboot.bin', '-Run', run, '-StartingHome', home,
               '-Settings', recording / 'settings.txt', '-RecordedFov', recording / FOV,
               '-GraphicsProfile', 'quality', '-ReplayRoute', route, '-ReplayFrames', '4820',
               '-DepthAliasReuse', '1', '-FixedNight']
    capture = recipe.endswith('capture')
    if full or resume:
        early = capture
        command.extend(['-FullOutputTrial', 'early' if early else 'control'])
        if full:
            command.append('-FrameTrace')
        capture = True
    if capture:
        command.extend(['-CaptureFrames', ','.join(map(str, captures))])
    subprocess.run(command, env=env, check=True, timeout=600)
    log = (run / LOG).read_text(encoding='utf-8', errors='replace')
    if 'opening logo overlay enabled' not in log or 'VR route replay finished before frame 4821' not in log:
        raise ValueError('Missing logo skip or replay completion')
    if saves(run / 'pc-vr/user/home') != initial:
        raise ValueError('Copied save changed')
    if capture:
        completed = {int(n) for n in re.findall(r'Replay eye capture finished at frame (\d+)', log)}
        if not completed.issuperset(captures):
            raise ValueError('Missing stereo capture reports')
        captured_images(run, captures)
    report = dict(recipe=recipe, save_unchanged=True, build=json.loads(
        (run / 'pc-vr/build-info.json').read_text())['source_sha'],
        route_sha256=hashlib.sha256(route.read_bytes()).hexdigest())
    verification = validate_cache(log, mode)
    if verification:
        report['largest_thread_sample'] = verification
    if resume:
        report['trial'] = trial
    if full or resume:
        session = json.loads((run / 'pc-vr/diagnostics/latest.json').read_bytes())
        if (session['graphics'] != 'quality' or session['scale'] != '1.0' or
                session['msaa'] != '8' or session.get('flushDraws') != ('512' if early else None)):
            raise ValueError('Incorrect full output comparison profile')
    if full:
        times = frame_times(log)
        delay = [(times['flip'][i]-times['handover'][i])/1000 for i in range(4581,4745)]
        if min(delay) < 0:
            raise ValueError('Reversed timestamps')
        report['full_output'] = dict(early=early, handover_to_flip_ms=statistics.median(delay),
                                     p95_ms=sorted(delay)[math.ceil(.95*len(delay))-1])
    if full or (not capture and mode != 'verify'):
        report['flip_ms'] = summarize(log)
    text = json.dumps(report, indent=2)
    print(text)
    (run / 'report.json').write_text(text, encoding='utf-8')


if __name__ == '__main__':
    main(*map(Path, sys.argv[1:4]), sys.argv[4])
