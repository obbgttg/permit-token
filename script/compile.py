#!/usr/bin/env python3
# Compile the standalone token contract and summarize artifacts.

import json
import shutil
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / 'PermitToken.sol'
BUILD = ROOT / 'build'


def main() -> int:
    if shutil.which('solc') is None:
        print('solc is required on PATH', file=sys.stderr)
        return 2
    BUILD.mkdir(exist_ok=True)
    result = subprocess.run(
        [
            'solc',
            '--bin',
            '--abi',
            '--overwrite',
            '--output-dir',
            str(BUILD),
            str(SOURCE),
        ],
        check=False,
        capture_output=True,
        text=True,
    )
    if result.returncode != 0:
        print(result.stderr.strip(), file=sys.stderr)
        return result.returncode
    bins = sorted(BUILD.glob('*.bin'))
    abis = sorted(BUILD.glob('*.abi'))
    if not bins or not abis:
        print('compiler produced no artifacts', file=sys.stderr)
        return 1
    summary = {
        'source': SOURCE.name,
        'bin': bins[0].name,
        'abi': abis[0].name,
        'bytes': bins[0].stat().st_size,
    }
    print(json.dumps(summary, indent=2))
    return 0


if __name__ == '__main__':
    raise SystemExit(main())
