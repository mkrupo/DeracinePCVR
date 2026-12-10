#!/usr/bin/env python3
"""Fetch the dependency revisions recorded in src/.gitmodules."""

import configparser
from pathlib import Path
import re
import subprocess
import tempfile
import time


SOURCE = Path(__file__).resolve().parents[1] / 'src'


def git(directory, *args, capture=False):
    result = subprocess.run(
        ['git', '-c', 'core.longpaths=true', '-C', str(directory), *args],
        check=True, text=True, stdout=subprocess.PIPE if capture else None,
    )
    return result.stdout.strip() if capture else None


def verify_checkout(directory, revision):
    root = Path(git(directory, 'rev-parse', '--show-toplevel', capture=True))
    if root.resolve() != directory.resolve() or git(directory, 'rev-parse', 'HEAD', capture=True) != revision:
        raise ValueError(f'{directory} must be a Git checkout at {revision}. Use a fresh checkout for this build.')
    if git(directory, 'status', '--porcelain', '--untracked-files=no', capture=True):
        raise ValueError(f'{directory} has modified sources. Use a fresh checkout for this build.')
    submodules = git(directory, 'submodule', 'status', '--recursive', capture=True)
    if any(line.lstrip().startswith(('-', '+', 'U')) for line in submodules.splitlines()):
        raise ValueError(f'{directory} has missing or mismatched nested submodules.')


def fetch(directory, url, revision):
    if directory.exists() and any(directory.iterdir()):
        verify_checkout(directory, revision)
        print(f'Using {directory.name} at {revision}', flush=True)
        return

    directory.parent.mkdir(parents=True, exist_ok=True)
    for attempt in range(1, 4):
        print(f'Fetching {directory.name} at {revision} (attempt {attempt})', flush=True)
        try:
            with tempfile.TemporaryDirectory(prefix='.fetch-', dir=directory.parent) as temp:
                checkout = Path(temp) / 'source'
                checkout.mkdir()
                git(checkout, 'init', '--quiet')
                git(checkout, 'remote', 'add', 'origin', url)
                git(checkout, 'fetch', '--depth=1', '--no-tags', 'origin', revision)
                git(checkout, 'checkout', '--quiet', '--detach', revision)
                git(checkout, 'submodule', 'update', '--init', '--recursive', '--depth=1')
                verify_checkout(checkout, revision)
                if directory.exists():
                    directory.rmdir()
                checkout.rename(directory)
            return
        except subprocess.CalledProcessError:
            if attempt == 3:
                raise
            time.sleep(attempt * 3)


def main():
    modules = configparser.ConfigParser(interpolation=None)
    with (SOURCE / '.gitmodules').open(encoding='utf-8') as config:
        modules.read_file(config)
    for name in modules.sections():
        module = modules[name]
        path = Path(module['path'])
        revision = module['revision']
        if path.is_absolute() or path.parts[0] != 'externals' or '..' in path.parts:
            raise ValueError(f'Invalid dependency path: {path}')
        if not re.fullmatch('[0-9a-f]{40}', revision):
            raise ValueError(f'Invalid revision for {path}: {revision}')
        fetch(SOURCE / path, module['url'], revision)


if __name__ == '__main__':
    main()
