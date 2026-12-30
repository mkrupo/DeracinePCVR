#!/usr/bin/env python3
"""Queue local desktop measurements from WSL and run them in Windows."""

import argparse
from datetime import datetime, timezone
import json
import os
from pathlib import Path
import re
import subprocess
import sys
import time
from uuid import uuid4

from replay import LOG, emulator_running


RECIPES = ('launcher-test', 'build-only', 'night-control', 'night-cache', 'night-verify',
           'night-capture', 'night-cache-capture', 'balanced-baseline', 'balanced-depth-reuse', 'balanced-pipeline-hitch')
BUILD_NAME = re.compile(r'windows-build-[a-z0-9-]+')
REVISION = re.compile(r'[a-f0-9]{40}')
JOB_NAME = re.compile(r'[a-f0-9]{32}\.pending')


def write_json(path, value):
    temporary = path.with_suffix('.tmp')
    temporary.write_text(json.dumps(value, indent=2) + '\n', encoding='utf-8')
    temporary.replace(path)


def validate_request(request):
    if not isinstance(request, dict) or set(request) != {'recipe', 'build', 'revision', 'build_first'}:
        raise ValueError('Expected a desktop recipe, build checkout, revision, and build flag.')
    if (request['recipe'] not in RECIPES or
            not isinstance(request['build'], str) or not BUILD_NAME.fullmatch(request['build']) or
            not isinstance(request['revision'], str) or not REVISION.fullmatch(request['revision']) or
            not isinstance(request['build_first'], bool)):
        raise ValueError('Choose a known recipe, a windows-build-* checkout, and a full Git SHA.')
    if request['recipe'] == 'launcher-test' and request['build_first']:
        raise ValueError('launcher-test only runs PowerShell. Use build-only or attach --build-first to the replay.')


def run_job(lab, installation, game, request, logfile):
    validate_request(request)
    build = lab / request['build']
    if not build.is_dir() or build.resolve() != build:
        raise ValueError('The build checkout must be an existing direct child of the experiment directory.')
    root, revision = subprocess.check_output(['git', 'rev-parse', '--show-toplevel', 'HEAD'],
                                             cwd=build, text=True).splitlines()
    if Path(root).resolve() != build:
        raise ValueError('The selected directory must be the root of its Git checkout.')
    if revision != request['revision']:
        raise ValueError(f'The build checkout is at {revision}, expected {request["revision"]}.')
    dirty = subprocess.check_output(['git', 'status', '--porcelain', '--untracked-files=no'],
                                    cwd=build, text=True)
    if dirty:
        raise ValueError('Build and replay from a checkout with clean tracked files.')

    env = dict(os.environ, PYTHONIOENCODING='utf-8')
    with logfile.open('wb') as output:
        def run(command):
            subprocess.run(command, cwd=build, env=env, stdin=subprocess.DEVNULL,
                           stdout=output, stderr=subprocess.STDOUT, check=True, timeout=3600)

        recipe = request['recipe']
        if recipe == 'launcher-test':
            run(['powershell.exe', '-NoProfile', '-NonInteractive', '-STA', '-ExecutionPolicy',
                 'Bypass', '-File', str(build / 'tools/tests/launcher-test.ps1')])
            return
        if request['build_first'] or recipe == 'build-only':
            run([os.environ['ComSpec'], '/d', '/c', 'call', r'tools\build-windows.cmd'])
        if recipe == 'build-only':
            return
        if recipe.startswith('night-'):
            run([sys.executable, '-B', str(build / 'tools/vr/night.py'), str(lab),
                 str(installation), str(game), recipe])
            return
        # replay.ps1 verifies the source SHA and executable checksum before starting the game.
        harness = [sys.executable, '-u', str(build / 'tools/vr/replay.py'), '--lab', str(lab)]
        replay = [*harness, '--installation', str(installation), '--build', str(build),
                  '--game', str(game)]
        if recipe == 'balanced-depth-reuse':
            run([*replay, 'compare-depth-reuse', 'baseline', '--graphics', 'balanced', '--both-orders'])
            return

        measure = [*replay, 'measure', 'baseline', '--graphics', 'balanced']
        if recipe == 'balanced-pipeline-hitch':
            output.write(b'Balanced baseline with signal tracing\n')
            output.flush()
            run([*measure, '--trace-signals'])
            runs = [Path(line.removeprefix('Run folder '))
                    for line in logfile.read_text(encoding='utf-8', errors='replace').splitlines()
                    if line.startswith('Run folder ')]
            if len(runs) != 1 or runs[0].resolve().parent != lab / 'performance-captures':
                raise ValueError('The trace needs exactly one run folder inside the experiment captures.')
            run([*harness, 'analyze-compile-trace', str(runs[0] / LOG)])
        output.write(b'Balanced baseline with frame-only timing\n')
        output.flush()
        run(measure)


def execute(pending, lab, installation, game):
    claimed = pending.with_suffix('.running')
    pending.rename(claimed)
    logfile = claimed.with_suffix('.log')
    result = {'state': 'failed', 'log': logfile.name}
    try:
        request = json.loads(claimed.read_text(encoding='utf-8'))
        run_job(lab, installation, game, request, logfile)
        result['state'] = 'complete'
    except KeyboardInterrupt:
        result['error'] = 'The runner was stopped during the job.'
        raise
    except (OSError, ValueError, subprocess.SubprocessError) as error:
        result['error'] = str(error)
    finally:
        result['finished_utc'] = datetime.now(timezone.utc).isoformat()
        write_json(claimed.with_suffix('.result'), result)
        claimed.rename(claimed.with_suffix('.request'))
    print(f'{pending.stem} {result["state"]}. {logfile}', flush=True)


def serve(queue, lab, installation, game):
    import msvcrt

    if not game.is_relative_to(lab) or game.name.upper() != 'CUSA11919':
        raise ValueError('Choose the independent CUSA11919 game copy in the experiment directory.')
    if (installation == lab or installation.is_relative_to(lab) or
            not (installation / 'pc-vr/user/config.json').is_file()):
        raise ValueError('Choose the working installation as the read-only source of user files.')
    for relative in ('eboot.bin', 'gameproject/content/paks/gameproject-ps4.pak'):
        if (game / relative).samefile(installation / 'games/CUSA11919' / relative):
            raise ValueError('Use copies of the game executable and archive in the experiment directory.')
    with (queue / 'worker.lock').open('a+b') as lock:
        try:
            msvcrt.locking(lock.fileno(), msvcrt.LK_NBLCK, 1)
        except OSError as error:
            raise ValueError('A Windows runner is already using this queue.') from error
        for interrupted in queue.glob('*.running'):
            print(f'Previous runner stopped during {interrupted.stem}. Inspect its log before requeuing.',
                  flush=True)
        print(f'Windows desktop runner ready. Queue {queue}', flush=True)
        print('Leave this window open for desktop jobs. Press Ctrl+C when idle to stop.', flush=True)
        waiting = False
        while True:
            write_json(queue / 'worker.json', {'pid': os.getpid(),
                       'last_poll': datetime.now(timezone.utc).isoformat()})
            pending = sorted((path for path in queue.glob('*.pending') if JOB_NAME.fullmatch(path.name)),
                             key=lambda path: path.stat().st_mtime_ns)
            if pending:
                if not emulator_running():
                    waiting = False
                    job = pending[0]
                    print(f'Starting {job.stem}.', flush=True)
                    execute(job, lab, installation, game)
                elif not waiting:
                    print('A game is running. Waiting for it to close before starting the queued job.', flush=True)
                    waiting = True
            time.sleep(3)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--lab', required=True, type=Path)
    commands = parser.add_subparsers(dest='command', required=True)
    submit = commands.add_parser('submit')
    submit.add_argument('recipe', choices=RECIPES)
    submit.add_argument('--build', required=True)
    submit.add_argument('--revision', required=True)
    submit.add_argument('--build-first', action='store_true')
    worker = commands.add_parser('serve')
    worker.add_argument('--installation', required=True, type=Path)
    worker.add_argument('--game', required=True, type=Path)
    commands.add_parser('status')
    args = parser.parse_args()
    lab = args.lab.resolve(strict=True)
    queue = lab / 'desktop-jobs'
    queue.mkdir(exist_ok=True)
    if args.command == 'submit':
        request = {key: getattr(args, key) for key in ('recipe', 'build', 'revision', 'build_first')}
        validate_request(request)
        job = queue / f'{uuid4().hex}.pending'
        write_json(job, request)
        print(f'Queued {args.recipe} as {job.stem}.')
    elif args.command == 'status':
        for path in sorted(queue.iterdir()):
            if path.suffix in ('.pending', '.running') and path.with_suffix('.result').exists():
                continue
            if path.suffix == '.result':
                status = json.loads(path.read_text(encoding='utf-8'))
                print(f'{path.stem} {status["state"]} {status.get("error", "")}')
            elif path.suffix in ('.pending', '.running'):
                print(f'{path.stem} {path.suffix[1:]}')
    elif os.name == 'nt':
        serve(queue, lab, args.installation.resolve(strict=True), args.game.resolve(strict=True))
    else:
        parser.error('Start the runner with Windows Python. Submit and status also work in WSL.')


if __name__ == '__main__':
    try:
        main()
    except KeyboardInterrupt:
        print('Desktop runner stopped.', flush=True)
    except (OSError, ValueError, subprocess.SubprocessError) as error:
        sys.exit(str(error))
