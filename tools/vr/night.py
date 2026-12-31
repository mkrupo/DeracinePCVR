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


def submission_times(times):
    # The two signed intervals add to flip-to-flip time. A negative first interval
    # means that guest handover overlaps the preceding frame's presentation.
    flips, handovers = times['flip'], times['handover']
    before, after = [], []
    for i in range(4581, 4745):
        if i not in handovers or i not in flips or i-1 not in flips:
            raise ValueError(f'Incomplete frame interval at {i}')
        if handovers[i] > flips[i] or flips[i] <= flips[i-1]:
            raise ValueError(f'Reversed timestamps at {i}')
        before.append((handovers[i] - flips[i-1]) / 1000)
        after.append((flips[i] - handovers[i]) / 1000)
    return dict(handover_to_flip_ms=statistics.median(after),
                p95_ms=sorted(after)[math.ceil(.95 * len(after))-1],
                previous_flip_to_handover_mean_ms=statistics.mean(before),
                handover_to_flip_mean_ms=statistics.mean(after),
                overlapping_frames=sum(x < 0 for x in before))


def check_school_activity(log):
    # The 6360-frame corridor path can miss Continue. Its final three samples
    # then show only the menu (~291 draws, 19 dispatches), even on a clean exit.
    samples = re.findall(r'frame stats at [^\n]+? (\d+) draws, ([\d.]+) dispatches', log)
    tail = [(int(draws), float(dispatches)) for draws, dispatches in samples[-3:]]
    if len(tail) < 3 or all(draws < 800 and dispatches < 25 for draws, dispatches in tail):
        raise ValueError('School route may still be in the menu. Review both eyes before comparing.')
    return tail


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
    school = trial.startswith('school-')
    if school:
        if recipe != 'night-cache-capture' or trial not in {
                'school-current', 'school-031', 'school-stock', 'school-sparse',
                'school-no-reuse', 'school-no-depth', 'school-msaa2', 'school-msaa4',
                'school-trace', 'school-balanced', 'school-default'}:
            raise ValueError('Unknown school capture')
        mode = '0' if trial in ('school-031', 'school-stock') else '1'
    profile = {'school-balanced': 'balanced', 'school-default': 'default'}.get(trial, 'quality')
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
    frames = 4820
    msaa = '8'
    if school:
        checkpoint = lab / 'performance-captures/school-lighting'
        route = checkpoint / 'vr-route.txt'
        frames = sum(1 for _ in route_samples(route))
        if not 3400 <= frames <= 6500:
            raise ValueError('Unexpected school replay length')
        captures = (2440, 3300, *range(3500, frames - 100, 450), frames - 50)
        if trial.startswith('school-msaa'):
            msaa = trial[-1]
    elif sum(1 for _ in route_samples(route)) != 4820:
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
    if trial == 'school-trace':
        env.update(SHADPS4_DBG_TRACE_HMD_FRAMES='3930',
                   SHADPS4_DBG_DUMP_HMD_FRAMES='3950', SHADPS4_DUMP_WIDTH='640')
    command = [windows_powershell(), '-NoProfile', '-NonInteractive', '-ExecutionPolicy', 'Bypass',
               '-File', build / 'tools/vr/replay.ps1', '-Installation', installation, '-Build', build,
               '-Game', game / 'eboot.bin', '-Run', run, '-StartingHome', home,
               '-Settings', recording / 'settings.txt', '-RecordedFov', recording / FOV,
               '-GraphicsProfile', profile, '-ReplayRoute', route, '-ReplayFrames', str(frames),
               '-DepthAliasReuse', '0' if trial in ('school-no-reuse','school-no-depth') else '1', '-FixedNight']
    capture = recipe.endswith('capture')
    if school:
        command.extend(['-SchoolLighting', '-TrialMsaa', msaa])
        if trial == 'school-031':
            command.append('-Release031')
        if trial == 'school-no-depth':
            command.append('-NoShaderDepth')
    if full or resume or school:
        early = capture and trial not in ('school-031','school-stock','school-sparse')
        command.extend(['-FullOutputTrial', 'early' if early else 'control'])
        if full:
            command.append('-FrameTrace')
        capture = True
    if capture:
        command.extend(['-CaptureFrames', ','.join(map(str, captures))])
    subprocess.run(command, env=env, check=True, timeout=600)
    log = (run / LOG).read_text(encoding='utf-8', errors='replace')
    if 'opening logo overlay enabled' not in log or f'VR route replay finished before frame {frames+1}' not in log:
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
    if school:
        scale = {'balanced': '200', 'quality': '300'}.get(profile)
        if scale and f'render profile enabled at {scale}%' not in log:
            raise ValueError('Missing scaled render profile')
        if not scale and 'render profile enabled at' in log:
            raise ValueError('Unexpected override on Default')
        if 'loading overlay enabled' not in log:
            raise ValueError('Missing school profile')
        if frames == 6360:
            report['final_draws_and_dispatches'] = check_school_activity(log)
        report['input_home'] = initial
        report['route_frames'] = frames
        report['capture_frames'] = captures
        report['harness'] = subprocess.check_output(
            ['git', 'rev-parse', 'HEAD'], cwd=build, text=True).strip()
        report['exe_sha256'] = hashlib.sha256((run / 'pc-vr/shadPS4.exe').read_bytes()).hexdigest()
        reuse = 'disabled' if trial in ('school-no-reuse', 'school-no-depth') else 'enabled'
        if 'Depth alias reuse ' + reuse not in log:
            raise ValueError('Incorrect depth pool state')
    verification = None if trial == 'school-031' else validate_cache(log, mode)
    if verification:
        report['largest_thread_sample'] = verification
    if resume or school:
        report['trial'] = trial
    if full or resume or school:
        session = json.loads((run / 'pc-vr/diagnostics/latest.json').read_bytes())
        if school and (session['source'] != report['build'] or session.get('sparseCache') != mode
                       or session['status'] != 'Normal' or session['version'] != '01.00'):
            raise ValueError('Unexpected school replay session')
        if (session['graphics'] != profile or session['scale'] != '1.0' or
                session['msaa'] != msaa or session.get('flushDraws') != ('512' if early else None)):
            raise ValueError('Incorrect full output comparison profile')
    if full:
        report['full_output'] = dict(early=early, **submission_times(frame_times(log)))
    if full or (not capture and mode != 'verify'):
        report['flip_ms'] = summarize(log)
    text = json.dumps(report, indent=2)
    print(text)
    (run / 'report.json').write_text(text, encoding='utf-8')


if __name__ == '__main__':
    main(*map(Path, sys.argv[1:4]), sys.argv[4])
