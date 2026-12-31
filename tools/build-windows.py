#!/usr/bin/env python3
"""Build the Windows emulator from the checked-out revision and record its inputs."""

import configparser
import hashlib
import json
import os
from pathlib import Path
import subprocess
import sys


ROOT = Path(__file__).resolve().parents[1]
BUILD = ROOT / 'build' / 'win-x64'
OPTIONS = {
    'CMAKE_BUILD_TYPE': 'Release',
    'CMAKE_C_COMPILER': 'clang-cl',
    'CMAKE_CXX_COMPILER': 'clang-cl',
    'ENABLE_OPENXR': 'ON',
    'ENABLE_SYSTEM_LIBRARIES': 'OFF',
    'ENABLE_UPDATER': 'OFF',
    'ENABLE_TESTS': 'OFF',
}


def capture(*args):
    return subprocess.check_output(args, cwd=ROOT, text=True).strip()


def main():
    if os.name != 'nt':
        raise SystemExit('Run tools\\build-windows.cmd in Windows.')
    if capture('git', 'status', '--porcelain', '--untracked-files=no'):
        raise SystemExit('Build from a clean Git checkout so the artifact matches its source revision.')

    revision = capture('git', 'rev-parse', 'HEAD')
    env = dict(os.environ, SOURCE_DATE_EPOCH=capture('git', 'show', '-s', '--format=%ct', revision))
    modules = configparser.ConfigParser(interpolation=None)
    modules.read(ROOT / 'src' / '.gitmodules', encoding='utf-8')
    metadata = {
        'source_sha': revision,
        'source_date_epoch': int(env['SOURCE_DATE_EPOCH']),
        'dependencies': {m['path']: m['revision'] for m in modules.values() if 'path' in m},
        'toolchain': {
            'clang_cl': capture('clang-cl', '--version'),
            'cmake': capture('cmake', '--version').splitlines()[0],
            'ninja': capture('ninja', '--version'),
            'msvc': os.environ.get('VCToolsVersion'),
            'windows_sdk': os.environ.get('WindowsSDKVersion', '').rstrip('\\'),
            'vulkan_sdk': Path(os.environ.get('VULKAN_SDK', '')).name,
            'runner_image': os.environ.get('ImageVersion'),
        },
        'cmake_options': OPTIONS,
    }
    for test in ('loading_overlay_test.py', 'night_test.py'):
        subprocess.run([sys.executable, '-B', str(ROOT / 'tools/tests' / test)], check=True, env=env)
    subprocess.run([sys.executable, str(ROOT / 'tools/ooz/build.py'), str(BUILD)], check=True, env=env)
    for artifact in ('pcvr-setup.exe', 'ooz-source.zip'):
        metadata[artifact] = hashlib.sha256((BUILD / artifact).read_bytes()).hexdigest()
    powershell = Path(os.environ['SystemRoot']) / 'System32/WindowsPowerShell/v1.0/powershell.exe'
    subprocess.run([str(powershell), '-NoProfile', '-NonInteractive', '-STA',
                    '-ExecutionPolicy', 'Bypass', '-File', str(ROOT / 'tools/tests/launcher-test.ps1')],
                   check=True, env=env)
    skip_test = BUILD / 'credits-skip-test.exe'
    subprocess.run(['cl.exe', '/nologo', '/std:c++20', '/EHsc', '/I' + str(ROOT / 'src/src'),
                    str(ROOT / 'tools/tests/credits_skip_test.cpp'), '/Fe:' + str(skip_test)],
                   cwd=BUILD, check=True, env=env)
    subprocess.run([str(skip_test)], check=True, env=env)
    subprocess.run([sys.executable, str(ROOT / 'tools' / 'fetch-submodules.py')], check=True, env=env)
    subprocess.run(['cmake', '-G', 'Ninja', '-B', str(BUILD), '-S', str(ROOT / 'src'),
                    *[f'-D{k}={v}' for k, v in OPTIONS.items()]], check=True, env=env)
    subprocess.run(['cmake', '--build', str(BUILD), '--parallel'], check=True, env=env)

    subprocess.run([str(BUILD / 'pcvr-movie-check.exe')], check=True, env=env)

    emulator = BUILD / 'shadPS4.exe'
    data = emulator.read_bytes()
    if revision.encode('ascii') not in data:
        raise SystemExit(f'{emulator} does not contain the expected source revision {revision}.')
    if capture('git', 'rev-parse', 'HEAD') != revision or capture('git', 'status', '--porcelain', '--untracked-files=no'):
        raise SystemExit('The checkout changed during the build.')
    metadata['exe_sha256'] = hashlib.sha256(data).hexdigest()
    (BUILD / 'build-info.json').write_text(json.dumps(metadata, indent=2) + '\n', encoding='utf-8')
    print(f'Built {emulator} from {revision}. See {BUILD / "build-info.json"}.')


if __name__ == '__main__':
    main()
