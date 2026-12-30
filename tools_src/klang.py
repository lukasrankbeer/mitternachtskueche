"""Erzeugt alle Geräusche und Musikstücke des Spiels. Aufruf im Ordner newGame: python tools_src/klang.py"""
import array, math, random, sys, wave
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path
from klangwahl_ergebnis import NAMEN

RATE = 22050
OUT = Path('game/sound')
TAU = math.tau

def new(sec): return [0.0] * int(sec * RATE)

def save(name, s, peak=0.8, loop=False):
    if name in NAMEN: return  # ausgesuchte Fassung aus klangwahl.py, nicht überschreiben
    top = max(1e-9, max(abs(x) for x in s)); k = peak / top
    if not loop:
        n = min(300, len(s))
        for i in range(n): s[-1 - i] *= i / n
    data = array.array('h', (int(32000 * x * k) for x in s))
    with wave.open(str(OUT / (name + '.wav')), 'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(RATE); w.writeframes(data.tobytes())

def tone(s, at, freq, dur, vol=0.5, to=None, attack=0.005, decay=4.0, parts=((1, 1.0),), wrap=False):
    n = int(dur * RATE); a = int(at * RATE); L = len(s); ph = 0.0; to = to or freq; att = max(1, attack * RATE)
    for i in range(n):
        j = a + i
        if j >= L:
            if not wrap: break
            j %= L
        t = i / n
        ph += TAU * freq * (to / freq) ** t / RATE
        env = min(1.0, i / att) * math.exp(-decay * t) * min(1.0, (n - i) / 200)
        s[j] += vol * env * sum(v * math.sin(ph * h) for h, v in parts)

def noise(s, at, dur, vol=0.5, low=0.3, decay=5.0, attack=0.002, high=0.0, seed=1, wrap=False):
    r = random.Random(seed); n = int(dur * RATE); a = int(at * RATE); y = z = 0.0; att = max(1, attack * RATE)
    for i in range(n):
        j = a + i
        if j >= len(s):
            if not wrap: break
            j %= len(s)
        y += low * (r.uniform(-1, 1) - y); z += high * (y - z)
        s[j] += vol * (y - (z if high else 0)) * min(1.0, i / att) * math.exp(-decay * i / n)

BELL = ((1, 1.0), (2.76, 0.35), (5.4, 0.15)); SOFT = ((1, 1.0), (2, 0.25), (3, 0.08)); BUZZ = ((1, 1), (2, .6), (3, .45), (4, .3), (5, .2))

def effects():
    def do(name, sec, *calls, peak=0.7):
        s = new(sec)
        for f, a, k in calls: f(s, *a, **k)
        save(name, s, peak)
    T = lambda *a, **k: (tone, a, k); N = lambda *a, **k: (noise, a, k)
    do('sprung', .22, T(0, 260, .2, .5, 520, decay=3))
    do('frieren', .9, *[T(i * .07, f, .5, .3, parts=BELL) for i, f in enumerate((1200, 1600, 2000, 2500, 3100))], N(0, .6, .25, .8, 4, high=.4))
    do('dampf', 1.3, N(0, 1.3, .8, .5, 3, .08, high=.1))
    do('zischen', .8, N(0, .8, .8, .8, 4, .02, high=.4))
    do('schmelzen', .9, *[T(i * .13, 420 - i * 40, .25, .5, 180 - i * 12, decay=3) for i in range(5)])
    do('fest', .4, T(0, 200, .25, .8, 130), T(.05, 900, .3, .3, parts=BELL))
    do('plopp', .5, T(0, 180, .16, 1, 900, decay=1.5), N(.1, .25, .5, .7, 6))
    do('knacken', .3, *[N(i * .06, .05, .7, .9, 5, seed=i) for i in range(4)])
    r = random.Random(4)
    do('glas', 1.4, N(0, .4, .8, .9, 6, high=.3), *[T(r.uniform(0, .5), r.uniform(1800, 5200), .7, .25, parts=BELL, decay=6) for _ in range(16)])
    do('sturz', .9, T(0, 700, .8, .6, 120, decay=1.5, parts=SOFT))
    do('hilflos', .9, T(0, 440, .3, .5, 370, parts=SOFT), T(.3, 330, .5, .5, 220, parts=SOFT))
    do('gerettet', .9, *[T(i * .1, f, .5, .4, parts=SOFT) for i, f in enumerate((392, 523, 659, 784))])
    do('ruf_funke', .5, T(0, 500, .18, .6, 880, parts=BUZZ, decay=2), T(.2, 760, .25, .6, 1040, parts=BUZZ, decay=2))
    do('ruf_eis', .6, T(0, 1320, .3, .6, parts=BELL), T(.18, 1760, .4, .6, parts=BELL))
    do('greifen', .15, T(0, 300, .13, .6, 420)); do('ablegen', .18, T(0, 320, .15, .7, 170))
    do('einrasten', .5, T(0, 130, .3, .9, 80), N(0, .12, .6, .5, 6), T(.12, 660, .35, .3, parts=BELL))
    do('hebel', .8, *[N(i * .09, .06, .6, .5, 5, seed=i) for i in range(4)], T(.4, 110, .35, .9, 70))
    do('tick', .05, T(0, 1250, .045, .4, 900), N(0, .02, .2, .9, 6)); do('wusch', .55, N(0, .55, .9, .25, 2.2, .16, high=.05)); do('zaehlen', .35, T(0, 1175, .32, .5, parts=BELL, decay=6), T(.05, 1760, .28, .3, parts=BELL, decay=6));
    do('klick', .08, T(0, 700, .07, .5, 900));
    do('stern', .7, *[T(i * .05, f, .5, .35, parts=BELL) for i, f in enumerate((1047, 1319, 1568, 2093))])
    do('schritt', .09, N(0, .08, .6, .16, 6), T(0, 170, .06, .5, 110))
    do('landen', .2, N(0, .16, .7, .14, 6), T(0, 130, .14, .8, 70))
    do('kontrollpunkt', 1.0, T(0, 659, .5, .4, parts=BELL), T(.14, 988, .8, .4, parts=BELL))
    do('geschafft', 2.4, *[T(i * .14, f, 1.0, .4, parts=SOFT) for i, f in enumerate((523, 659, 784, 1047))], *[T(.6, f, 1.7, .3, parts=SOFT, decay=3) for f in (523, 659, 784, 1319)])
    do('toast', .35, N(0, .2, .9, .25, 6), T(0, 150, .2, .8, 70)); do('platsch', .5, N(0, .4, .8, .2, 5, .02), T(0, 300, .2, .4, 90))
    do('toaster_warnt', .9, *[T(i * .11, 95 + i * 14, .12, .7, parts=BUZZ, decay=2) for i in range(8)])
    do('toaster_schiesst', .6, T(0, 140, .15, .9, 520, parts=BUZZ), *[T(.05, f, .5, .3, parts=BELL) for f in (880, 1230)])
    do('toaster_huepft', .45, T(0, 90, .3, 1, 45), N(.02, .25, .7, .2, 6), T(.03, 510, .3, .2, parts=BELL))
    do('toaster_schlaeft', 2.0, T(0, 220, 1.0, .5, 70, parts=BUZZ, decay=1.5, attack=.05), T(1.0, 1047, .9, .3, parts=BELL))
    do('tropfen', .35, T(0, 900, .12, .6, 380, decay=2), T(.07, 620, .2, .5, 1250, decay=3))
    do('rollen', .7, *[N(i * .05, .07, .5, .12, 3, seed=i) for i in range(12)], T(0, 95, .65, .5, 80, attack=.1))
    do('gas', .8, N(0, .75, .8, .35, 3, .03, high=.05), T(0, 70, .5, .5, 130))
    do('quak', .42, T(0, 620, .13, .7, 980, parts=BUZZ, decay=1.5), T(.15, 900, .22, .7, 560, parts=BUZZ, decay=2))
    do('piep', .3, T(0, 2300, .08, .4, 2900, decay=2), T(.12, 2500, .12, .4, 3200, decay=2))
    do('schnurren', 1.8, *[N(i * .042, .036, .5 + .3 * math.sin(i * .3), .12, 3, seed=i) for i in range(42)], T(0, 52, 1.75, .5, parts=SOFT, attack=.2, decay=1))
    do('klatsch', .5, N(0, .07, 1, .8, 6), *[T(.03 + i * .06, f, .35, .3, parts=BELL) for i, f in enumerate((1047, 1568))])
    do('tor', 1.2, *[T(i * .1, f, .5, .4, parts=BUZZ, decay=3) for i, f in enumerate((523, 523, 659, 784))], N(0, 1.1, .25, .5, 2, .1, high=.2))
    for i, f in enumerate((523, 587, 659, 784, 880)): do(f'ton{i + 1}', .9, T(0, f, .85, .6, parts=BELL, decay=5))
    do('falsch', .5, T(0, 220, .22, .6, 196, parts=BUZZ, decay=2), T(.2, 175, .28, .6, 150, parts=BUZZ, decay=2))
    do('hinweis', .7, *[T(i * .09, f, .4, .3, parts=BELL, decay=5) for i, f in enumerate((988, 1319))])
    do('raetsel', 1.3, *[T(i * .08, f, .8, .35, parts=BELL) for i, f in enumerate((523, 659, 784, 1047, 1319))], T(.4, 262, .8, .3, parts=SOFT))
    do('stufe', 1.8, *[T(i * .11, f, .9, .32, parts=SOFT, decay=3) for i, f in enumerate((392, 523, 659, 784, 1047))], *[T(.6 + i * .05, f, .9, .2, parts=BELL) for i, f in enumerate((1568, 2093, 2637))])
    do('schild', .5, T(0, 1200, .4, .4, 700, parts=BELL), N(0, .15, .4, .7, 6))
    do('miau', .6, T(0, 520, .2, .5, 820, parts=BUZZ, attack=.05, decay=1), T(.2, 820, .36, .5, 430, parts=BUZZ, decay=2))
    do('kuckuck', .52, T(0, 784, .2, .6, 776, parts=SOFT, attack=.02, decay=1.5), T(.21, 622, .3, .6, 616, parts=SOFT, attack=.02, decay=1.8))
    do('fauchen', .7, N(0, .65, .9, .7, 3, .06, high=.25))
    do('schnarchen', 1.3, N(0, .6, .5, .1, 1.5, .25), T(.7, 700, .5, .25, 420, parts=SOFT, attack=.1, decay=2))
    do('wind', 2.0, N(0, 1.9, .9, .18, 1.2, .35, high=.02), N(.1, 1.7, .5, .5, 2, .5, high=.25, seed=3), T(.1, 420, 1.5, .1, 610, parts=SOFT, attack=.4, decay=1.5))
    do('weggeweht', .7, N(0, .6, .8, .4, 3, .05, high=.1), T(0, 500, .55, .4, 1150, parts=SOFT, attack=.04, decay=2))
    do('schneeball', .45, N(0, .16, 1, .35, 5), N(.03, .4, .5, .12, 5, seed=4), T(0, 150, .2, .5, 70, decay=5))
    do('schalter', .28, T(0, 1250, .06, .4, 900, parts=BUZZ, decay=6), T(.05, 640, .2, .4, parts=BELL, decay=6), N(0, .03, .5, .8, 6))
    do('gleiten', .7, N(0, .65, .7, .25, 2.2, .04, high=.08), T(0, 300, .6, .15, 420, parts=SOFT, attack=.05, decay=2))
    do('frostbart_holt_luft', .85, N(0, .8, .8, .3, .4, .55, high=.06), T(0, 95, .8, .3, 150, parts=BUZZ, attack=.4, decay=.5))
    do('frostbart_wirft', .5, T(0, 210, .35, .6, 90, parts=BUZZ, decay=3), N(0, .3, .8, .3, 4))
    do('frostbart_brummt', 1.3, T(0, 130, .6, .6, 88, parts=BUZZ, decay=2), T(.35, 105, .9, .6, 62, parts=BUZZ, attack=.03, decay=2), N(0, .5, .5, .2, 4), *[T(.1 + i * .09, 2100 + i * 260, .4, .12, parts=BELL, decay=6) for i in range(5)])
    do('frostbart_gaehnt', 2.2, T(0, 120, 1.5, .5, 190, parts=BUZZ, attack=.4, decay=1.2), T(1.1, 185, 1.0, .5, 80, parts=BUZZ, attack=.1, decay=2), N(.2, 1.6, .25, .15, 1, .5))

A = {'C': 0, 'D': 2, 'E': 4, 'F': 5, 'G': 7, 'A': 9, 'H': 11}
def hz(n):
    acc = 1 if '#' in n else -1 if 'b' in n else 0
    return 440 * 2 ** ((A[n[0]] + acc + 12 * (int(n[-1]) + 1) - 69) / 12)

def song(name, bpm, chords, tune, style):
    beat = 60 / bpm; bars = len(chords); s = new(bars * 4 * beat); W = dict(wrap=True)
    for b, ch in enumerate(chords):
        t = b * 4 * beat; notes = ch.split()
        if style in ('ruhig', 'titel'):
            for n in notes: tone(s, t, hz(n), 4.4 * beat, .09, attack=.5, decay=.8, parts=SOFT, **W)
            for i in range(8 if style == 'ruhig' else 6):
                tone(s, t + i * beat / 2 * (1 if style == 'ruhig' else 4 / 3), 2 * hz(notes[(i * 2 + b) % len(notes)]), 1.2, .07, parts=BELL, **W)
            tone(s, t, hz(notes[0]) / 2, 3 * beat, .2, decay=2, **W)
        else:
            for i in range(8):
                tone(s, t + i * beat / 2, hz(notes[0]) / 2 * (2 if i % 4 == 3 else 1), beat * .48, .28, parts=BUZZ, decay=4, **W)
            for i in (1, 3):
                for n in notes: tone(s, t + i * beat, hz(n), beat * .4, .09, parts=SOFT, **W)
            for i in range(4):
                tone(s, t + i * beat, 110, .18, .6 if i % 2 == 0 else .35, 45, decay=5, **W)
            for i in range(8): noise(s, t + i * beat / 2, .06, .16, .9, 6, high=.5, seed=i, **W)
            if style == 'boss':  # Töpfe und Besteck
                for i, f in ((1, 640), (2.5, 870), (3, 640), (3.5, 1130)): tone(s, t + i * beat, f, .5, .16, parts=((1, 1), (1.51, .7), (2.63, .5), (3.9, .3)), decay=7, **W)
    t = 0.0
    for token in tune.split():
        n, l = token.split(':'); l = float(l)
        if n != '-':
            tone(s, t * beat, hz(n), min(l * beat * 1.5, 2.4), .24, attack=.01, decay=3.2, parts=BELL if style in ('ruhig', 'titel') else SOFT, **W)
        t += l
    save(name, s, .55, True)

AM, F, C, G, DM, E, EM = 'A3 C4 E4', 'F3 A3 C4', 'C3 G3 E4', 'G3 H3 D4', 'D3 A3 F4', 'E3 G#3 H3', 'E3 G3 H3'
SONGS = {
    'nacht': (76, [AM, F, C, G, AM, F, DM, E], 'E5:1.5 D5:.5 C5:2 A4:1.5 C5:.5 F5:2 E5:1.5 D5:.5 G4:2 H4:1.5 C5:.5 D5:2 E5:1.5 G5:.5 A5:2 F5:1.5 E5:.5 C5:2 D5:1.5 E5:.5 F5:1 D5:1 H4:3 -:1', 'ruhig'),
    'kalt': (84, [EM, 'C3 E3 H3', G, 'D3 F#3 A3', EM, 'A3 C4 E4', 'C3 G3 E4', 'H3 D#4 F#4'], 'H4:1 E5:1 G5:1.5 F#5:.5 E5:2 H4:2 D5:1 G5:1 H5:1.5 A5:.5 F#5:3 -:1 G5:1 F#5:1 E5:1 H4:1 C5:1.5 E5:.5 A4:2 G4:1 C5:1 E5:1 G5:1 F#5:3 -:1', 'ruhig'),
    'titel': (66, [C, AM, F, G, C, EM, F, G], 'G4:1 C5:1 E5:2 D5:1 C5:1 A4:2 A4:1 C5:1 F5:2 E5:2 D5:2 G4:1 C5:1 G5:2 E5:1 D5:1 H4:2 A4:1 C5:1 E5:1 D5:1 D5:3 -:1', 'titel'),
    'flucht': (138, [AM, AM, F, G, AM, AM, DM, E] * 2, 'A4:.5 C5:.5 E5:1 D5:.5 C5:.5 E5:1 A4:.5 C5:.5 E5:1 A5:1 G5:1 F5:.5 E5:.5 C5:1 A4:1 C5:1 D5:.5 E5:.5 D5:1 H4:1 G4:1 A4:.5 C5:.5 E5:1 D5:.5 C5:.5 E5:1 E5:.5 F5:.5 G5:1 A5:2 F5:.5 E5:.5 D5:1 F5:1 A5:1 G#5:1 E5:1 H4:1 E5:1', 'flucht'),
    'boss': (112, [DM, DM, F, E, DM, AM, 'A#3 D4 F4', E] * 2, 'D5:.5 D5:.5 F5:1 E5:.5 D5:.5 A4:1 D5:.5 D5:.5 F5:1 A5:2 C5:.5 C5:.5 F5:1 E5:.5 C5:.5 A4:1 G#4:1 H4:1 E5:2 D5:.5 D5:.5 F5:1 E5:.5 D5:.5 A4:1 C5:1 E5:1 A5:2 A#4:.5 D5:.5 F5:1 D5:1 F5:1 E5:1 G#5:1 E5:2', 'boss'),
}
def one(name):
    effects() if name == 'effekte' else song(name, *SONGS[name])
    return name

if __name__ == '__main__':
    OUT.mkdir(parents=True, exist_ok=True)
    with ProcessPoolExecutor(4) as pool: print(list(pool.map(one, [*SONGS, 'effekte'])))
