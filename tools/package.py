"""Export release builds with Godot and prepare standalone desktop archives.

Only Python's standard library is needed. The macOS export uses codesign
on a Mac with an ad hoc identity. No credentials or upload steps are used.
"""
import argparse
import os
from pathlib import Path
import platform
import shutil
import stat
import subprocess
import tempfile
from zipfile import ZIP_DEFLATED, ZipFile, ZipInfo

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / 'dist'
SPECS = {
    'macos': ('macOS', 'Fare Frenzy.app', 'macOS-Universal'),
    'windows': ('Windows Desktop', 'Fare-Frenzy.exe', 'Windows-x64'),
    'linux': ('Linux', 'Fare-Frenzy.x86_64', 'Linux-x64'),
    'linux-arm64': ('Linux ARM64', 'Fare-Frenzy.arm64', 'Linux-arm64'),
}


def run(godot, *args):
    cmd = [godot, '--headless', '--path', str(ROOT), *args]
    result = subprocess.run(cmd, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                            text=True, errors='replace')
    if result.returncode or 'ERROR:' in result.stdout:
        raise SystemExit(result.stdout)
    for line in result.stdout.splitlines():
        if line.startswith('WARNING:'):
            print(line)


def put(archive, file, name):
    """Preserve native executable bits in archives, even on a Windows machine."""
    entry = ZipInfo.from_file(file, 'Fare Frenzy/' + name)
    entry.create_system = 3
    is_mac = '.app/Contents/MacOS/' in name
    is_exe = is_mac or name.endswith(('.arm64', '.x86_64', '.exe'))
    entry.external_attr = (stat.S_IFREG | (0o755 if is_exe else 0o644)) << 16
    entry.compress_type = ZIP_DEFLATED
    with file.open('rb') as src, archive.open(entry, 'w') as dst:
        shutil.copyfileobj(src, dst, 1024*1024)


def package(godot, target):
    preset, app, label = SPECS[target]
    if target == 'macos' and platform.system() != 'Darwin':
        raise SystemExit("Package the macOS universal app on a Mac with codesign.")
    with tempfile.TemporaryDirectory(prefix='fare-') as name:
        work = Path(name)
        run(godot, '--export-release', preset, str(work / app))
        if not (work / app).exists():
            raise SystemExit('Missing game export for ' + preset)
        if target == 'macos':
            subprocess.run(['codesign', '--verify', '--deep', '--strict',
                            str(work / app)], check=True)
        if target == 'windows' and not (work / 'Fare-Frenzy.pck').is_file():
            raise SystemExit('Windows requires the accompanying .pck file.')
        fn = OUT / ('Fare-Frenzy-' + label + '.zip')
        temporary = fn.with_suffix('.partial')
        with ZipFile(temporary, 'w', compression=ZIP_DEFLATED) as z:
            for file in sorted(work.rglob('*')):
                if file.is_file() and (app in file.parts or file.name == 'Fare-Frenzy.pck'):
                    put(z, file, file.relative_to(work).as_posix())
            put(z, ROOT / 'docs' / 'START.txt', 'START.txt')
            for folder in ('fonts', 'licenses'):
                for file in sorted((ROOT / folder).glob('*.txt')):
                    put(z, file, 'Notices/' + file.name)
        with ZipFile(temporary) as z:
            bad = z.testzip()
            if bad is not None:
                raise SystemExit('Corrupt archive member ' + bad)
        temporary.replace(fn)
        print('Packaged', fn)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--godot', default=os.environ.get('GODOT', 'godot'))
    parser.add_argument('targets', choices=list(SPECS) + ['all'], nargs='+')
    opts = parser.parse_args()
    godot = shutil.which(opts.godot)
    if not godot:
        raise SystemExit("Supply --godot with the path to Godot's executable.")
    OUT.mkdir(exist_ok=True)
    run(godot, '--import')
    for target in SPECS if 'all' in opts.targets else opts.targets:
        package(godot, target)


if __name__ == '__main__':
    main()
