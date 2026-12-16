"""Record and cut the Fare Frenzy gameplay reel with Godot and FFmpeg.

The engine runs in a temporary project copy. --takes edits previously recorded
clips, so a new music mix does not need another full render.
"""
import argparse
import os
from pathlib import Path
import shutil
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / 'dist'
SHOTS = dict(title=124, garage=170, drive=475, jump=316, drop=256, drift=490)
# Scene, first frame, number of quarter notes in the edit.
CUTS = [('title', 8, 4), ('garage', 3, 6), ('drive', 2, 18),
        ('jump', 95, 8), ('drop', 48, 8), ('drift', 19, 18), ('title', 13, 4)]
FPS = 60
BPM = 142


def record(godot, dest):
    exe = shutil.which(godot)
    if not exe:
        raise SystemExit('Set GODOT or supply --godot to record.')
    dest.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(prefix='sol-camera-') as name:
        work = Path(name)
        for folder in ('art','audio','scripts','fonts','tests'):
            shutil.copytree(ROOT / folder, work / folder)
        shutil.copyfile(ROOT / 'main.tscn', work / 'main.tscn')
        config = (ROOT / 'project.godot').read_text(encoding='utf-8')
        config = config.replace('width_override=1280','width_override=1920')
        config = config.replace('height_override=720','height_override=1080')
        config += '\n[editor]\nmovie_writer/mjpeg_quality=0.958\n'
        (work / 'project.godot').write_text(config, encoding='utf-8')
        subprocess.run([exe,'--headless','--path', name, '--import'],check=True)
        for scene, frames in SHOTS.items():
            cmd = [exe,'--path',name,'--disable-vsync','--audio-driver','Dummy',
                   '--write-movie',str(dest/(scene+'.avi')),'--fixed-fps',str(FPS),
                   '--quit-after',str(frames+56),'--script','res://tests/film.gd',
                   '--','--scene='+scene,'--frames='+str(frames),'--auto']
            if scene == 'drift':
                cmd.append('--paint=1')
            subprocess.run(cmd, check=True)


def edit(takes):
    cmd = ['ffmpeg','-hide_banner','-v','error','-y']
    graph = []
    order = ''
    beats = 0
    total = 0
    for i, (scene, start, length) in enumerate(CUTS):
        cmd.extend(['-i', str(takes/(scene+'.avi'))])
        beats += length
        end = round(beats*60*FPS/BPM)
        n = end-total
        assert n + start <= SHOTS[scene], 'Cut extends beyond recording'
        total = end
        a, b = start/FPS, (start+n)/FPS
        graph.append(f'[{i}:v]trim=start_frame={start}:end_frame={start+n},'
                     f'setpts=PTS-STARTPTS[v{i}]')
        graph.append(f'[{i}:a]atrim=start={a}:end={b},asetpts=PTS-STARTPTS,'
                     f'afade=t=in:d=0.021,afade=t=out:st={n/FPS-.034}:d=0.034[a{i}]')
        order += f'[v{i}][a{i}]'
    duration = total/FPS
    cmd.extend(['-i',str(ROOT/'audio'/'play.ogg')])
    graph.append(order+f'concat=n={len(CUTS)}:v=1:a=1[film][street]')
    graph.append(f'[film]scale=in_range=full:out_range=tv:out_color_matrix=bt709,'
                 f'format=yuv420p,fade=t=out:st={duration-.36}:d=0.35[picture]')
    graph.append(f'[{len(CUTS)}:a]aresample=48000,atrim=duration={duration},'
                 f'volume=0.77,afade=t=out:st={duration-1.42}:d=1.38[score]')
    graph.append('[street][score]amix=inputs=2:duration=first:normalize=0,'
                 'alimiter=limit=0.93:level=0:latency=1[sound]')
    cmd.extend(['-filter_complex',';'.join(graph),'-map','[picture]','-map','[sound]',
                '-c:v','libx264','-preset','medium','-crf','17','-threads','6',
                '-r',str(FPS),'-color_primaries','bt709','-colorspace','bt709',
                '-color_trc','bt709','-c:a','aac','-b:a','192k','-movflags','+faststart',
                '-metadata','title=Fare Frenzy | The Last Shift in Port Sol',
                str(OUT/'Fare-Frenzy.mp4')])
    subprocess.run(cmd,check=True)
    print(total,'frames at',FPS,'FPS in',OUT/'Fare-Frenzy.mp4')


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--godot',default=os.environ.get('GODOT','godot'))
    parser.add_argument('--takes',type=Path,help='Use existing AVI takes in this directory.')
    args = parser.parse_args()
    OUT.mkdir(exist_ok=True)
    folder = args.takes or ROOT/'build'/'takes'
    if not args.takes:
        record(args.godot,folder)
    edit(folder)


if __name__ == '__main__':
    main()
