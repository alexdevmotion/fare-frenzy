"""Radio Sol, a self-contained score and sound effects renderer for Fare Frenzy.

Run with Python, numpy, scipy and soundfile. All waveforms and scores are
generated here at build time. Playing the game requires none of these modules.
"""
from functools import lru_cache
from pathlib import Path
import math

import numpy as np
from scipy import signal
import soundfile as sf

RATE = 44100
TAU = np.pi * 2
OUT = Path(__file__).resolve().parents[1] / 'audio'
OUT.mkdir(exist_ok=True)
rng = np.random.default_rng(863)


def time(s):
    return np.arange(round(s * RATE)) / RATE


def env(t, rise=.002, fall=.02):
    return np.clip(t / rise, 0, 1) * np.clip((t[-1] - t) / fall, 0, 1)


def noise(t, low, high, order=2):
    filt = signal.butter(order, (low, high), fs=RATE, btype='bandpass', output='sos')
    x = signal.sosfilt(filt, rng.standard_normal(len(t)))
    return x / max(np.std(x), .00001)


def freq(midi):
    return 440 * 2 ** ((midi - 69) / 12)


def sine(hz, t):
    return np.sin(TAU * hz * t)


def wave(hz):
    return np.sin(TAU * np.cumsum(hz) / RATE)


def put(track, at, x, gain=1., pan=0.):
    # Accumulate tails through the loop point so cymbals and echo don't cut off.
    i = round(at * RATE) % len(track)
    pos = 0
    while pos < len(x):
        n = min(len(x) - pos, len(track) - i)
        y = x[pos:pos+n] * gain
        track[i:i+n, 0] += y * math.sqrt(1 - pan)
        track[i:i+n, 1] += y * math.sqrt(1 + pan)
        i = 0
        pos += n


def save(name, y, level=.17):
    y = y - np.mean(y, axis=0)
    y = level * y / np.sqrt(np.mean(y ** 2))
    y = .91 * np.tanh(y / .91)
    with sf.SoundFile(OUT / (name + '.ogg'), mode='w', samplerate=RATE,
                      channels=y.shape[1] if y.ndim > 1 else 1, format='OGG',
                      subtype='VORBIS', compression_level=.5) as f:
        for i in range(0, len(y), 4096):
            f.write(y[i:i+4096])
    print(f'{name:>10}   {len(y)/RATE:6.2f}s  {20*np.log10(np.std(y)):5.1f} dB RMS')


@lru_cache(maxsize=256)
def instrument(part, note, length):
    t = time(length + (.11 if part != 'keys' else .23))
    f = freq(note)
    fade = env(t, .003, .095)
    damp = np.exp(-np.maximum(t - length, 0) * 56)
    a = TAU * f * t
    if part == 'bass':
        # Palm-muted electric with a short slap at the front of the note.
        a += 1.6 * (1 - np.exp(-t * 70))
        x = np.sin(a) + .36 * np.sin(2*a) + .17 * np.sin(3*a) + .08 * np.sin(4*a)
        x += .5 * noise(t, 900, 2600) * np.exp(-t * 205)
        return np.tanh(1.45*x) * fade * damp * np.exp(-1.75*t)
    if part in ('guitar', 'surf'):
        # Chorus, pick noise, unevenly decaying string partials and a small amp.
        a += .26 * (1 - np.exp(-t * 90)) + .07 * sine(5.2, t)
        x = np.zeros_like(t)
        for k in range(1, min(12, int(9800/f))):
            h = a * (k + .00014*k*k)
            x += (np.sin(h) + .63 * np.sin(h*1.003)) * np.sin(k*1.13) / k * np.exp(-t*k*2.7)
        x += .31 * noise(t, 1300, 6800) * np.exp(-t * 145)
        return fade * damp * np.tanh(x * (1 if part == 'guitar' else 2.45)) * np.exp(-t*1.7)
    if part == 'organ':
        x = np.sin(a) + .55 * np.sin(2*a) + .21 * np.sin(3*a) + .12 * np.sin(4*a)
        return .72 * x * damp * fade * (.84 + .16*sine(5.7, t))
    if part == 'keys':
        x = np.sin(a + np.exp(-t*6) * 1.15 * np.sin(a*2.002))
        x += .37*np.sin(a*1.003) + .14*np.sin(a*4.006)*np.exp(-t*12)
        return .75 * x * env(t, .003, .21) * np.exp(-t*2.6)
    # A two-player brass section. Slight scoop, vibrato and opening harmonics.
    a -= .8 * (1-np.exp(-58*t))
    a += .19 * sine(5.8, t) * np.clip(3*t, 0, 1)
    x = np.zeros_like(t)
    for k in range(1, min(9, int(6800/f))):
        x += (np.sin(k*a) + .66 * np.sin(k*a*.996)) * (1 - np.exp(-t*80/k)) / k**.87
    return env(t, .019, .085) * damp * np.tanh(x) * (.79 + .21*np.exp(-4*t))


@lru_cache(maxsize=48)
def kit(name, variation=0):
    t = time({'crash': 1.53, 'open': .5, 'hat': .113, 'tick': .061}.get(name, .43))
    if name == 'kick':
        x = wave(51 + 138*np.exp(-t*48)) + .36*noise(t, 1900, 5200)*np.exp(-t*270)
        return env(t, .0005, .04) * np.tanh(1.84*x) * np.exp(-t*13)
    if name == 'snare':
        skin = wave(184 + 118*np.exp(-t*40)) + .38 * sine(346, t)
        tail = noise(t, 1200, 10800, 1) * (.6 + .4*sine(48, t))
        x = skin*np.exp(-t*21) + 1.55 * tail * np.exp(-t*15)
        return env(t, .0004, .041) * np.tanh(x*1.13)
    if name.startswith('tom'):
        f = int(name[3:])
        return env(t) * (wave(f+67*np.exp(-t*29)) + .3*noise(t, 330, 2600)*np.exp(-t*37))*np.exp(-t*10)
    if name == 'rim':
        return env(t, .0004) * np.tanh(noise(t, 1800, 4000) + sine(611, t)) * np.exp(-t*47)
    texture = noise(t, 5900, 15300) + .41*noise(t, 3200, 8700)
    for f in (3217, 4043, 5056, 6794, 8280, 9641):
        texture += .15*sine(f+variation, t)
    decay = {'crash': 3.2, 'hat': 46, 'tick': 89, 'open': 10}[name]
    return np.tanh(texture) * env(t, .0006, .024) * np.exp(-t*decay)


# Chords use the bass root, a compact guitar voicing, and a high extension.
CHORDS = {
    'Dm': (38, (57, 60, 65), 69), 'G': (31, (55, 59, 65), 69),
    'C': (36, (55, 60, 64), 71), 'F': (29, (57, 60, 64), 69),
    'Bb': (34, (57, 62, 65), 69), 'A': (33, (55, 61, 64), 69),
    'Am': (33, (57, 60, 64), 67), 'Em': (40, (55, 59, 64), 67),
    'Gm': (31, (58, 62, 65), 70), 'D': (38, (57, 62, 66), 69),
    'E': (40, (56, 59, 62), 68), 'Eb': (39, (58, 63, 67), 70),
}
# Original calls and answers, in sixteenths. Rests leave room for the cab.
HOOK = [
    [(0,74,3), (3,77,2), (6,81,3), (11,79,2), (14,77,2)],
    [(0,76,2), (3,74,3), (7,71,2), (10,74,2), (12,76,3)],
    [(2,72,2), (5,76,2), (8,79,2), (11,81,3), (14,79,2)],
    [(0,76,4), (6,72,2), (10,69,4)],
    [(0,74,2), (3,77,3), (7,81,3), (10,84,2), (14,81,2)],
    [(0,79,3), (6,77,2), (9,76,3), (13,74,2)],
    [(0,70,3), (4,74,2), (7,77,3), (11,76,2), (14,74,2)],
    [(0,73,4), (6,69,2), (8,73,2), (11,76,2), (14,81,2)],
]
BRIDGE = [
    [(0,77,4), (7,74,3), (11,70,3)], [(2,69,2), (5,72,3), (11,76,4)],
    [(0,79,2), (3,77,2), (6,74,2), (10,70,5)], [(0,69,4), (6,73,2), (11,76,4)],
    [(0,77,3), (6,81,3), (12,82,2)], [(0,84,4), (6,79,3), (10,76,2), (13,72,3)],
    [(2,76,3), (7,80,3), (10,83,4)], [(0,81,4), (6,76,2), (9,73,2), (13,69,2)],
]


def song(name, tempo, changes):
    # Radio Sol's day shift, rush-hour reprise, and sunset menu arrangement.
    s = 60 / tempo / 4
    track = np.zeros((round(RATE * 16 * len(changes) * s), 2))
    lead = np.zeros_like(track)
    menu, rush = name == 'title', name == 'rush'
    for b, chord in enumerate(changes):
        root, voicing, hi = CHORDS[chord]
        bridge = b // 8 % 4 == 2 or (menu and b >= 8)
        sparse = b // 8 % 4 == 1 and not rush and not menu

        def at(i):
            return s * (16*b + i + (.072 if i % 2 == 1 else 0))

        def drum(i, sound, vol, pan=0.):
            put(track, at(i), kit(sound, b % 3), vol, pan)

        def note(i, p, num, dur, vol, pan=0., delay=False):
            put(lead if delay else track, at(i), instrument(p, num, round(dur*s, 4)), vol, pan)

        fill = b % 8 == 7
        kicks = [0, 4, 8, 12, 14] if rush else ([0, 6, 10] if menu else [0, 3, 6, 8, 11])
        for i in kicks:
            drum(i, 'kick', .9 if i % 4 == 0 else .7)
        for i in [4, 12]:
            drum(i, 'snare' if not menu else 'rim', .64, .04)
        if b % 2:
            drum(7, 'snare', .16, .08)
        if fill:
            for i, d in zip([9, 10, 11, 12, 14, 15], ['snare', 'snare', 'tom175', 'tom145', 'tom116', 'tom102']):
                drum(i, d, .48, .135*(i-12))
        if b % 8 == 0 or rush and b % 4 == 0:
            drum(0, 'crash', .24, -.35)
        for i in range(0, 16, 2):
            cym = 'open' if i == 14 or (rush and i in (2, 6)) else 'hat'
            drum(i, cym, .235 if i % 4 else .16, -.25)
            if i in (2, 8, 12) or rush:
                drum(i+1, 'tick', .116, .32)
        nxt = CHORDS[changes[(b+1) % len(changes)]][0]
        if rush:
            groove = [(i, n, 1.64) for i, n in enumerate([root, root+12, root, root+7, root, root+12, root+7, nxt-1])]
            groove = [(i*2, n, d) for i, n, d in groove]
        else:
            groove = [(0,root,2.4), (3,root+12,1), (6,root+7,1.8), (8,root,2.4),
                      (11,root+12,1.25), (14,root+7 if b % 2 == 0 else nxt-1,1.35)]
        for i, k, d in groove:
            note(i, 'bass', k, d, .56 if i % 4 else .68)
        for i in (2, 6, 10, 14):
            if fill and i > 8:
                continue
            for j, k in enumerate(voicing):
                note(i+.052*j, 'guitar', k, 1.01, .195 if not menu else .15, -.5)
                note(i+.09+.045*j, 'guitar', k, .84, .149, .56)
        if rush or (b // 8 == 3 and not menu):
            for i in [0, 3, 6, 8, 11, 14]:
                for j in [12, 19, 24]:
                    note(i, 'surf', root+j, 1.79, .165, .17)
        if not rush:
            for i in ([0, 7] if menu or sparse else [0, 11]):
                for k in (*voicing, hi):
                    note(i, 'keys' if menu or sparse else 'organ', k, 3.8 if menu else 2.1, .128, .22)
        phrase = (BRIDGE if bridge else HOOK)[b % 8]
        if sparse:
            # Drop out for the bass break, then answer with the surf guitar.
            phrase = phrase[-3:] if b % 2 else phrase[:1]
        for j, (i, k, d) in enumerate(phrase):
            part = 'keys' if menu else ('surf' if bridge or sparse else 'brass')
            note(i, part, k, d*.92, .43 if not menu else .34, -.06, True)
            if (j == 0 or j == len(phrase)-1 or rush) and not sparse:
                note(i+.036, 'brass' if not menu else 'organ', k-12, d*.87, .225, .185, True)
            if menu and i in (0, 6):
                note(i, 'surf', k, d, .154, -.21, True)
    for beats, gain in [(2.97, .188), (5.94, .08)]:
        track += np.roll(lead[:, ::-1], round(s * RATE * beats), axis=0) * gain
    track += lead
    for m, g in [(33, .08), (74, .061), (106, .03)]:
        track += np.roll(track[:, ::-1], round(RATE*m/1000), axis=0) * g
    save(name, track, .157)


def radio():
    a = 'Dm G C F Dm G Bb A'.split()
    b = 'Bb F Gm A Bb C E A'.split()
    song('title', 112, a + b)
    song('play', 142, a + a + b + a)
    song('rush', 169, a + a)


def stings():
    # Results themes end on held chords. No looping on the results screen.
    for win in (True, False):
        score = np.zeros((RATE*5, 2))
        seq = [(74,0), (77,.15), (81,.3), (84,.46), (86,.82), (81,1.4), (86,1.64)] if win else [
            (76,.0), (73,.27), (70,.56), (69,.87), (65,1.31), (62,1.83)]
        for idx, (midi, at) in enumerate(seq):
            last = idx == len(seq)-1
            for n in [midi, midi-12]:
                put(score, at, instrument('brass' if win else 'organ', n, 1.15 if last else .19), .46)
            put(score, at, instrument('bass', midi-36 if midi>=68 else midi-24, .73 if last else .124), .45)
            put(score, at, kit('crash' if last else 'snare'), .28)
            if last:
                for n in [50, 57, 66 if win else 65, 69, 74]:
                    put(score, at, instrument('keys', n, 1.84), .29)
        for delay in (.18, .24, .41):
            score += np.roll(score, round(delay*RATE), axis=0)*.155
        score *= np.clip((5-time(5))*1.6, 0, 1)[:, None]
        save('win' if win else 'lose', score, .093)


def fx():
    def bell(name, seq, space=.085, length=.25, fall=13, vol=.125):
        y = np.zeros(round(RATE*(space*len(seq)+length)), dtype=float)
        t = time(length)
        for i, midi in enumerate(seq):
            j = round(space*i*RATE)
            a = TAU*freq(midi)*t
            s = (np.sin(a+.62*np.sin(2*a)*np.exp(-19*t)) + .3*np.sin(2.003*a) + .11*np.sin(3*a))
            y[j:j+len(t)] += s * env(t, .003) * np.exp(-fall*t)
        save(name, y, vol)

    bell('move',[79],length=.083,space=.01,fall=27,vol=.09)
    bell('back',[72,67],.056,.127)
    bell('select',[76,84],.064,.165)
    bell('pickup',[74,81,86],.092,.33)
    bell('dropoff',[74,78,81,85,86],.081,.46,9)
    bell('combo',[88,93],.066,.15,18,.102)
    bell('warning',[84,84],.103,.097,19,.117)
    bell('timeout',[67,66,62,55],.104,.33,9)
    bell('start',[62,69,74,78,81],.064,.24)
    t = time(.4)
    h = sum(np.tanh(2.2 * wave(f+10*np.exp(-42*t) - 5*t)) for f in (364, 454))
    save('honk', h * env(t,.009,.038), .21)
    t = time(.56)
    impact = wave(57+114*np.exp(-t*32))
    shrapnel = noise(t, 2600, 11600) * (.44+.4*sine(37,t))
    save('crash', (impact*np.exp(-9*t)+1.4*noise(t,230,3900)*np.exp(-16*t)
                   +shrapnel*np.exp(-9*t))*env(t), .165)
    save('land', (impact*np.exp(-13*t) + .71*noise(t,120,930)*np.exp(-16*t))*env(t), .154)
    save('jump', (wave(246+817*t) + noise(t,630,3600))*env(t,.095,.34)*np.exp(-4*t), .096)
    t = time(.93)
    save('boost', (wave(90+820*t**1.5) + .55*wave(94+843*t**1.5) + 1.8*noise(t,82,2300))
         * env(t,.079,.625) * np.exp(-1.85*t), .154)
    t = time(.67)
    save('near', (wave(210+450*np.exp(-5*t))+1.9*noise(t,193,3500))*env(t,.16,.51)**1.95, .144)


def motor():
    # At unity pitch the four-cylinder has 90 exhaust pulses per second.
    # All oscillators use whole cycles over these two seconds.
    t = time(2)
    a = TAU*90*t + .083*sine(9,t) + .068*sine(4,t) + .095*sine(1.5,t)
    body = .69*np.sin(a) + .5*np.sin(a*.5) + .36*np.sin(a*2) + .31*np.sin(a*3)
    body += .22*np.sin(a*4) + .17*np.sin(a*6) + .088*np.sin(a*9) + .064*np.sin(a*10)
    rough = noise(t,130,1030) * (.06+.1*np.maximum(np.sin(a),0)) * env(t,.03,.03)
    save('motor', np.tanh(body*1.35+rough) * (1 + .21*np.sin(a*.25)), .21)
    t = time(3)
    rubber = (wave(774 + 105*sine(2,t) + 41*sine(16,t) + 12*sine(53,t)) +
              .5*wave(981 + 77*sine(1,t) + 24*sine(19,t)))
    save('tires', (rubber + 1.35*noise(t,480,2490))*env(t,.036,.036), .163)
    save('draft', (noise(t,160,1690)+.21*noise(t,3100,10900))*env(t,.045,.045), .161)
    save('turbo', (wave(1100+26*sine(3,t))+.3*sine(1760,t)+3*noise(t,430,4400))*env(t,.025,.025), .18)



@lru_cache(maxsize=256)
def electric(part, key, length):
    t = time(length + .19)
    f = freq(key)
    a = TAU * f * t
    damp = env(t, .003, .13) * np.exp(-np.maximum(t-length,0)*19)
    if part == 'sun':
        a += .24 * sine(5.1, t) * np.clip(t-.15, 0, 1)
        x = np.zeros_like(t)
        for k in range(1, min(int(6100/f), 10)):
            x += (np.sin(k*a*.996) + np.sin(k*a*1.004) + np.sin(k*a))*np.exp(-t*.46*k)/k
        return np.tanh(.61*x) * damp * env(t,.034,.15)
    if part == 'arp':
        x = np.sin(a) + .66*np.sin(2*a+.41*np.sin(4*a)) + .3*np.sin(3.008*a)
        return x * damp * np.exp(-t*11.4)
    if part == 'pulse':
        shape = np.sin(a) + 1.15*np.sin(a+np.exp(-3.5*t)*1.62*np.sin(a))
        return .68*np.tanh(shape)*np.exp(-1.07*t)*damp
    if part == 'tape':
        x = np.sin(a + np.exp(-6*t)*1.42*np.sin(a)) + .3*np.sin(1.006*a) + .18*np.sin(a*2)
        return x * damp * env(t,.021,.15) * (.8+.2*np.sin(t*23))
    if part == 'amp':
        a += .75 * (1.-np.exp(-80*t))
        x = np.zeros_like(t)
        for k in range(1, min(18,int(7400/f))):
            x += (np.sin(k*a*1.0001) + .41*np.sin(k*a*1.007)) * np.sin(.8*k) * np.exp(-t*.73*k)/k
        x += .11*noise(t,182,6200)*np.exp(-78*t)
        x = np.tanh(3.1*x)*damp
        return signal.sosfilt(signal.butter(2,[122,5860],fs=RATE,btype='bandpass',output='sos'), x)
    a += .66 * sine(5.95, t) * np.clip(t*3,0,1)
    x = .5*np.sin(a*2.002) + np.sin(a) + .12 * np.sin(a*3.96)
    return np.tanh(2*x) * damp * np.exp(-1.3*t)


def night_ferry():
    # 116 bpm, four to the floor, E minor. The high arpeggio and pads duck
    # precisely under the meter, with a different pickup every four bars.
    s = 60/116/4
    track = np.zeros((round(RATE * 16 * 32 * s),2))
    pad, solo = np.zeros_like(track), np.zeros_like(track)
    changes = [
        (28,55,59,64,66), (36,55,59,62,64), (31,55,59,62,69), (38,54,57,62,64),
        (28,55,59,64,67), (36,55,60,64,67), (33,55,57,60,64), (35,54,57,63,66),
    ]
    phrase = [
        [(0,71,5),(6,74,2),(9,76,3),(13,79,3)], [(0,76,7),(9,74,2),(12,71,3)],
        [(0,69,2),(3,71,4),(7,74,3),(11,79,5)], [(0,78,8),(10,74,3),(14,69,2)],
        [(0,67,4),(5,71,6),(12,76,3)], [(0,79,4),(4,76,2),(7,74,2),(10,72,5)],
        [(0,69,7),(9,72,4),(13,76,3)], [(0,75,5),(7,71,4),(11,66,2),(14,71,2)]]
    for b in range(32):
        root, *v = changes[b%8]
        def at(i):
            return s*(b*16+i)
        build = b//8 == 2
        for i in range(0,16,2):
            if i%4 == 0 and not (build and b%8 < 4):
                put(track,at(i),kit('kick'),1.13)
            if i%8 == 4:
                put(track,at(i),kit('snare'),.48,-.16)
                put(track,at(i+.12),kit('snare',1),.29,.34)
            put(track,at(i),kit('hat' if i%4==0 else 'open', b%3),.132 if i%4==0 else .19,.32)
            if b%8==7:
                put(track,at(i+1),kit('tick',1),.19,-.37)
        if b%8==0:
            put(track,at(0),kit('crash'),.22,-.4)
        for j,k in enumerate(v):
            put(pad,at(0),electric('sun',k,15.9*s),.159,.27*(j-1.6))
        for i in range(16):
            if i%4 in [0,2,3]:
                p = root+(12 if i%4==3 else 0)
                put(pad,at(i),electric('pulse',p,1.76*s if i%4==0 else .85*s),.78)
            if b//8 in (0,2) and i%2==0:
                continue
            degree = [0,1,2,1,3,2,1,2][i%8]
            put(pad,at(i),electric('arp',v[degree]+12,s*.92),.137, .45 if i%2==0 else -.45)
        for idx,(i,k,d) in enumerate(phrase[b%8]):
            if b//8==1 or b//8==3 or build and b%8>=4:
                put(solo,at(i),electric('tape', k, d*s),.26,-.14)
                if b>=24:
                    put(solo,at(i+.05),electric('sun',k-12,d*s),.25,.25)
            elif idx%2==0:
                put(solo,at(i),instrument('keys',k-12,d*s),.35,-.18)
    position = np.arange(len(track)) / (s*4*RATE) % 1
    pad *= (.28+.72*(1-np.exp(-6*position)))[:,None]
    for d,g in [(3,.31),(6,.152),(9,.062)]:
        track += np.roll(solo[:,::-1],round(d*s*RATE),axis=0)*g
    save('ferry',track+pad+solo,.164)


def no_small_print():
    # The garage band on the local station. Choked fifths, descending turns
    # and a high-register answer, with a half-time break before the last chorus.
    s = 60/163/4
    track = np.zeros((round(RATE*16*40*s),2))
    solos = np.zeros_like(track)
    changes = [33,33,38,38,41,40,38,40,33,36,38,41,33,36,38,40]
    riff = [
        [(0,69,1.5),(3,69,2),(6,72,2),(10,76,3),(14,79,2)],
        [(0,76,3),(3,72,2),(7,69,2),(10,67,2),(12,69,4)],
        [(0,69,2),(4,74,2),(7,77,2),(10,81,4)],
        [(0,81,3),(3,77,2),(6,74,5),(12,77,2),(14,74,2)],
        [(0,72,2),(3,77,3),(8,76,3),(12,72,3)],
        [(0,71,2),(2,72,2),(5,71,2),(8,68,6)],
        [(0,69,2),(4,72,2),(6,74,4),(10,77,3),(14,74,2)],
        [(0,76,4),(6,71,1),(8,68,4),(12,64,3)]]
    for b in range(40):
        root = changes[b%16]
        def at(i):
            return s*(16*b+i)
        breakbeat = 24 <= b < 32
        strobes = [0,3,6,8,11,14] if b%2==0 else [0,2,4,7,10,12,14]
        if breakbeat:
            strobes = [0,6,10]
        for j in strobes:
            for d, g in [(0,.25),(7,.144),(12,.102)]:
                dur = (4.72 if breakbeat else 1.7 if j % 4 else 1.92)*s
                put(track,at(j),electric('amp',root+12+d,dur),g,-.61)
                put(track,at(j+.13),electric('amp',root+12+d,dur),g*.8,.58)
        for i in range(0,16,2):
            k = root + (12 if i==6 else 7 if i==10 else 0)
            if i==14:
                k = changes[(b+1)%16]-1
            put(track,at(i),instrument('bass',k,s*1.81),.69)
            put(track,at(i),kit('open' if i%8==6 else 'hat',b%3),.255,.27)
        for i in ([0,6,11] if breakbeat else [0,3,8,10]):
            put(track,at(i),kit('kick'),.95)
        for i in ([8] if breakbeat else [4,12]):
            put(track,at(i),kit('snare'),.81,.06)
            put(track,at(i+.12),kit('rim'),.36,-.14)
        if b%4==0:
            put(track,at(0),kit('crash'),.29,-.45)
        if b%4==3:
            for j in [9,11,13,14,15]:
                put(track,at(j),kit('snare' if j<13 else 'tom125'),.45,(j-12)*.17)
        if b%16 < 8:
            for i,k,d in riff[b%8]:
                put(solos,at(i),electric('solo',k,d*s*.93),.32,.08)
                if b>=32:
                    put(solos,at(i+.06),electric('solo',k-12,d*s*.89),.206,-.16)
        else:
            for i in [2,6,10,14]:
                for d in [24,31,36]:
                    put(track,at(i),instrument('organ',root+d,1.4*s),.144,.31)
            if b%2:
                for i, d in enumerate([0,7,12,15]):
                    put(solos,at(8+i*2),instrument('surf',root+24+d,s*1.8),.381,-.2)
    for lag,gain in [(.085,.24),(.161,.135),(.272,.09)]:
        track += np.roll(solos[:,::-1],round(lag*RATE),axis=0)*gain
    save('local',track+solos,.159)


if __name__ == '__main__':
    radio()
    stings()
    fx()
    motor()
    night_ferry()
    no_small_print()
