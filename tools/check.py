"""Run all engine tests, then drive every mode and campaign checkpoint."""
import argparse
import os
from pathlib import Path
import shutil
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[1]
cases = {
    'Import': ['--import'],
    'Rules': ['--script', 'res://tests/rules.gd'],
    'City': ['--script', 'res://tests/city.gd'],
    'Input': ['--script', 'res://tests/controls.gd', '--', '--test'],
    'Customs': ['--script', 'res://tests/customs.gd'],
}
pilot = ['--fixed-fps', '60', '--script', 'res://tests/pilot.gd', '--', '--auto']
for leg in range(1, 7):
    cases['Fare ' + str(leg)] = [*pilot, '--scene=drive', '--leg=' + str(leg)]
for scene in ('jump', 'drift', 'drop'):
    cases[scene.title()] = [*pilot, '--scene=' + scene]
for mode in ('rush', 'free'):
    cases[mode.title()] = [*pilot, '--' + mode]


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--godot', default=os.environ.get('GODOT', 'godot'))
    opts = parser.parse_args()
    godot = shutil.which(opts.godot)
    if not godot:
        raise SystemExit("Supply --godot with the path to Godot's executable.")
    failed = []
    cmd = [godot, '--headless', '--path', str(ROOT)]
    print(subprocess.check_output([godot, '--version'], text=True).strip())
    for name, args in cases.items():
        try:
            run = subprocess.run([*cmd, *args], stdout=subprocess.PIPE,
                                 stderr=subprocess.STDOUT, text=True,
                                 errors='replace', timeout=150)
        except subprocess.TimeoutExpired:
            failed.append(name)
            print(name, 'timed out', file=sys.stderr)
            continue
        if run.returncode or 'ERROR:' in run.stdout or 'leaked at exit' in run.stdout:
            print(name, 'failed', file=sys.stderr)
            print(run.stdout, file=sys.stderr)
            failed.append(name)
            if args == ['--import']:
                break
        else:
            print(name, '→', 'OK' if name == 'Import' else run.stdout.strip().splitlines()[-1], flush=True)
    if failed:
        raise SystemExit('Failed ' + ', '.join(failed))


if __name__ == '__main__':
    main()
