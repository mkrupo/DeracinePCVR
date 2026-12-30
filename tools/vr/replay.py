#!/usr/bin/env python3
"""Replay a named local VR recording, optionally profiling the final flower grab."""

import argparse
from contextlib import contextmanager, nullcontext
from datetime import datetime
import errno
import json
import math
import os
from pathlib import Path
import re
import shutil
import statistics
import subprocess
from tempfile import TemporaryDirectory, mkdtemp


TRACE = re.compile(r'VR frame trace: frame=(\d+) stage=(handover|flip) t_us=(\d+)')
GRAPHICS_WORK = re.compile(r'VR signal trace: stage=graphics_work queued_us=\d+ begin_us=(\d+) end_us=(\d+)')
GRAPHICS_BUILD = re.compile(r'VR signal trace: stage=graphics_build begin_us=(\d+) end_us=(\d+)')
VULKAN_GRAPHICS_CREATE = re.compile(r'VR signal trace: stage=graphics_vulkan_create '
                                    r'begin_us=(\d+) end_us=(\d+)')
SHADER_MODULE = re.compile(r'VR signal trace: stage=shader_module shader_stage=(\w+) hash=0x[0-9a-f]+ '
                           r'perm=\d+ begin_us=(\d+) end_us=(\d+) patch_us=(\d+)')
SHADER_PHASES = re.compile(r' translate_begin_us=(\d+) translate_end_us=(\d+) spirv_end_us=(\d+) '
                           r'module_begin_us=(\d+) module_end_us=(\d+)')
TRANSLATION_TRACE = re.compile(r' translation_checkpoints_us=((?:\d+,){7}\d+)')
TRANSLATION_PHASES = ('Instruction decoding', 'Control flow graph and pools', 'Structured shader IR',
                      'SSA preparation and rewrite', 'Early IR passes', 'User data flattening',
                      'Resource tracking', 'Final IR passes')
LOG = Path('pc-vr/user/log/shad_log.txt')
FOV = Path('pc-vr/user/vr_headset_fov.json')
ENGINE = Path('gameproject/saved/config/ps4/engine.ini')
PROFILE = b'[SystemSettings]\r\nr.ScreenPercentage=300\r\n'
PHASES_US = {'before': (-2_000_000, -500_000),
             'grab': (-250_000, 500_000),
             'after': (1_000_000, 3_000_000)}


def route_samples(path):
    with path.open(encoding='ascii') as stream:
        if stream.readline().strip() != 'SHADPS4_VR_ROUTE_V1':
            raise ValueError(f'Unexpected VR route header in {path}.')
        for frame, line in enumerate(stream, 1):
            fields = line.split()
            if len(fields) != 47 or fields[0] != str(frame):
                raise ValueError(f'Incomplete sample at frame {frame} in {path}.')
            yield frame, tuple(bool(int(fields[i]) & 2) for i in (29, 45))


def inspect_route(recording):
    if not (recording / 'initial-home').is_dir() or not (recording / 'settings.txt').is_file():
        raise ValueError(f'The recording needs its starting save and settings in {recording}.')
    previous = (False, False)
    last_frame = 0
    last_grab = None
    for frame, grips in route_samples(recording / 'vr-route.txt'):
        for hand, pressed in enumerate(grips):
            if pressed and not previous[hand]:
                last_grab = frame
        previous = grips
        last_frame = frame
    if not last_frame:
        raise ValueError(f'The recording has no frames in {recording}.')
    return last_frame, last_grab


def read_routes(lab):
    path = lab / 'vr-routes.json'
    return json.loads(path.read_text(encoding='utf-8-sig')) if path.is_file() else {}


def select_route(lab, name):
    try:
        path = (lab / read_routes(lab)[name]).resolve()
    except KeyError:
        raise ValueError(f'No recording named {name!r} in {lab / "vr-routes.json"}.') from None
    if not path.is_dir():
        raise ValueError(f'The recording {name!r} is missing at {path}.')
    return path


def frame_times(log):
    times = {'handover': {}, 'flip': {}}
    for line in log.splitlines():
        match = TRACE.search(line)
        if match:
            frame, stage, timestamp = match.groups()
            key = int(frame)
            if key in times[stage]:
                raise ValueError(f'Duplicate {stage} timestamp for frame {key}.')
            times[stage][key] = int(timestamp)
    return times


def summarize(times, grab, stop_before_frame=None):
    report = {}
    for stage, samples in times.items():
        if grab not in samples:
            raise ValueError(f'Missing {stage} timestamp for grab input frame {grab}.')
        zero = samples[grab]
        if min(samples.values()) > zero - 2_000_000 or max(samples.values()) < zero + 3_000_000:
            raise ValueError(f'Insufficient {stage} samples on either side of the grab.')
        report[stage] = {}
        for phase, (begin, end) in PHASES_US.items():
            deltas = sorted((timestamp - samples[frame - 1]) / 1000
                            for frame, timestamp in samples.items()
                            if frame - 1 in samples and begin <= timestamp - zero < end
                            and (stop_before_frame is None or frame < stop_before_frame))
            if len(deltas) < 3 or deltas[0] <= 0:
                raise ValueError(f'Incomplete {stage} timings for the {phase} phase.')
            report[stage][phase] = {
                'frames': len(deltas),
                'median_ms': round(statistics.median(deltas), 3),
                'p95_ms': round(deltas[math.ceil(0.95 * len(deltas)) - 1], 3),
                'max_ms': round(deltas[-1], 3),
            }
    return report


def covered_us(spans):
    end_of_union = 0
    elapsed = 0
    for begin, end in sorted(spans):
        elapsed += max(0, end - max(begin, end_of_union))
        end_of_union = max(end_of_union, end)
    return elapsed


def analyze_compile_trace(log, start_frame, end_frame):
    flips = frame_times(log)['flip']
    gaps = {frame: timestamp - flips[frame - 1] for frame, timestamp in flips.items()
            if start_frame <= frame <= end_frame and frame - 1 in flips}
    if not gaps or min(gaps.values()) <= 0:
        raise ValueError('The selected frames need consecutive, increasing flip timestamps.')
    frame = max(gaps, key=gaps.get)
    start, stop = flips[frame - 1], flips[frame]

    lists = []
    builds = []
    pipeline_creates = []
    shaders = []
    for line in log.splitlines():
        if '(shadPS4:GpuCommandProcessor)' not in line:
            continue
        if match := GRAPHICS_WORK.search(line):
            begin, end = map(int, match.groups())
            if begin < stop and end > start:
                lists.append((begin, end))
        elif match := GRAPHICS_BUILD.search(line):
            builds.append(tuple(map(int, match.groups())))
        elif match := VULKAN_GRAPHICS_CREATE.search(line):
            pipeline_creates.append(tuple(map(int, match.groups())))
        elif match := SHADER_MODULE.search(line):
            stage, *values = match.groups()
            begin, end, patch_us = map(int, values)
            phases = SHADER_PHASES.match(line, match.end())
            boundaries = tuple(map(int, phases.groups())) if phases else ()
            if phases and (translation := TRANSLATION_TRACE.match(line, phases.end())):
                boundaries += tuple(map(int, translation[1].split(',')))
            shaders.append((stage, begin, end, patch_us, boundaries))
    if not builds and not shaders:
        raise ValueError('This log has no compile spans. Use the instrumented build with --trace-signals.')

    attributed = {'shader': [], 'pipeline': []}
    phase_spans = {}

    def collect_phase(name, begin, end):
        if begin < stop and end > start:
            phase_spans.setdefault(name, []).append((max(begin, start), min(end, stop)))

    matched_builds = []
    skipped = 0
    patch_total = 0
    patch_samples = 0
    spans = [('pipeline', begin, end, 0, ()) for begin, end in builds]
    spans.extend(('compute' if stage == 'cs' else 'shader', begin, end, patch_us, phases)
                 for stage, begin, end, patch_us, phases in shaders)
    for kind, begin, end, patch_us, phases in spans:
        if end <= start or begin >= stop:
            continue
        parents = sum(left <= begin <= end <= right for left, right in lists)
        if kind == 'compute' or parents != 1:
            skipped += 1
            continue
        attributed[kind].append((max(begin, start), min(end, stop)))
        if kind == 'pipeline':
            matched_builds.append((begin, end))
        if phases:
            translate_begin, translate_end, spirv_end, module_begin, module_end, *translation = phases
            outer = (begin, translate_begin, translate_end, spirv_end, module_begin, module_end, end)
            if outer != tuple(sorted(outer)):
                raise ValueError(f'Invalid shader phase timestamps within the span at {begin} us.')
            collect_phase('Shader translation', translate_begin, translate_end)
            collect_phase('SPIR-V emission', translate_end, spirv_end)
            collect_phase('Vulkan shader module creation', module_begin, module_end)
            checkpoints = [translate_begin, *translation, translate_end]
            if checkpoints != sorted(checkpoints):
                raise ValueError(f'Invalid translation checkpoints within the span at {begin} us.')
            for name, left, right in zip(TRANSLATION_PHASES, checkpoints, translation):
                collect_phase(name, left, right)
        if kind == 'shader' and start <= begin and end <= stop:
            patch_total += min(patch_us, end - begin)
            patch_samples += 1

    for begin, end in pipeline_creates:
        if any(left <= begin <= end <= right for left, right in matched_builds):
            collect_phase('Vulkan graphics pipeline creation', begin, end)

    total = covered_us(attributed['shader'] + attributed['pipeline'])
    print(f'Largest flip gap in frames {start_frame}-{end_frame}: {gaps[frame] / 1000:.2f} ms at frame {frame}')
    for kind, spans in attributed.items():
        print(f'{kind.capitalize()}  {len(spans)} spans  {covered_us(spans) / 1000:.2f} ms')
    print(f'Combined covered time {total / 1000:.2f} ms  '
          f'other elapsed {(gaps[frame] - total) / 1000:.2f} ms  '
          f'{skipped} compute or unmatched spans excluded')
    print(f'Patch lookup inside {patch_samples} complete shader spans  {patch_total / 1000:.2f} ms')
    for name, spans in phase_spans.items():
        if spans:
            print(f'{name}  {len(spans)} spans  {covered_us(spans) / 1000:.2f} ms')


def windows_powershell():
    return Path(os.environ['SystemRoot']) / 'System32/WindowsPowerShell/v1.0/powershell.exe'


def emulator_running():
    result = subprocess.run([
        str(windows_powershell()), '-NoProfile', '-NonInteractive', '-Command',
        'if (Get-Process -Name shadps4 -ErrorAction SilentlyContinue) { exit 16 }; exit 0',
    ])
    if result.returncode == 16:
        return True
    result.check_returncode()
    return False


@contextmanager
def render_profile(installation, game):
    import msvcrt

    original = installation / 'games/CUSA11919'
    for relative in ('eboot.bin', 'gameproject/content/paks/gameproject-ps4.pak'):
        if not (game / relative).is_file() or (game / relative).samefile(original / relative):
            raise ValueError('Provide an independent copy of the CUSA11919 base game.')
    ini = game / ENGINE
    if ini.is_symlink() or not ini.parent.resolve().is_relative_to(game):
        raise ValueError('The test Engine.ini must be inside the test game copy.')
    ini.parent.mkdir(parents=True, exist_ok=True)
    # Windows releases the lock when the process closes, including after a forced exit.
    with ini.with_name('engine.ini.pcvr-replay.lock').open('a+b') as lock:
        try:
            msvcrt.locking(lock.fileno(), msvcrt.LK_NBLCK, 1)
        except OSError as error:
            if error.errno != errno.EACCES:
                raise
            raise ValueError('Another VR test is using this game copy.') from error
        if emulator_running():
            raise ValueError('Close the running game before starting the replay harness.')
        if ini.exists():
            if not ini.is_file() or ini.read_bytes() != PROFILE:
                raise ValueError(f'The test game has a custom Engine.ini. Move it aside to use the 300% profile. See {ini}.')
            backup = Path(mkdtemp(prefix='engine-ini-recovery-', dir=game.parent)) / ini.name
            shutil.copy2(ini, backup)
            print(f'Reusing the 300% test profile. Backup saved to {backup}', flush=True)
        else:
            with TemporaryDirectory(prefix='pcvr-profile-', dir=ini.parent) as temp:
                staged = Path(temp) / ini.name
                staged.write_bytes(PROFILE)
                staged.rename(ini)
        try:
            yield
        finally:
            if ini.is_file() and ini.read_bytes() == PROFILE and not emulator_running():
                ini.unlink(missing_ok=True)


def launch(args, destination, starting_home, settings, recording=None, frames=None, *,
           depth_alias_reuse=0, diagnostic=False, frame_trace=False, trace_signals=False):
    command = [str(windows_powershell()), '-NoProfile', '-ExecutionPolicy', 'Bypass',
               '-File', str(Path(__file__).with_suffix('.ps1')),
               '-Installation', str(args.installation), '-Build', str(args.build),
               '-Game', str(args.game / 'eboot.bin'), '-Run', str(destination),
               '-StartingHome', str(starting_home), '-Settings', str(settings)]
    if recording:
        count, _ = inspect_route(recording)
        command += ['-ReplayRoute', str(recording / 'vr-route.txt'), '-ReplayFrames', str(count),
                    '-RecordedFov', str(recording / FOV)]
        if args.recenter_frame is not None:
            command += ['-RecenterFrame', str(args.recenter_frame)]
    if frames:
        command += ['-CaptureFrames', ','.join(map(str, frames))]
    if depth_alias_reuse:
        command += ['-DepthAliasReuse', str(depth_alias_reuse)]
    if diagnostic:
        command.append('-DiagnosticLog')
    if frame_trace:
        command.append('-FrameTrace')
    if trace_signals:
        command.append('-TraceSignals')
    graphics = getattr(args, 'graphics', None)
    if graphics:
        command += ['-GraphicsProfile', graphics]
    panel_distance = getattr(args, 'panel_distance', None)
    if panel_distance is not None:
        command += ['-LoadingPanelDistance', str(panel_distance)]
    print(f'Run folder {destination}', flush=True)
    subprocess.run(command, check=True)
    log = (destination / LOG).read_text(encoding='utf-8-sig', errors='replace')
    expected_eye = '1920x2160' if graphics == 'balanced' else '2880x3240'
    if f'base eye: {expected_eye}' not in log or 'Unhandled Exception' in log:
        raise ValueError(f'The run did not complete with the expected {expected_eye} eye size. See {destination / LOG}.')
    if graphics:
        scale = 200 if graphics == 'balanced' else 300
        if f'render profile enabled at {scale}% in PS4 Pro mode' not in log or 'General isNeo: true' not in log:
            raise ValueError(f'The launcher graphics preset did not reach the emulator. See {destination / LOG}.')
        print(f'{graphics.capitalize()} verified at {expected_eye} per eye.', flush=True)
    if args.recenter_frame is not None and f'Replayed view reset notification at frame {args.recenter_frame}\n' not in log:
        raise ValueError(f'The recorded view reset was missing. See {destination / LOG}.')
    if panel_distance is not None and 'OpenXR 2D panel accepted at' not in log:
        if 'No OpenXR runtime that could show frames in a headset' in log:
            message = ('OpenXR could not start. If SteamVR is your runtime, exit it completely '
                       'and reopen it before retrying.')
        elif 'The OpenXR runtime rejected the 2D panel' in log:
            message = 'OpenXR rejected the 2D panel and switched to the usual projection.'
        else:
            message = 'The run ended before OpenXR accepted a 2D panel.'
        raise ValueError(f'{message} See {destination / LOG}.')
    return log


def new_run(lab, label):
    captures = lab / 'performance-captures'
    captures.mkdir(parents=True, exist_ok=True)
    return captures / f'{datetime.now():%Y%m%d-%H%M%S-%f}-{label}'


def captured_images(evidence, frames):
    images = evidence / 'pc-vr/user/eye_scan'
    for frame in frames:
        for eye in ('L', 'R', 'output'):
            path = images / f'{frame:06}-replay-{eye}.png'
            if not path.is_file() or path.stat().st_size < 45:
                raise ValueError(f'Missing or truncated capture: {path}')
            # Check the PNG boundaries without decoding full-resolution frames.
            with path.open('rb') as stream:
                header = stream.read(16)
                stream.seek(-12, os.SEEK_END)
                if (header != b'\x89PNG\r\n\x1a\n\0\0\0\rIHDR' or
                        stream.read() != b'\0\0\0\0IEND\xae\x42\x60\x82'):
                    raise ValueError(f'Invalid PNG boundaries: {path}')
    return images


def capture_evidence(args, recording, frames):
    evidence = new_run(args.lab, f'{args.name}-evidence')
    launch(args, evidence, recording / 'initial-home', recording / 'settings.txt', recording, frames)
    images = captured_images(evidence, frames)
    print(f'Saved desktop replay evidence in {images}', flush=True)


def measure(args, recording):
    count, inferred_grab = inspect_route(recording)
    if args.evidence_frames and any(frame < 1 or frame > count for frame in args.evidence_frames):
        raise ValueError(f'Evidence frames must be between 1 and {count}.')
    if args.recenter_frame is not None and not 1 <= args.recenter_frame <= count:
        raise ValueError(f'The recenter frame must be between 1 and {count}.')
    if args.evidence_only:
        capture_evidence(args, recording, args.evidence_frames)
        return
    graphics = getattr(args, 'graphics', None)
    label = f'{args.name}-{graphics}-timing' if graphics else f'{args.name}-timing'
    destination = new_run(args.lab, label)
    trace_signals = getattr(args, 'trace_signals', False)
    log = launch(args, destination, recording / 'initial-home', recording / 'settings.txt', recording,
                 trace_signals=trace_signals)
    if args.evidence_frames:
        capture_evidence(args, recording, args.evidence_frames)
        return
    if args.name != 'wilted-flower' and args.grab_frame is None:
        return
    grab = args.grab_frame or inferred_grab
    if grab is None or not 1 < grab < count:
        raise ValueError('The recording has no usable grab input. Specify its frame with --grab-frame.')
    times = frame_times(log)
    report = summarize(times, grab)
    handovers = times['handover']
    frames = [min(handovers, key=lambda frame: abs(handovers[frame] - handovers[grab] - offset))
              for offset in (-800_000, 800_000, 1_800_000)]
    report_path = destination / 'interaction-timing.json'
    report_path.write_text(json.dumps({'grab_input_frame': grab, 'stages': report,
                                      'evidence_frames': frames}, indent=2) + '\n', encoding='utf-8')
    print(f'Saved interaction timings in {report_path}', flush=True)
    capture_evidence(args, recording, frames)


def compare_depth_reuse(args, recording, *, reverse=False):
    count, _ = inspect_route(recording)
    if args.recenter_frame is not None and not 1 <= args.recenter_frame <= count:
        raise ValueError(f'The recenter frame must be between 1 and {count}.')
    if args.grab_frame is not None and not 1 < args.grab_frame < count:
        raise ValueError(f'The grab frame must be inside the recording of {count} frames.')
    if any(frame < 1 or frame > count for frame in args.evidence_frames):
        raise ValueError(f'Evidence frames must be between 1 and {count}.')
    first_capture = min(args.evidence_frames, default=count + 1)
    starting_home = recording / 'initial-home'
    settings = recording / 'settings.txt'
    samples = {}
    label_prefix = f'{args.name}-{args.graphics}' if args.graphics else args.name
    trials = [(0, 'disabled'), (1, 'enabled')]
    if reverse:
        trials.reverse()
    for reuse, state in trials:
        label = f'{label_prefix}-depth-reuse-{state}'
        if args.evidence_only:
            label += '-evidence'
        if args.trace_signals:
            label += '-signals'
        destination = new_run(args.lab, label)
        print(f'Replaying {args.name} with depth image reuse {state}.', flush=True)
        try:
            log = launch(args, destination, starting_home, settings, recording, args.evidence_frames,
                         depth_alias_reuse=reuse,
                         frame_trace=bool(args.evidence_frames) and not args.evidence_only,
                         trace_signals=args.trace_signals)
        except subprocess.CalledProcessError as error:
            diagnostic = new_run(args.lab, f'{label}-diagnostic')
            print('The replay failed. Retrying just startup with synchronous logs.', flush=True)
            try:
                launch(args, diagnostic, starting_home, settings, recording,
                       depth_alias_reuse=reuse, diagnostic=True)
            except (subprocess.CalledProcessError, ValueError) as failure:
                print(f'The startup diagnostic ended with {failure}.', flush=True)
            raise ValueError(f'No comparison result. First log {destination / LOG}. '
                             f'Startup diagnostic {diagnostic / LOG}.') from error
        if (f'Depth alias reuse {state}' not in log or
                ('Depth alias reuse first hit:' in log) != bool(reuse)):
            raise ValueError(f'Expected depth image reuse {state} activity. See {destination / LOG}.')
        if args.evidence_frames:
            print(f'Comparison screenshots in {captured_images(destination, args.evidence_frames)}', flush=True)
        if args.evidence_only:
            continue
        times = frame_times(log)
        samples[state] = times['flip']
        if args.grab_frame is not None:
            stop_before = min(args.recenter_frame or count + 1, first_capture)
            phases = summarize(times, args.grab_frame, stop_before)['flip']
            for phase, label in (('before', 'before grab'), ('grab', 'during grab'), ('after', 'after grab')):
                values = phases[phase]
                print(f'Reuse {state} {label}  median {values["median_ms"]:.2f} ms  '
                      f'p95 {values["p95_ms"]:.2f} ms', flush=True)
    if args.evidence_only:
        return

    # Compare identical replay frame numbers, past the route's initial loading and menu.
    matched_frames = [frame for frame in range(count // 2 + 1, first_capture)
                      if all(frame in times and frame - 1 in times for times in samples.values())]
    if len(matched_frames) < max(1, count // 4):
        raise ValueError('The comparison produced too few matching desktop flip intervals.')
    print(f'Desktop flip intervals for {len(matched_frames)} matched frames in the second half:')
    for state, times in samples.items():
        by_frame = {frame: (times[frame] - times[frame - 1]) / 1000 for frame in matched_frames}
        intervals = sorted(by_frame.values())
        if intervals[0] <= 0:
            raise ValueError(f'Reuse {state} has non-increasing flip timestamps.')
        p95 = intervals[math.ceil(0.95 * len(intervals)) - 1]
        over_50 = sum(ms > 50 for ms in intervals)
        worst = max(by_frame, key=by_frame.get)
        print(f'Reuse {state}  median {statistics.median(intervals):.2f} ms  p95 {p95:.2f} ms  '
              f'{over_50} over 50 ms  longest {by_frame[worst]:.2f} ms at frame {worst}')
        if args.name == 'baseline':
            hitch = max((frame for frame in by_frame if 3300 <= frame <= 3450),
                        key=by_frame.get, default=None)
            if hitch is not None:
                print(f'Reuse {state}  frames 3300-3450  longest {by_frame[hitch]:.2f} ms at frame {hitch}')
    if args.grab_frame is not None and args.recenter_frame is not None:
        first = args.recenter_frame
        end = min(first + 40, first_capture)
        for state, times in samples.items():
            intervals = [(times[frame] - times[frame - 1], frame) for frame in range(first, end)
                         if frame in times and frame - 1 in times]
            if intervals:
                largest, worst_frame = max(intervals)
                total = sum(interval for interval, _ in intervals)
                print(f'Reuse {state} after reading input  {len(intervals)} intervals, '
                      f'{total / 1000:.1f} ms total, longest {largest / 1000:.1f} ms at frame {worst_frame}')


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--lab', type=Path, required=True, help='Local experiment directory.')
    parser.add_argument('--installation', type=Path, help='Working installation read as input.')
    parser.add_argument('--build', type=Path, help='Separate checkout with a Windows build and manifest.')
    parser.add_argument('--game', type=Path, help='Separate copy of the base game.')
    commands = parser.add_subparsers(dest='command', required=True)
    commands.add_parser('list', help='List named route inputs and their frame counts.')
    analysis = commands.add_parser('analyze-compile-trace', help='Attribute compile spans in a saved replay log.')
    analysis.add_argument('log', type=Path)
    analysis.add_argument('--start-frame', type=int, default=3300)
    analysis.add_argument('--end-frame', type=int, default=3450)
    replay = commands.add_parser('measure')
    replay.add_argument('name')
    replay_group = replay.add_mutually_exclusive_group()
    replay_group.add_argument('--grab-frame', type=int)
    replay_group.add_argument('--evidence-frames', type=int, nargs='+',
                              help='Capture these frames on a separate replay after the timing pass.')
    replay.add_argument('--evidence-only', action='store_true',
                        help='Capture evidence frames without a separate timing pass.')
    replay.add_argument('--recenter-frame', type=int,
                        help='Replay the game notification for a view reset recorded in the poses.')
    comparison = commands.add_parser('compare-depth-reuse', help='Compare two desktop runs on one named route.')
    comparison.add_argument('name')
    comparison.add_argument('--recenter-frame', type=int)
    comparison.add_argument('--grab-frame', type=int)
    comparison.add_argument('--evidence-frames', type=int, nargs='+', default=[])
    comparison.add_argument('--evidence-only', action='store_true',
                            help='Capture matching frames for both settings in separate evidence runs.')
    order = comparison.add_mutually_exclusive_group()
    order.add_argument('--reverse', action='store_true', help='Run the enabled pass first.')
    order.add_argument('--both-orders', action='store_true',
                       help='Run off/on and then on/off in one invocation.')
    for preset_command in (replay, comparison):
        preset_command.add_argument('--trace-signals', action='store_true',
                                    help='Log graphics lists, shader and pipeline builds, and interrupt timing.')
        preset_command.add_argument('--graphics', choices=['balanced', 'quality'],
                                    help='Use the launcher preset without adding a test Engine.ini to the game copy.')
    record = commands.add_parser('record-and-measure')
    record.add_argument('name', choices=['wilted-flower'])
    record.add_argument('--starting-save-route', required=True)
    preview = commands.add_parser('preview-loading', help='Preview the loading panel in the headset.')
    preview.add_argument('--starting-save-route', required=True)
    preview.add_argument('--panel-distance', type=float, default=6.0)
    preview.add_argument('--depth-alias-reuse', action='store_true',
                         help='Enable experimental depth image reuse for this headset run.')
    args = parser.parse_args()
    if getattr(args, 'evidence_only', False) and not args.evidence_frames:
        parser.error('--evidence-only requires --evidence-frames.')
    args.lab = args.lab.resolve()
    if args.command == 'analyze-compile-trace':
        if not 1 < args.start_frame <= args.end_frame:
            parser.error('Choose an increasing frame range starting at frame 2 or later.')
        log = args.log.read_text(encoding='utf-8-sig', errors='replace')
        analyze_compile_trace(log, args.start_frame, args.end_frame)
        return
    if args.command == 'list':
        for name in read_routes(args.lab):
            folder = select_route(args.lab, name)
            count, _ = inspect_route(folder)
            print(f'{name}    {count} frames    {folder}')
        return
    if os.name != 'nt' or not all((args.installation, args.build, args.game)):
        parser.error('Recording and replay require Windows Python, --installation, --build and --game.')
    args.installation = args.installation.resolve()
    args.game = args.game.resolve()
    args.build = args.build.resolve()
    profile = (nullcontext() if getattr(args, 'graphics', None) else
               render_profile(args.installation, args.game))
    if args.command == 'compare-depth-reuse':
        recording = select_route(args.lab, args.name)
        orders = (False, True) if args.both_orders else (args.reverse,)
        with profile:
            for reverse in orders:
                first = 'on' if reverse else 'off'
                print(f'Comparison order with reuse {first} first.', flush=True)
                compare_depth_reuse(args, recording, reverse=reverse)
        return
    if args.command == 'preview-loading':
        if not 1 <= args.panel_distance <= 12:
            parser.error('--panel-distance must be between 1 and 12 meters.')
        args.recenter_frame = None
        start = select_route(args.lab, args.starting_save_route)
        label = 'loading-panel-headset-depth-reuse' if args.depth_alias_reuse else 'loading-panel-headset-preview'
        destination = new_run(args.lab, label)
        with profile:
            log = launch(args, destination, start / 'initial-home', start / 'settings.txt',
                         depth_alias_reuse=int(args.depth_alias_reuse))
        if args.depth_alias_reuse and 'Depth alias reuse first hit:' not in log:
            raise ValueError(f'The trial ended before it reused a depth image. See {destination / LOG}.')
        return
    recording = None
    if args.command == 'record-and-measure':
        routes = read_routes(args.lab)
        if args.name in routes:
            raise ValueError(f'{args.name!r} already exists. Use measure to replay it.')
        start = select_route(args.lab, args.starting_save_route)
        args.grab_frame = None
        args.evidence_frames = None
        args.evidence_only = False
        args.recenter_frame = None
    else:
        recording = select_route(args.lab, args.name)
    with profile:
        if recording is None:
            recording = new_run(args.lab, f'{args.name}-route-record')
            launch(args, recording, start / 'initial-home', start / 'settings.txt')
            _, grab = inspect_route(recording)
            if grab is None:
                raise ValueError(f'No grip press was recorded in {recording}.')
            routes[args.name] = recording.relative_to(args.lab).as_posix()
            staged = args.lab / 'vr-routes.json.tmp'
            staged.write_text(json.dumps(routes, indent=2) + '\n', encoding='utf-8')
            staged.replace(args.lab / 'vr-routes.json')
        measure(args, recording)


if __name__ == '__main__':
    try:
        main()
    except (OSError, ValueError, subprocess.CalledProcessError) as error:
        raise SystemExit(str(error)) from error
