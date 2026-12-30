"""Erzeugt zu jedem Geräusch drei neue Fassungen zum Auswählen. Aufruf im Ordner newGame: python tools_src/klangwahl.py [name ...]

a  Echt       Holz, Glas, Wasser und Feuer nachgebildet: schwingende Körper, Blasen, Knistern.
b  Verspielt  Spielzeug und Zeichentrick: Marimba, Plopps, Federn, kleine Stimmen.
c  Zauber     Spieluhr, Glöckchen und Luft mit viel Raum.

Schreibt nach entwickler/fassungen/<name>_<a|b|c>.wav, 44,1 kHz in Stereo. Manche Geräusche haben mehrere Aufnahmen (_a2, _a3).
Jede Fassung wird so laut gemacht wie das bisherige Geräusch, damit man Klang vergleicht und nicht Lautstärke."""
import array, math, random, sys, wave
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

RATE = 44100
OUT = Path('entwickler/fassungen')
OLD = Path('game/sound')
TAU = math.tau

# ---------------------------------------------------------------- Werkzeug

def curve(points, n, straight=False):
    """Verlauf aus Stützpunkten [(Zeit 0..1, Wert)]. Frequenzen laufen in gleichen Tonschritten."""
    if not isinstance(points, (list, tuple)):
        return [float(points)] * n
    out = []
    for (t0, v0), (t1, v1) in zip(points, points[1:]):
        a, b = int(t0 * n), int(t1 * n)
        if b <= a:
            continue
        if straight or v0 <= 0 or v1 <= 0:
            d = (v1 - v0) / (b - a)
            out += [v0 + d * i for i in range(b - a)]
        else:
            k = (v1 / v0) ** (1.0 / (b - a)); v = v0
            for _ in range(b - a):
                out.append(v); v *= k
    return (out + [points[-1][1]] * (n - len(out)))[:n]

HIT = [(0, 0), (.02, 1), (.15, .5), (.45, .15), (1, 0)]
SWELL = [(0, 0), (.35, 1), (.6, .7), (1, 0)]
HOLD = [(0, 0), (.08, 1), (.75, .8), (1, 0)]

# Schwingende Körper: (Verhältnis, Stärke, Nachklang)
GLASS = ((1, 1, 1), (2.32, .6, .7), (4.25, .45, .45), (6.63, .3, .3), (9.38, .18, .2))
CHINA = ((1, 1, 1), (1.83, .7, .7), (2.94, .6, .5), (4.4, .45, .35), (6.1, .3, .22), (8.2, .2, .15))
WOOD = ((1, 1, 1), (2.57, .55, .6), (4.95, .35, .4), (7.1, .2, .25))
PAN = ((1, 1, 1), (1.47, .8, .9), (2.09, .7, .8), (2.56, .6, .7), (3.63, .5, .5), (4.91, .4, .4), (6.3, .3, .3), (8.4, .2, .2))
MARIMBA = ((1, 1, 1), (3.93, .3, .35), (9.6, .1, .12))
KALIMBA = ((1, 1, 1), (2.0, .12, .8), (5.42, .22, .25), (8.3, .08, .12))
VIBES = ((1, 1, 1), (4.0, .22, .5), (10.1, .06, .2))
GLOCK = ((1, 1, 1), (2.76, .4, .5), (5.4, .2, .28), (8.93, .08, .15))
BOX = ((1, 1, 1), (2.0, .18, .7), (3.01, .3, .5), (5.9, .16, .25), (9.1, .06, .12))
ICE = ((1, 1, 1), (1.62, .6, .7), (2.71, .5, .5), (3.94, .4, .35), (5.8, .25, .25))


class Snd:
    def __init__(s, seed=1):
        s.b = []; s.r = random.Random(seed); s.space = None

    def put(s, at, data):
        a = int(at * RATE); need = a + len(data)
        if len(s.b) < need: s.b += [0.0] * (need - len(s.b))
        b = s.b
        for i, x in enumerate(data, a): b[i] += x
        return s

    def osc(s, at, dur, f, vol=.5, env=HIT, wave_='sin', vib=(0, 0), h=None):
        """Ton mit freiem Tonhöhen- und Lautstärkeverlauf. h: Obertöne [(Vielfaches, Stärke)]."""
        n = int(dur * RATE); fs = curve(f, n); es = curve(env, n, True); ph = s.r.random() * .01; out = []
        rate, depth = vib; sin = math.sin
        for i in range(n):
            fi = fs[i]
            if depth: fi *= 1 + depth * sin(TAU * rate * i / RATE)
            d = fi / RATE; ph += d
            if ph >= 1: ph -= 1
            if h: x = sum(v * sin(TAU * ph * k) for k, v in h if fi * k < 17000)
            elif wave_ == 'sin': x = sin(TAU * ph)
            elif wave_ == 'tri': x = 1 - 4 * abs(ph - .5)
            else:
                x = 2 * ph - 1
                if ph < d: t = ph / d; x -= t + t - t * t - 1
                elif ph > 1 - d: t = (ph - 1) / d; x -= t * t + t + t + 1
            out.append(x * es[i] * vol)
        return s.put(at, out)

    def body(s, at, f, kind, dec, vol=.5, soft=.0008, spread=.0):
        """Angeschlagener Körper: jede Eigenschwingung klingt für sich aus."""
        for ratio, amp, part in kind:
            fr = f * ratio * (1 + s.r.uniform(-spread, spread))
            if fr > 17000: continue
            d = dec * part; n = int(d * 1.05 * RATE); r = math.exp(-6.9 / (d * RATE)); w = TAU * fr / RATE
            c = 2 * r * math.cos(w); q = -r * r; y1 = 0.0; y2 = -math.sin(w) / r * amp * vol; att = max(1, int(soft * RATE)); out = []
            for i in range(n):
                y = c * y1 + q * y2; y2 = y1; y1 = y
                out.append(y * i / att if i < att else y)
            s.put(at, out)
        return s

    def noise(s, at, dur, f, vol=.5, env=HIT, kind='band', q=1.0):
        """Rauschen durch ein bewegliches Filter. q: wie eng es klingt."""
        n = int(dur * RATE); fs = curve(f, n); es = curve(env, n, True); lo = ba = 0.0; k = 1 / q; out = []; rnd = s.r.random
        gain = vol * (1.6 if kind == 'band' else 1.0)
        for i in range(n):
            g = math.tan(math.pi * min(fs[i], 17000) / RATE); a1 = 1 / (1 + g * (g + k)); a2 = g * a1
            v0 = rnd() * 2 - 1; v3 = v0 - lo
            v1 = a1 * ba + a2 * v3; v2 = lo + a2 * ba + g * a2 * v3
            ba = 2 * v1 - ba; lo = 2 * v2 - lo
            out.append((v1 * k if kind == 'band' else v2 if kind == 'low' else v0 - k * v1 - v2) * es[i] * gain)
        return s.put(at, out)

    def bubble(s, at, f, vol=.5, dur=.06, rise=1.6):
        """Eine Luftblase im Wasser: kurzer Ton, der beim Aufsteigen höher wird."""
        return s.osc(at, dur, [(0, f), (1, f * rise)], vol, [(0, 0), (.04, 1), (.3, .45), (1, 0)])

    def bubbles(s, at, dur, count, lo, hi, vol=.3, rise=1.5):
        for _ in range(count):
            f = lo * (hi / lo) ** s.r.random()
            s.bubble(at + s.r.random() * dur, f, vol * s.r.uniform(.3, 1), 26 / f + .015, rise)
        return s

    def crackle(s, at, dur, count, lo=900, hi=6000, vol=.5, thick=.004):
        """Knistern: viele winzige Knackse, zufällig verteilt."""
        for _ in range(count):
            f = lo * (hi / lo) ** s.r.random()
            s.noise(at + s.r.random() ** 1.3 * dur, s.r.uniform(.5, 2) * thick, f, vol * s.r.uniform(.2, 1) ** 1.5, [(0, 1), (1, 0)], 'band', 2.5)
        return s

    def thud(s, at, f, vol=.8, dur=.16):
        """Dumpfer Aufschlag."""
        s.osc(at, dur, [(0, f * 2.2), (.18, f), (1, f * .75)], vol, [(0, 0), (.015, 1), (.3, .5), (1, 0)])
        return s.noise(at, dur * .5, f * 5, vol * .4, HIT, 'low')

    def whoosh(s, at, dur, f, vol=.6, q=1.3, env=SWELL):
        return s.noise(at, dur, f, vol, env, 'band', q)

    def run(s, at, notes, gap, kind, dec, vol=.4, soft=.0008):
        for i, f in enumerate(notes): s.body(at + i * gap, f, kind, dec, vol, soft)
        return s

    def glitter(s, at, dur, count, lo=2000, hi=6000, vol=.12, dec=.5, kind=GLOCK):
        """Glitzern: viele leise Glöckchen aus einer Tonleiter."""
        scale = [523.25 * 2 ** (o + n / 12) for o in range(5) for n in (0, 2, 4, 7, 9)]; scale = [f for f in scale if lo <= f <= hi]
        for i in range(count):
            s.body(at + (i + s.r.random()) / count * dur, s.r.choice(scale), kind, dec * s.r.uniform(.6, 1.2), vol * s.r.uniform(.4, 1))
        return s

    def pad(s, at, dur, notes, vol=.12, env=SWELL):
        """Weicher Klangteppich aus leicht verstimmten Tönen."""
        for f in notes:
            for det in (.996, 1.0, 1.005): s.osc(at, dur, f * det, vol / 2, env, h=((1, 1), (2, .3), (3, .1)))
        return s

    def voice(s, at, dur, f, forms, vol=.6, env=HOLD, breath=.08, vib=(6, .012), rough=0.0):
        """Kleine Stimme: Sägezahn durch drei bewegliche Formanten."""
        n = int(dur * RATE); src = Snd(s.r.random()); src.osc(0, dur, f, 1, 1.0, 'saw', vib); x = src.b; es = curve(env, n, True); rnd = s.r.random
        if rough:
            g = 1.0
            for i in range(n):
                if i % 380 == 0: g = 1 - rough * rnd()
                x[i] *= g
        out = [0.0] * n
        for form, amp, q in forms:
            fs = curve(form, n); lo = ba = 0.0; k = 1 / q
            for i in range(n):
                g = math.tan(math.pi * fs[i] / RATE); a1 = 1 / (1 + g * (g + k)); a2 = g * a1; v3 = x[i] + breath * (rnd() * 2 - 1) * 3 - lo
                v1 = a1 * ba + a2 * v3; v2 = lo + a2 * ba + g * a2 * v3; ba = 2 * v1 - ba; lo = 2 * v2 - lo
                out[i] += v1 * k * amp
        return s.put(at, [o * e * vol * 2 for o, e in zip(out, es)])

    def boing(s, at, dur, f, vol=.5, wob=(17, .16), h=((1, 1), (2, .5), (3, .25), (5, .1))):
        """Feder: Ton, dessen Wackeln ausläuft."""
        n = int(dur * RATE); fs = curve(f, n); out = []; ph = 0.0
        for i in range(n):
            t = i / n; ph += fs[i] * (1 + wob[1] * (1 - t) * math.sin(TAU * wob[0] * i / RATE)) / RATE
            out.append(sum(v * math.sin(TAU * ph * k) for k, v in h) * vol * min(1, i / 120) * (1 - t) ** 1.8)
        return s.put(at, out)

    def crack(s, at, f, vol=.6, dur=.07):
        """Eis reißt: ein harter Knacks und ein Pfeifen, das in der Platte abwärts läuft."""
        s.noise(at, .006, f * 1.5, vol, [(0, 1), (1, 0)], 'high')
        s.osc(at, dur, [(0, f * 2.6), (.25, f * 1.2), (1, f * .7)], vol * .5, [(0, 1), (.2, .4), (1, 0)])
        return s.body(at, f, ICE, dur * 2.4, vol * .3, spread=.03)

    def room(s, wet=.15, size=.5, damp=.35, pre=.008):
        s.space = (wet, size, damp, pre); return s


def hz(note):
    return 440 * 2 ** (({'C': 0, 'D': 2, 'E': 4, 'F': 5, 'G': 7, 'A': 9, 'H': 11}[note[0]] + ('#' in note) + 12 * (int(note[-1]) + 1) - 69) / 12)

def H(text): return [hz(x) for x in text.split()]


def reverb(b, wet, size, damp, pre):
    """Raumklang nach Schroeder, links und rechts verschieden."""
    tail = .25 + size * 1.3; n = len(b) + int((tail + pre) * RATE); src = [0.0] * int(pre * RATE) + b; src += [0.0] * (n - len(src)); sides = []
    for off in (0, 23):
        total = [0.0] * n
        for length in (1557, 1617, 1491, 1422, 1277, 1356):
            L = length + off; buf = [0.0] * L; fb = 10 ** (-3 * L / RATE / tail); lp = 0.0; j = 0
            for i in range(n):
                y = buf[j]; lp = y + (lp - y) * damp; buf[j] = src[i] + lp * fb; total[i] += y
                j += 1
                if j == L: j = 0
        for length in (225, 556, 441):
            L = length + off; buf = [0.0] * L; j = 0
            for i in range(n):
                y = buf[j]; x = total[i] + y * .5; buf[j] = x; total[i] = y - x * .5
                j += 1
                if j == L: j = 0
        sides.append([x * wet * .33 for x in total])
    dry = b + [0.0] * (n - len(b))
    return [d + w for d, w in zip(dry, sides[0])], [d + w for d, w in zip(dry, sides[1])]


def loudness(channels, rate):
    """Lautester Moment (80 ms), so bewertet wie das Ohr hört: Tiefes und sehr Hohes zählt weniger."""
    best = 1e-9; win = max(1, int(.08 * rate)); hop = win // 2; a = math.exp(-TAU * 500 / rate); total = [0.0] * len(channels[0])
    for c in channels:
        lp = lp2 = 0.0; k2 = 1 - math.exp(-TAU * min(6000, rate * .4) / rate)
        for i, x in enumerate(c):
            lp = x + (lp - x) * a; y = x - lp * .75; lp2 += k2 * (y - lp2); total[i] += lp2 * lp2 / len(channels)
    total += [0.0] * win
    for i in range(0, len(total) - win + 1, hop): best = max(best, sum(total[i:i + win]) / win)
    return math.sqrt(best)

def read(path):
    with wave.open(str(path)) as w:
        data = array.array('h', w.readframes(w.getnframes())); c = w.getnchannels(); rate = w.getframerate()
    return [[x / 32768 for x in data[k::c]] for k in range(c)], rate

def write(name, s, goal):
    b = s.b; lo = 0.0; k = 1 - math.exp(-TAU * 38 / RATE)
    for i, x in enumerate(b): lo += k * (x - lo); b[i] = x - lo
    left, right = reverb(b, *(s.space or (.07, .15, .5, .004)))
    gain = goal / loudness([left, right], RATE)
    # Spitzen weich abrunden statt abschneiden, danach noch einmal auf die Wunschlautstärke.
    for _ in range(3):
        trial = [[x * gain if abs(x * gain) < .6 else math.copysign(.6 + .36 * math.tanh((abs(x * gain) - .6) / .36), x) for x in c] for c in (left, right)]
        gain *= min(1.6, goal / loudness(trial, RATE))
        if max(abs(x) for x in trial[0]) > .955: break
    top = max(max(map(abs, trial[0])), max(map(abs, trial[1]))); end = len(trial[0])
    while end > 400 and abs(trial[0][end - 1]) < top * .0015 and abs(trial[1][end - 1]) < top * .0015: end -= 1
    n = min(900, end // 4)
    for c in trial:
        del c[end:]
        for i in range(n): c[-1 - i] *= i / n
    data = array.array('h', (int(max(-1, min(1, x)) * 32000) for pair in zip(*trial) for x in pair))
    with wave.open(str(OUT / (name + '.wav')), 'wb') as w:
        w.setnchannels(2); w.setsampwidth(2); w.setframerate(RATE); w.writeframes(data.tobytes())

# ---------------------------------------------------------------- Die Klänge

SOUNDS = {}
#: So viele verschiedene Aufnahmen gibt es von Geräuschen, die ständig vorkommen.
TAKES = {'schritt': 4, 'landen': 3, 'sprung': 3, 'tick': 2, 'tropfen': 3}

def snd(name):
    def keep(f): SOUNDS[name] = f; return f
    return keep

# --- Figuren

@snd('schritt')
def _(s, v):
    r = s.r.uniform
    if v == 'a': s.body(0, r(300, 380), WOOD, .05, .5).noise(0, .035, r(1500, 2300), .5, HIT).thud(0, r(95, 120), .45, .06).noise(.012, .03, 4200, .12)
    if v == 'b': s.body(0, r(560, 740), MARIMBA, .09, .5, .002).bubble(0, r(330, 420), .4, .04)
    if v == 'c': s.body(0, r(1500, 2100), GLOCK, .16, .22, .002).noise(0, .05, r(2600, 3400), .35, SWELL).room(.2, .3)
@snd('landen')
def _(s, v):
    r = s.r.uniform
    if v == 'a': s.thud(0, r(82, 96), 1, .16).body(0, r(210, 250), WOOD, .09, .5).noise(0, .09, 1400, .4).crackle(.02, .08, 6, 1500, 5000, .2)
    if v == 'b': s.osc(0, .16, [(0, r(300, 360)), (.4, 120), (1, 170)], .8, HIT, 'tri').body(0, 330, MARIMBA, .12, .35)
    if v == 'c': s.thud(0, 110, .6, .12).noise(0, .22, [(0, 2600), (1, 700)], .5, HIT).body(.01, r(1100, 1300), VIBES, .3, .15).room(.25, .4)
@snd('sprung')
def _(s, v):
    r = s.r.uniform(.95, 1.06)
    if v == 'a': s.noise(0, .16, [(0, 500), (.5, 1700), (1, 2600)], .8, SWELL, q=1.4).body(0, 260 * r, WOOD, .05, .4).thud(0, 130, .3, .05)
    if v == 'b': s.boing(0, .26, [(0, 210 * r), (.5, 470 * r), (1, 640 * r)], .5, (22, .1)).bubble(0, 320, .3, .05)
    if v == 'c': s.osc(0, .28, [(0, 380 * r), (.6, 900 * r), (1, 1050 * r)], .35, SWELL, h=((1, 1), (2, .15))).whoosh(0, .24, [(0, 1500), (1, 5200)], .4).body(.1, 2093 * r, GLOCK, .3, .1).room(.25, .45)
@snd('ruf_funke')
def _(s, v):
    if v == 'a': s.noise(0, .32, [(0, 500), (.3, 1500), (1, 700)], .7, [(0, 0), (.12, 1), (.4, .5), (1, 0)], q=.8).crackle(.02, .4, 32, 900, 5000, .7, .005).voice(.02, .3, [(0, 330), (.5, 560), (1, 520)], ((750, 1, 5), (1500, .6, 6), (2900, .3, 7)), .35)
    if v == 'b': s.voice(0, .15, [(0, 420), (1, 700)], (([(0, 500), (1, 900)], 1, 5), (1700, .6, 7), (3000, .3, 8)), .8).voice(.19, .24, [(0, 560), (.5, 880), (1, 800)], (([(0, 600), (.5, 1000), (1, 800)], 1, 5), (1900, .6, 7), (3200, .3, 8)), .9).crackle(.2, .2, 8, 2000, 5000, .2)
    if v == 'c': s.run(0, H('A4 E5 A5'), .07, KALIMBA, .6, .45).osc(.0, .5, [(0, 440), (.4, 880), (1, 880)], .15, SWELL, vib=(7, .01), h=((1, 1), (2, .4), (3, .2))).crackle(.05, .4, 14, 2500, 7000, .25).room(.3, .5)
@snd('ruf_eis')
def _(s, v):
    if v == 'a': s.body(0, 1480, GLASS, .5, .5).body(.13, 1975, GLASS, .6, .5).noise(0, .02, 6000, .3).crackle(0, .12, 6, 4000, 9000, .25, .002).room(.12, .3)
    if v == 'b': s.voice(0, .16, [(0, 780), (1, 1080)], ((900, 1, 6), (2300, .7, 8), (3400, .3, 8)), .6).voice(.2, .26, [(0, 1180), (.6, 1390), (1, 1250)], ((1200, 1, 6), (2500, .7, 8), (3600, .3, 8)), .7).body(.2, 2637, GLOCK, .3, .15)
    if v == 'c': s.run(0, H('E6 H6 E7'), .08, BOX, .9, .4).pad(0, .7, H('E5 H5'), .12).glitter(.15, .4, 6, 3000, 7000, .07).room(.4, .7, .2)
@snd('greifen')
def _(s, v):
    if v == 'a': s.noise(0, .05, 1100, .6).noise(.02, .06, [(0, 2400), (1, 1500)], .4, SWELL).body(.015, 520, WOOD, .05, .35)
    if v == 'b': s.bubble(0, 380, .7, .08, 2.1).body(.05, 880, MARIMBA, .1, .35)
    if v == 'c': s.body(0, 1318, KALIMBA, .3, .35, .003).body(.05, 1760, KALIMBA, .35, .3, .003).room(.25, .35)
@snd('ablegen')
def _(s, v):
    if v == 'a': s.thud(0, 140, .7, .08).body(0, 390, WOOD, .08, .6).body(.055, 430, WOOD, .05, .25)
    if v == 'b': s.osc(0, .1, [(0, 520), (1, 190)], .7).body(.06, 392, MARIMBA, .14, .5)
    if v == 'c': s.body(0, 1046, KALIMBA, .35, .35, .003).body(.06, 784, KALIMBA, .45, .35, .003).room(.25, .35)
@snd('schild')
def _(s, v):
    if v == 'a': s.body(0, 1150, GLASS, .5, .5).body(0, 640, PAN, .25, .35).noise(0, .05, 3500, .5).thud(0, 160, .5, .1)
    if v == 'b': s.boing(0, .45, [(0, 700), (.3, 420), (1, 520)], .5, (24, .2)).body(0, 1046, MARIMBA, .15, .4)
    if v == 'c': s.osc(0, .6, [(0, 1400), (.15, 900), (1, 950)], .25, [(0, 0), (.03, 1), (.4, .5), (1, 0)], vib=(11, .02), h=((1, 1), (1.5, .6), (2.02, .4))).body(0, 1760, GLOCK, .7, .3).whoosh(0, .4, [(0, 5000), (1, 1200)], .3).room(.35, .5)
@snd('hilflos')
def _(s, v):
    if v == 'a': s.voice(0, .34, [(0, 520), (.3, 560), (1, 400)], ((800, 1, 5), (1500, .6, 6), (2800, .25, 7)), .7, breath=.15).voice(.38, .5, [(0, 430), (1, 250)], (([(0, 700), (1, 420)], 1, 5), (1200, .5, 6), (2600, .2, 7)), .7, breath=.2, vib=(7, .03))
    if v == 'b':
        for i, f in enumerate((392, 370, 349)): s.voice(i * .2, .18, [(0, f), (1, f * .94)], (([(0, 500), (.5, 1100), (1, 600)], 1, 3), (1500, .4, 5), (2500, .2, 5)), .6, vib=(0, 0))
        s.voice(.6, .5, [(0, 330), (1, 262)], (([(0, 500), (.3, 1000), (1, 420)], 1, 3), (1400, .4, 5), (2500, .2, 5)), .7, vib=(6, .03))
    if v == 'c': s.run(0, H('E5 C5 A4'), .2, BOX, .9, .4, .003).pad(0, 1.0, H('A3 C4'), .12).room(.4, .7)
@snd('gerettet')
def _(s, v):
    if v == 'a': s.run(0, H('G4 C5 E5 G5'), .085, KALIMBA, .7, .5).noise(0, .3, [(0, 700), (1, 3500)], .25, SWELL).crackle(.1, .4, 8, 3000, 7000, .12).room(.15, .35)
    if v == 'b': s.run(0, H('C5 E5 G5 C6'), .07, MARIMBA, .3, .55).bubble(.3, 520, .5, .09, 2).voice(.3, .22, [(0, 620), (1, 990)], ((950, 1, 5), (2000, .5, 6), (3100, .3, 7)), .4)
    if v == 'c': s.run(0, H('C5 G5 C6 E6 G6'), .08, BOX, 1.1, .35).pad(.1, 1.0, H('C4 G4 E5'), .13).glitter(.35, .5, 9, 2500, 7000, .07).room(.4, .8, .2)
@snd('sturz')
def _(s, v):
    if v == 'a': s.whoosh(0, .8, [(0, 1900), (1, 260)], .9, 1.6, [(0, 0), (.15, .7), (.7, 1), (1, 0)]).voice(.02, .55, [(0, 720), (1, 260)], (([(0, 1000), (1, 500)], 1, 5), (1700, .5, 6), (2900, .2, 7)), .35, [(0, 0), (.1, 1), (1, 0)])
    if v == 'b': s.osc(0, .72, [(0, 1500), (1, 230)], .5, [(0, 0), (.05, 1), (.85, .7), (1, 0)], vib=(9, .025), h=((1, 1), (2, .12), (3, .06))).thud(.76, 110, .8, .14).body(.76, 247, MARIMBA, .15, .4)
    if v == 'c': s.run(0, H('E6 C6 A5 G5 E5 C5 A4'), .075, BOX, .7, .3).whoosh(0, .8, [(0, 3500), (1, 400)], .4).room(.45, .8)

# --- Schmelzen, Frieren, Dampf

@snd('frieren')
def _(s, v):
    if v == 'a':
        s.noise(0, .6, [(0, 2500), (1, 7500)], .22, SWELL, q=.8)
        for i in range(9): s.crack(s.r.random() ** .8 * .5, s.r.uniform(1100, 2800), s.r.uniform(.25, .7), s.r.uniform(.04, .1))
        s.crack(.52, 900, .8, .16).room(.18, .4, .2)
    if v == 'b':
        for i, f in enumerate(H('C6 D6 E6 G6 A6 C7')): s.body(i * .055, f, GLOCK, .25, .3); s.noise(i * .055, .012, 5000, .3)
        s.body(.38, 2637, GLOCK, .5, .35).thud(.38, 220, .4, .07)
    if v == 'c': s.whoosh(0, .8, [(0, 1800), (1, 9000)], .35, 1.0).glitter(0, .6, 20, 2000, 8000, .12, .5).body(.6, 1568, GLASS, .9, .25).room(.45, .8, .1)
@snd('dampf')
def _(s, v):
    if v == 'a': s.noise(0, 1.25, [(0, 5200), (.3, 3600), (1, 2200)], .7, [(0, 0), (.04, 1), (.35, .55), (1, 0)], q=.6).noise(0, 1.1, 700, .3, SWELL).bubbles(0, .5, 26, 350, 1100, .35)
    if v == 'b': s.osc(.05, .8, [(0, 900), (.25, 1500), (.8, 1580), (1, 1100)], .22, HOLD, vib=(14, .02), h=((1, 1), (2, .3))).noise(0, 1.0, 3500, .5, HOLD, q=.9).bubbles(0, .3, 8, 400, 900, .4)
    if v == 'c': s.whoosh(0, 1.2, [(0, 700), (.5, 2600), (1, 5200)], .5, 1.1).pad(0, 1.2, H('E5 H5'), .1).glitter(.4, .7, 9, 3000, 8000, .06).room(.4, .8)
@snd('zischen')
def _(s, v):
    if v == 'a': s.noise(0, .75, [(0, 7500), (1, 3800)], .8, [(0, 0), (.02, 1), (.2, .6), (1, 0)], q=.55).crackle(0, .6, 46, 1800, 8000, .5, .003).noise(0, .1, 900, .4)
    if v == 'b': s.noise(0, .16, 6000, .7, HIT, q=.8).noise(.17, .5, [(0, 6500), (1, 2500)], .6, HIT, q=.9).osc(0, .3, [(0, 1100), (1, 420)], .2)
    if v == 'c': s.noise(0, .8, [(0, 9000), (1, 2800)], .5, HIT, q=.9).body(.02, 1318, GLASS, .7, .2).glitter(.05, .4, 6, 2500, 6000, .06).room(.35, .6)
@snd('schmelzen')
def _(s, v):
    if v == 'a': s.bubbles(0, .8, 30, 180, 620, .6, 1.35).noise(0, .85, [(0, 900), (1, 350)], .3, SWELL, 'low').crackle(0, .4, 8, 1500, 4000, .15)
    if v == 'b':
        for i in range(6): s.osc(i * .115, .16, [(0, 520 - i * 48), (.5, 300 - i * 26), (1, 380 - i * 34)], .6, HIT, h=((1, 1), (2, .2)))
    if v == 'c': s.osc(0, .9, [(0, 740), (1, 330)], .22, SWELL, vib=(5, .03), h=((1, 1), (2, .3), (3, .1))).run(.02, H('E6 C6 A5 E5'), .13, BOX, .7, .22).bubbles(.1, .6, 10, 500, 1100, .2).room(.35, .6)
@snd('fest')
def _(s, v):
    if v == 'a': s.crack(0, 760, .7, .1).thud(.01, 150, .7, .1).body(.02, 480, CHINA, .14, .4).crack(.07, 1300, .3, .05)
    if v == 'b': s.body(0, 330, MARIMBA, .15, .6).body(.07, 660, MARIMBA, .2, .6).noise(0, .02, 3000, .4)
    if v == 'c': s.body(0, 880, GLASS, .6, .35).body(.05, 1318, GLOCK, .7, .3).thud(0, 130, .4, .1).room(.3, .5)
@snd('plopp')
def _(s, v):
    if v == 'a': s.noise(0, .012, 2200, 1, [(0, 1), (1, 0)]).thud(0, 210, .9, .07).crackle(.02, .3, 22, 1200, 5000, .55, .005).noise(.01, .18, 1500, .3).body(.12, 520, WOOD, .04, .25).body(.21, 610, WOOD, .04, .15)
    if v == 'b': s.osc(0, .13, [(0, 160), (.6, 620), (1, 1150)], .9, [(0, 0), (.1, 1), (.7, .8), (1, 0)]).noise(.11, .05, 2600, .5).run(.14, H('G5 C6 E6'), .045, MARIMBA, .15, .35)
    if v == 'c': s.osc(0, .12, [(0, 260), (1, 1300)], .6, HOLD).glitter(.1, .45, 14, 1500, 6000, .12, .4).noise(.1, .3, [(0, 3000), (1, 7000)], .3).room(.35, .6)
@snd('knacken')
def _(s, v):
    if v == 'a':
        for i in range(5): s.crack(i * .045 + s.r.random() * .03, s.r.uniform(650, 1900), s.r.uniform(.4, .9), .045)
    if v == 'b':
        for i, f in enumerate((740, 880, 660, 990)): s.body(i * .055, f, WOOD, .05, .6); s.noise(i * .055, .008, 3500, .4)
    if v == 'c':
        for i in range(5): s.body(i * .05, s.r.choice(H('E6 G6 A6 C7 D7')), GLASS, .25, .25); s.noise(i * .05, .006, 6000, .4)
        s.room(.3, .4, .2)
@snd('glas')
def _(s, v):
    if v == 'a':
        s.noise(0, .05, 4500, 1.2, HIT, 'high').thud(0, 240, .5, .06)
        for i in range(34): s.body(.004 + s.r.random() ** 2.2 * .85, s.r.uniform(1700, 6800), GLASS, s.r.uniform(.06, .32), s.r.uniform(.05, .32), .0004, .05)
        s.room(.14, .3, .2)
    if v == 'b':
        s.body(0, 1318, GLOCK, .3, .5).noise(0, .04, 5000, .7)
        for i, f in enumerate(H('C7 A6 G6 E6 D6 C6 A5 G5')): s.body(.05 + i * .07 + s.r.random() * .02, f, GLOCK, .25, .3 - i * .02)
    if v == 'c': s.noise(0, .3, [(0, 9000), (1, 4000)], .5, HIT, 'high').glitter(0, .9, 30, 1500, 8000, .16, .7).pad(0, .9, H('A4 E5'), .06).room(.45, .9, .1)

# --- Wasser und Tropfen

@snd('platsch')
def _(s, v):
    if v == 'a': s.noise(0, .3, [(0, 3200), (.3, 1500), (1, 700)], .8, HIT, q=.6).thud(0, 170, .6, .1).bubbles(.03, .38, 30, 380, 1500, .5)
    if v == 'b': s.osc(0, .14, [(0, 700), (.5, 180), (1, 420)], .7).noise(.02, .16, 1700, .5).run(0, [], 0, GLOCK, 1).bubble(.16, 480, .5, .07, 1.9).bubble(.25, 700, .4, .06, 1.9).bubble(.32, 930, .3, .05, 1.9)
    if v == 'c': s.noise(0, .4, [(0, 4500), (1, 1500)], .4, HIT).bubbles(.02, .45, 16, 700, 2200, .3).body(.02, 784, KALIMBA, .7, .3).body(.1, 1174, KALIMBA, .7, .22).room(.4, .7)
@snd('tropfen')
def _(s, v):
    r = s.r.uniform(.92, 1.1)
    if v == 'a': s.noise(0, .008, 4500, .35).bubble(.012, 820 * r, .8, .07, 1.7).bubble(.075, 1250 * r, .3, .045, 1.5).room(.16, .35)
    if v == 'b': s.osc(0, .12, [(0, 1100 * r), (.4, 420 * r), (1, 1300 * r)], .7, HIT).body(.02, 1046 * r, MARIMBA, .1, .3)
    if v == 'c': s.bubble(0, 1100 * r, .4, .06, 1.5).body(.01, 1568 * r, BOX, .7, .35).room(.45, .7, .2)
@snd('gas')
def _(s, v):
    if v == 'a': s.noise(0, .75, [(0, 500), (.2, 1300), (1, 600)], .9, [(0, 0), (.06, 1), (.4, .6), (1, 0)], q=.6).noise(0, .7, 130, .7, HOLD, 'low').crackle(0, .5, 14, 800, 3500, .4)
    if v == 'b': s.osc(0, .5, [(0, 90), (.2, 210), (1, 120)], .6, HOLD, 'saw', (28, .1)).noise(0, .6, [(0, 700), (.3, 2200), (1, 900)], .6)
    if v == 'c': s.whoosh(0, .75, [(0, 300), (.35, 1900), (1, 700)], .7, 1.2).pad(0, .75, H('A3 E4'), .14).crackle(.1, .5, 10, 3000, 7000, .15).room(.3, .5)

# --- Fundstücke und Fortschritt

@snd('stern')
def _(s, v):
    if v == 'a': s.body(0, 1760, GLASS, .45, .45).body(.07, 2349, GLASS, .6, .5).crackle(0, .12, 10, 4000, 9000, .25, .002).room(.12, .3)
    if v == 'b': s.run(0, H('E6 A6'), .075, MARIMBA, .25, .6).body(.075, 3520, GLOCK, .4, .25).bubble(0, 600, .3, .05, 2)
    if v == 'c': s.run(0, H('C6 E6 G6 C7'), .05, BOX, .9, .32).glitter(.18, .45, 8, 3000, 8000, .08).room(.4, .7, .15)
@snd('kontrollpunkt')
def _(s, v):
    if v == 'a': s.body(0, 659, KALIMBA, 1.0, .5).body(.15, 988, KALIMBA, 1.2, .5).noise(0, .5, [(0, 500), (1, 1800)], .2, SWELL).crackle(.1, .6, 14, 1500, 5000, .15).room(.15, .35)
    if v == 'b': s.run(0, H('G4 C5 G5'), .1, MARIMBA, .35, .6).run(.3, H('E6'), 0, GLOCK, .5, .35).thud(0, 130, .4, .08)
    if v == 'c': s.run(0, H('E5 H5 E6'), .13, BOX, 1.4, .38).pad(0, 1.4, H('E4 H4 G#4'), .14).glitter(.4, .7, 7, 2500, 6000, .05).room(.45, .9, .2)
@snd('geschafft')
def _(s, v):
    if v == 'a':
        for i, ch in enumerate(('C4 G4 E5', 'F4 C5 A5', 'G4 D5 H5', 'C4 G4 C5 E5 C6')):
            for k, f in enumerate(H(ch)): s.body(i * .26 + k * .022, f, KALIMBA, 1.5 if i == 3 else .7, .42)
            s.thud(i * .26, 98, .35, .12)
        s.glitter(.9, .9, 10, 2000, 5000, .05, .5, GLASS).room(.2, .45)
    if v == 'b':
        for t, n in zip((0, .13, .26, .39, .65, .78), 'G4 C5 E5 G5 E5 G5'.split()): s.body(t, hz(n), MARIMBA, .3, .6); s.body(t, hz(n) * 2, GLOCK, .25, .15)
        s.run(.95, H('C5 E5 G5 C6'), .02, MARIMBA, .7, .45).run(.95, H('C7'), 0, GLOCK, 1, .3).thud(.95, 110, .7, .16).boing(1.15, .4, [(0, 300), (1, 600)], .15).room(.12, .3)
    if v == 'c': s.run(0, H('C5 E5 G5 C6 E6 G6 C7'), .11, BOX, 1.5, .3).pad(0, 1.0, H('C4 G4 E5'), .13).pad(.75, 1.9, H('C4 G4 C5 E5 G5'), .13, [(0, 0), (.15, 1), (.5, .8), (1, 0)]).glitter(.8, 1.2, 18, 2500, 8000, .07, .8).room(.5, 1, .15)
@snd('raetsel')
def _(s, v):
    if v == 'a': s.body(0, 300, WOOD, .08, .5).noise(0, .03, 2500, .4).run(.1, H('G4 C5 E5 G5'), .09, KALIMBA, 1.0, .45).body(.46, hz('C6'), KALIMBA, 1.3, .45).room(.18, .4)
    if v == 'b': s.run(0, H('C5 E5 D5 F5 E5 G5'), .065, MARIMBA, .25, .55).run(.42, H('C6 E6'), .02, MARIMBA, .5, .5).run(.42, H('C7'), 0, GLOCK, .8, .3).bubble(.38, 350, .4, .07, 2)
    if v == 'c': s.run(0, H('A5 C6 E6 A6 C7 E7'), .075, BOX, 1.3, .3).pad(.1, 1.4, H('A3 E4 C5 E5'), .13).glitter(.5, .7, 10, 3000, 8000, .06).room(.5, .9, .15)
@snd('stufe')
def _(s, v):
    if v == 'a': s.noise(0, .75, [(0, 300), (1, 3200)], .4, [(0, 0), (.9, 1), (1, 0)]).crackle(.1, .7, 26, 1200, 6000, .3).run(0, H('C4 E4 G4 C5 E5 G5'), .11, KALIMBA, .9, .42).run(.72, H('C5 G5 C6 E6'), .015, KALIMBA, 1.4, .4).thud(.72, 90, .7, .2).room(.2, .45)
    if v == 'b': s.osc(0, .5, [(0, 260), (1, 1300)], .25, HOLD, h=((1, 1), (2, .2))).run(0, H('C5 D5 E5 G5 A5 C6'), .08, MARIMBA, .25, .5).run(.52, H('C5 E5 G5 C6'), .015, MARIMBA, .6, .5).run(.52, H('E7 C7 E7 G7'), .09, GLOCK, .5, .25).thud(.52, 110, .7, .15)
    if v == 'c': s.run(0, H('C5 D5 E5 G5 A5 C6 D6 E6 G6 C7'), .065, BOX, 1.2, .28).pad(0, .8, H('F4 C5'), .12).pad(.6, 1.7, H('C4 G4 E5 G5'), .15, [(0, 0), (.12, 1), (.5, .7), (1, 0)]).glitter(.65, 1.0, 16, 2500, 8000, .08).room(.5, 1, .15)
@snd('zaehlen')
def _(s, v):
    if v == 'a': s.body(0, 1174, KALIMBA, .3, .5).body(.05, 1760, GLASS, .3, .25)
    if v == 'b': s.body(0, 784, MARIMBA, .14, .6).body(.05, 1174, MARIMBA, .18, .6).noise(0, .01, 3500, .3)
    if v == 'c': s.body(0, 1174, BOX, .7, .4).body(.06, 2349, BOX, .7, .3).room(.35, .55, .2)
@snd('hinweis')
def _(s, v):
    if v == 'a': s.body(0, 784, KALIMBA, .6, .45).body(.13, 1046, KALIMBA, .8, .45).room(.15, .35)
    if v == 'b': s.osc(0, .1, [(0, 620), (1, 900)], .5).osc(.13, .18, [(0, 820), (.6, 1300), (1, 1240)], .5).body(.13, 1318, MARIMBA, .2, .3)
    if v == 'c': s.run(0, H('H5 E6'), .12, BOX, 1.0, .35, .004).pad(0, .8, H('E5'), .08).room(.4, .7, .2)
@snd('falsch')
def _(s, v):
    if v == 'a': s.body(0, 230, WOOD, .1, .7).thud(0, 120, .6, .1).body(.15, 185, WOOD, .13, .8).thud(.15, 92, .7, .14)
    if v == 'b': s.boing(0, .2, [(0, 330), (1, 270)], .5, (30, .08), ((1, 1), (2, .6), (3, .5), (4, .2))).boing(.2, .34, [(0, 250), (1, 165)], .6, (24, .12), ((1, 1), (2, .6), (3, .5), (4, .2)))
    if v == 'c': s.body(0, 466, BOX, .6, .4, .003).body(.02, 494, BOX, .5, .25, .003).body(.19, 349, BOX, .8, .45, .003).pad(0, .7, H('F3 H3'), .1).room(.3, .5)
@snd('tor')
def _(s, v):
    if v == 'a':
        for i in range(26): s.noise(s.r.random() * .8, .018, s.r.uniform(900, 2400), s.r.uniform(.2, .6), HIT, q=1.2)
        s.voice(.02, .9, [(0, 300), (.2, 420), (1, 380)], ((700, 1, 3), (1150, .7, 4), (2600, .2, 4)), .35, [(0, 0), (.15, 1), (.6, .6), (1, 0)], .5, (5, .03), .4).run(0, H('G4 C5 E5 G5'), .09, KALIMBA, .6, .4).room(.25, .4)
    if v == 'b':
        for t, n, d in ((0, 'C5', .1), (.12, 'C5', .1), (.24, 'E5', .1), (.36, 'G5', .5)):
            for k in (1, 1.5): s.osc(t, d, hz(n) * k, .3 / k, HOLD, 'saw', (6, .008))
            s.body(t, hz(n), MARIMBA, .2, .4)
        s.noise(.36, .5, 6000, .25)
    if v == 'c': s.run(0, H('C6 E6 G6 C7 G6 C7'), .08, BOX, 1, .32).pad(.1, 1.1, H('C5 E5 G5'), .12).glitter(.3, .8, 16, 2500, 8000, .09).room(.45, .8, .15)
@snd('klatsch')
def _(s, v):
    if v == 'a': s.noise(0, .035, 1500, 1.2, [(0, 1), (.2, .6), (1, 0)], q=.8).noise(.006, .05, 900, .6).body(.05, 1046, KALIMBA, .5, .25).body(.1, 1568, KALIMBA, .5, .25).room(.25, .3)
    if v == 'b': s.noise(0, .03, 2200, 1).bubble(.02, 420, .6, .07, 2).run(.05, H('G5 C6 E6'), .05, MARIMBA, .2, .5)
    if v == 'c': s.noise(0, .05, 3500, .6).run(.01, H('C6 G6 C7'), .05, BOX, .9, .33).glitter(.05, .4, 9, 3000, 8000, .1).room(.4, .6, .15)

# --- Menü

@snd('klick')
def _(s, v):
    if v == 'a': s.body(0, 900, WOOD, .04, .7).noise(0, .008, 3500, .5)
    if v == 'b': s.bubble(0, 620, .8, .055, 1.9)
    if v == 'c': s.body(0, 1568, BOX, .3, .5, .002).room(.25, .35)
@snd('tick')
def _(s, v):
    r = s.r.uniform(.94, 1.06)
    if v == 'a': s.body(0, 1500 * r, WOOD, .022, .7).noise(0, .005, 5000, .3)
    if v == 'b': s.body(0, 1174 * r, MARIMBA, .06, .7)
    if v == 'c': s.body(0, 2349 * r, GLOCK, .14, .4, .002).room(.2, .25)
@snd('wusch')
def _(s, v):
    if v == 'a': s.whoosh(0, .55, [(0, 350), (.5, 1700), (1, 450)], 1, .9).noise(.05, .4, 180, .5, SWELL, 'low')
    if v == 'b': s.osc(0, .45, [(0, 300), (.5, 1000), (1, 480)], .3, SWELL, h=((1, 1), (2, .1))).whoosh(0, .5, [(0, 700), (.5, 2800), (1, 800)], .7, 1.8)
    if v == 'c': s.whoosh(0, .65, [(0, 900), (.6, 6500), (1, 3000)], .6, 1.1).glitter(.15, .45, 9, 2500, 7000, .06).room(.4, .6)

# --- Mechanik

@snd('einrasten')
def _(s, v):
    if v == 'a': s.thud(0, 95, 1, .16).body(0, 260, WOOD, .12, .6).body(.055, 1250, PAN, .12, .3).noise(.055, .012, 3800, .6)
    if v == 'b': s.body(0, 262, MARIMBA, .16, .7).body(.09, 523, MARIMBA, .22, .7).noise(.09, .012, 3000, .4).thud(0, 130, .5, .09)
    if v == 'c': s.thud(0, 110, .6, .14).body(.02, 1046, BOX, .8, .35).body(.09, 1568, BOX, .9, .35).room(.35, .55)
@snd('hebel')
def _(s, v):
    if v == 'a':
        for i in range(5): s.body(i * .075, 620 + i * 40, PAN, .05, .4); s.noise(i * .075, .012, 2600, .5)
        s.thud(.42, 85, 1, .22).body(.42, 210, PAN, .5, .45).body(.42, 330, WOOD, .12, .5)
    if v == 'b':
        for i in range(6): s.body(i * .06, 392 * 2 ** (i * 2 / 12), MARIMBA, .1, .5)
        s.boing(.38, .4, [(0, 260), (1, 180)], .5, (20, .18)).thud(.38, 120, .8, .13)
    if v == 'c': s.run(0, H('A5 H5 C6 D6 E6'), .07, BOX, .5, .25).thud(.4, 95, .7, .2).run(.4, H('A4 E5 A5 E6'), .015, BOX, 1.1, .32).room(.35, .6)
@snd('schalter')
def _(s, v):
    if v == 'a': s.noise(0, .008, 3200, .8).body(0, 1100, PAN, .05, .4).noise(.055, .01, 2300, .9).body(.055, 740, WOOD, .06, .6)
    if v == 'b': s.body(0, 988, MARIMBA, .08, .6).body(.06, 1318, MARIMBA, .14, .6)
    if v == 'c': s.noise(0, .01, 4500, .4).body(.01, 1318, BOX, .7, .4).pad(.02, .35, H('E5'), .1).room(.3, .45)
@snd('gleiten')
def _(s, v):
    if v == 'a': s.noise(0, .65, [(0, 900), (.3, 2300), (1, 1500)], .6, [(0, 0), (.1, 1), (.7, .6), (1, 0)], q=.8).noise(0, .65, 260, .5, HOLD, 'low').crackle(0, .55, 24, 2000, 6000, .2)
    if v == 'b': s.osc(0, .55, [(0, 330), (1, 760)], .35, HOLD, h=((1, 1), (2, .15))).noise(0, .55, [(0, 1500), (1, 3200)], .4, HOLD, q=2)
    if v == 'c': s.whoosh(0, .65, [(0, 1800), (1, 5200)], .5, 1.4).osc(0, .65, [(0, 1046), (1, 1318)], .15, SWELL, vib=(6, .01)).glitter(.1, .5, 6, 3000, 7000, .05).room(.4, .6)
@snd('rollen')
def _(s, v):
    if v == 'a':
        for i in range(15): s.body(i * .045 + s.r.random() * .012, s.r.uniform(170, 260), WOOD, .06, s.r.uniform(.25, .6)); s.noise(i * .045, .025, s.r.uniform(500, 1100), .3)
        s.noise(0, .7, 150, .7, HOLD, 'low')
    if v == 'b':
        for i in range(9): s.body(i * .075, (262, 294, 330)[i % 3], MARIMBA, .09, .5 - i * .02)
    if v == 'c': s.noise(0, .7, [(0, 300), (.5, 700), (1, 350)], .5, SWELL).run(0, H('A4 E4 A4 E4 A4 E4'), .11, BOX, .4, .22).room(.3, .5)

# --- Töne im Rätsel (gleiche Tonhöhe wie bisher)

for _i, _f in enumerate((523.25, 587.33, 659.26, 783.99, 880.0)):
    def _tone(s, v, f=_f):
        if v == 'a': s.body(0, f, GLASS, 1.2, .5, .002).osc(0, .9, f, .3, [(0, 0), (.08, 1), (.5, .5), (1, 0)]).noise(0, .01, 5000, .2).room(.15, .4)
        if v == 'b': s.body(0, f, MARIMBA, .6, .7).body(0, f * 2, MARIMBA, .25, .12)
        if v == 'c': s.body(0, f, BOX, 1.3, .5, .002).osc(0, 1.0, f, .15, SWELL).body(.01, f * 4, GLOCK, .4, .05).room(.4, .7, .2)
    SOUNDS['ton%d' % (_i + 1)] = _tone

# --- Tiere und Uhr

@snd('quak')
def _(s, v):
    if v == 'a': s.voice(0, .15, [(0, 760), (.4, 1150), (1, 980)], ((1700, 1, 4), (2900, .7, 5), (4300, .3, 5)), .8, [(0, 0), (.1, 1), (.8, .8), (1, 0)], .3, (0, 0)).voice(.18, .2, [(0, 1050), (.3, 1000), (1, 620)], ((1500, 1, 4), (2600, .7, 5), (4000, .3, 5)), .7, [(0, 0), (.1, 1), (1, 0)], .4, (0, 0))
    if v == 'b': s.voice(0, .22, [(0, 250), (.2, 290), (1, 200)], (([(0, 700), (.3, 1250), (1, 800)], 1, 3), (1900, .8, 5), (3100, .4, 5)), .9, vib=(0, 0), rough=.5).voice(.25, .2, [(0, 240), (1, 185)], (([(0, 700), (.3, 1150), (1, 700)], 1, 3), (1800, .8, 5), (3000, .4, 5)), .7, vib=(0, 0), rough=.5)
    if v == 'c': s.osc(0, .13, [(0, 900), (1, 1500)], .4, HOLD, h=((1, 1), (2, .4), (3, .2))).osc(.16, .2, [(0, 1450), (1, 880)], .4, HIT, h=((1, 1), (2, .4), (3, .2))).body(.0, 1760, BOX, .6, .2).room(.35, .5)
@snd('piep')
def _(s, v):
    if v == 'a': s.osc(0, .07, [(0, 3300), (.4, 4400), (1, 3700)], .5, HOLD).osc(.1, .1, [(0, 3500), (.3, 4900), (1, 3300)], .6, HOLD, vib=(40, .03)).noise(0, .18, 5200, .08, SWELL)
    if v == 'b': s.voice(0, .09, [(0, 1100), (1, 1700)], ((1800, 1, 5), (3300, .6, 6)), .7, vib=(0, 0)).voice(.12, .13, [(0, 1300), (.6, 2000), (1, 1700)], ((2100, 1, 5), (3500, .6, 6)), .8, vib=(0, 0))
    if v == 'c': s.osc(0, .08, [(0, 2100), (1, 2800)], .4, HOLD).osc(.11, .12, [(0, 2400), (1, 3200)], .4, HOLD).body(.11, 3136, GLOCK, .5, .15).room(.35, .5, .2)
@snd('schnurren')
def _(s, v):
    if v == 'a':
        for i in range(44): s.noise(i * .04, .036, 330 + 120 * math.sin(i * .28), .9 * (.55 + .45 * math.sin(i * .28)), SWELL, 'low', 1.5); s.osc(i * .04, .036, 95, .35 * (.6 + .4 * math.sin(i * .28)), SWELL)
    if v == 'b': s.voice(0, 1.7, [(0, 78), (.45, 92), (.55, 74), (1, 86)], (([(0, 300), (.45, 480), (.55, 300), (1, 450)], 1, 3), (900, .4, 4), (2100, .15, 5)), .9, [(0, 0), (.1, 1), (.45, .8), (.5, .35), (.6, 1), (1, 0)], .1, (24, .06), .3)
    if v == 'c':
        for i in range(36): s.noise(i * .045, .04, 420, .5 * (.6 + .4 * math.sin(i * .3)), SWELL, 'low')
        s.pad(0, 1.7, H('A3 E4'), .15).run(.2, H('E6 A6'), .5, BOX, 1.0, .12).room(.35, .6)
@snd('miau')
def _(s, v):
    m = lambda t, d, f, vol, br: s.voice(t, d, f, (([(0, 450), (.3, 1050), (.65, 850), (1, 380)], 1, 4), ([(0, 2300), (.4, 1700), (1, 900)], .7, 6), (3300, .25, 6)), vol, [(0, 0), (.15, .8), (.45, 1), (1, 0)], br, (6, .012))
    if v == 'a': m(0, .62, [(0, 520), (.25, 760), (.6, 700), (1, 440)], .8, .12)
    if v == 'b': m(0, .22, [(0, 700), (.5, 1000), (1, 900)], .7, .04); m(.25, .42, [(0, 800), (.3, 1150), (1, 620)], .8, .04)
    if v == 'c': m(0, .6, [(0, 620), (.3, 880), (1, 587)], .5, .05); s.body(.0, 1760, BOX, .8, .15).body(.25, 1174, BOX, .8, .15).room(.4, .6)
@snd('fauchen')
def _(s, v):
    if v == 'a': s.noise(0, .7, [(0, 2600), (.25, 4300), (1, 3000)], 1, [(0, 0), (.08, 1), (.5, .7), (1, 0)], q=1.1).noise(0, .65, 1100, .45, HOLD, q=2).voice(0, .5, [(0, 180), (1, 130)], ((900, 1, 4), (1900, .6, 5)), .2, HIT, .5, (0, 0), .7)
    if v == 'b': s.noise(0, .1, 5000, .7).noise(.09, .55, [(0, 3500), (.5, 6000), (1, 3500)], .9, HOLD, q=2).voice(.02, .2, [(0, 700), (1, 1100)], ((1300, 1, 4), (2600, .7, 5)), .4, vib=(30, .1))
    if v == 'c': s.noise(0, .7, [(0, 6500), (1, 2400)], .7, HIT, q=1.4).body(0, 220, PAN, .8, .25).body(.02, 233, BOX, .8, .25).room(.35, .6)
@snd('schnarchen')
def _(s, v):
    if v == 'a': s.voice(0, .62, [(0, 62), (1, 74)], ((480, 1, 3), (1150, .5, 4), (2300, .2, 4)), .8, SWELL, .5, (0, 0), .7).noise(.68, .55, [(0, 1400), (1, 800)], .35, SWELL, q=1)
    if v == 'b': s.voice(0, .5, [(0, 85), (1, 110)], (([(0, 400), (1, 700)], 1, 3), (1400, .5, 4)), .8, SWELL, .1, (27, .15), .4).osc(.6, .55, [(0, 1250), (1, 620)], .35, SWELL, vib=(9, .02))
    if v == 'c': s.noise(0, .6, [(0, 300), (1, 600)], .5, SWELL).osc(.6, .6, [(0, 880), (1, 587)], .2, SWELL, vib=(5, .02), h=((1, 1), (2, .2))).run(.65, H('E6 H5'), .22, BOX, .8, .15).room(.35, .6)
@snd('kuckuck')
def _(s, v):
    if v == 'a':
        for t, f, d in ((0, 784, .2), (.23, 622, .3)): s.osc(t, d, [(0, f * 1.02), (.2, f), (1, f * .985)], .5, HOLD, h=((1, 1), (2, .1), (3, .16))).noise(t, d, f * 2, .22, HOLD, q=2); s.body(t, 350, WOOD, .04, .2)
        s.room(.15, .35)
    if v == 'b':
        for t, f, d in ((0, 784, .18), (.23, 622, .28)): s.voice(t, d, [(0, f * .94), (.15, f), (1, f * .97)], ((f, 1, 4), (1300, .3, 5), (2700, .1, 6)), .8, vib=(0, 0)); s.body(t, f, MARIMBA, .18, .35)
    if v == 'c':
        for t, f in ((0, 784), (.23, 622.25)): s.body(t, f, BOX, 1.0, .4, .003).osc(t, .3, f, .2, SWELL)
        s.room(.45, .8, .2)

# --- Toaster

@snd('toast')
def _(s, v):
    if v == 'a': s.thud(0, 115, .9, .13).noise(0, .05, 1700, .7, q=.7).crackle(.01, .2, 26, 900, 4200, .7, .006)
    if v == 'b': s.osc(0, .13, [(0, 420), (1, 110)], .8, HIT, 'tri').body(.02, 294, MARIMBA, .14, .5).crackle(.03, .14, 8, 1500, 4000, .4)
    if v == 'c': s.thud(0, 100, .8, .16).noise(0, .25, [(0, 2500), (1, 600)], .4).body(.01, 587, KALIMBA, .5, .25).room(.3, .45)
@snd('toaster_warnt')
def _(s, v):
    if v == 'a':
        s.osc(0, .88, [(0, 92), (1, 150)], .4, [(0, 0), (.2, .5), (.9, 1), (1, 0)], 'saw', (17, .05))
        for i in range(17): s.body(i * .052, s.r.uniform(480, 760), PAN, .07, .1 + i * .018)
        s.crackle(.2, .65, 22, 1500, 5000, .3)
    if v == 'b':
        for i in range(8): s.osc(i * .108, .1, [(0, 180 + i * 34), (1, 230 + i * 40)], .4 + i * .05, HOLD, 'saw'); s.body(i * .108, 392 * 2 ** (i / 12), MARIMBA, .1, .4)
    if v == 'c': s.pad(0, .9, H('A2 D#3 A3'), .3, [(0, 0), (.85, 1), (1, 0)]).run(0, H('A4 A#4 H4 C5 C#5 D5 D#5 E5'), .108, BOX, .4, .28).whoosh(0, .9, [(0, 300), (1, 3200)], .4, 1.4, [(0, 0), (.9, 1), (1, 0)]).room(.3, .5)
@snd('toaster_schiesst')
def _(s, v):
    if v == 'a': s.noise(0, .02, 2600, 1).body(0, 330, PAN, .35, .6).body(.01, 1480, PAN, .4, .25).thud(0, 130, .8, .12).boing(.02, .3, [(0, 190), (1, 150)], .3, (34, .1)).whoosh(.03, .25, [(0, 700), (1, 2600)], .5)
    if v == 'b': s.body(0, 1318, GLOCK, .5, .5).boing(0, .5, [(0, 160), (.3, 520), (1, 420)], .7, (19, .2)).thud(0, 140, .5, .08)
    if v == 'c': s.body(0, 1760, GLOCK, .9, .4).body(0, 880, BOX, .9, .35).whoosh(0, .4, [(0, 500), (1, 5000)], .6).thud(0, 120, .5, .12).room(.35, .55)
@snd('toaster_huepft')
def _(s, v):
    if v == 'a': s.thud(0, 62, 1.2, .3).body(0, 190, PAN, .35, .6).body(.03, 470, PAN, .25, .3).noise(0, .12, 900, .5).body(.12, 520, PAN, .12, .15)
    if v == 'b': s.osc(0, .26, [(0, 240), (.4, 62), (1, 95)], 1, HIT, 'tri').boing(.05, .36, [(0, 210), (1, 150)], .4, (16, .25))
    if v == 'c': s.thud(0, 58, 1.2, .35).body(0, 220, PAN, .7, .3).noise(0, .4, [(0, 1600), (1, 300)], .4).room(.4, .7)
@snd('toaster_schlaeft')
def _(s, v):
    if v == 'a': s.osc(0, 1.1, [(0, 190), (1, 38)], .5, [(0, 0), (.03, 1), (.7, .6), (1, 0)], 'saw', (13, .04)).noise(.2, 1.0, [(0, 3000), (1, 700)], .3, SWELL).body(1.1, 1318, PAN, .9, .3).crackle(1.0, .7, 9, 1500, 4000, .15)
    if v == 'b': s.voice(0, 1.1, [(0, 260), (.3, 300), (1, 85)], (([(0, 400), (.4, 850), (1, 350)], 1, 3), (1400, .4, 4)), .8, vib=(7, .03), rough=.2).body(1.15, 1046, GLOCK, .8, .5).bubble(1.45, 380, .3, .08, 1.8)
    if v == 'c': s.run(0, H('E6 C6 A5 G5 E5 C5'), .17, BOX, 1.1, .32, .003).pad(.1, 1.9, H('C4 G4 E4'), .13).body(1.15, 2093, GLOCK, 1.2, .18).room(.45, .9, .2)

# --- Kühlschrank: Wind, Schnee, Frostbart

@snd('wind')
def _(s, v):
    e = [(0, 0), (.25, .8), (.55, 1), (1, 0)]
    if v == 'a': s.noise(0, 2.0, [(0, 280), (.35, 950), (.6, 700), (1, 300)], .9, e, q=1.6).noise(0, 2.0, [(0, 900), (.4, 2300), (1, 1100)], .35, e, q=3).noise(0, 2.0, 200, .5, e, 'low')
    if v == 'b': s.osc(.1, 1.7, [(0, 420), (.3, 780), (.5, 640), (.7, 860), (1, 380)], .22, e, vib=(5, .02), h=((1, 1), (2, .15))).noise(0, 1.9, [(0, 500), (.4, 1800), (1, 600)], .7, e, q=2)
    if v == 'c': s.noise(0, 2.0, [(0, 700), (.5, 3200), (1, 1200)], .5, e, q=1.3).pad(0, 2.0, H('E4 H4 F#5'), .12, e).glitter(.4, 1.2, 12, 3000, 8000, .05).room(.45, .9)
@snd('weggeweht')
def _(s, v):
    if v == 'a': s.noise(0, .65, [(0, 500), (.3, 2200), (1, 900)], 1, [(0, 0), (.12, 1), (1, 0)], q=1).voice(.03, .4, [(0, 500), (.5, 820), (1, 700)], ((900, 1, 5), (1800, .5, 6)), .35, breath=.2)
    if v == 'b': s.osc(0, .6, [(0, 380), (.8, 1450), (1, 1300)], .4, HOLD, vib=(13, .04), h=((1, 1), (2, .12))).noise(0, .5, [(0, 900), (1, 3500)], .5, SWELL, q=1.5)
    if v == 'c': s.whoosh(0, .7, [(0, 900), (1, 6500)], .7, 1.1).run(.05, H('A5 C6 E6 A6'), .07, BOX, .7, .25).room(.4, .7)
@snd('schneeball')
def _(s, v):
    if v == 'a': s.noise(0, .1, 900, 1, HIT, 'low').thud(0, 130, .7, .1).crackle(.01, .28, 48, 900, 3600, .5, .008)
    if v == 'b': s.osc(0, .12, [(0, 480), (1, 130)], .8, HIT, 'tri').noise(0, .16, 1400, .7, q=.8).bubble(.1, 330, .3, .06)
    if v == 'c': s.noise(0, .3, [(0, 2600), (1, 900)], .7).thud(0, 120, .5, .12).glitter(.03, .4, 11, 2500, 7000, .09, .35).room(.35, .6)
@snd('frostbart_holt_luft')
def _(s, v):
    e = [(0, 0), (.85, 1), (1, 0)]
    if v == 'a': s.noise(0, .82, [(0, 380), (1, 1700)], .9, e, q=1.4).noise(0, .82, [(0, 1500), (1, 3800)], .3, e, q=2).osc(0, .8, [(0, 62), (1, 84)], .3, e, 'saw', (19, .05))
    if v == 'b': s.voice(0, .8, [(0, 110), (1, 250)], (([(0, 350), (1, 900)], 1, 3), ([(0, 900), (1, 1900)], .6, 4)), .7, e, .7, (9, .04)).osc(0, .8, [(0, 300), (1, 980)], .18, e)
    if v == 'c': s.whoosh(0, .82, [(0, 500), (1, 5500)], .7, 1.2, e).pad(0, .85, H('E3 A#3 E4'), .22, e).glitter(.3, .5, 10, 3000, 8000, .06).room(.25, .4)
@snd('frostbart_wirft')
def _(s, v):
    if v == 'a': s.voice(0, .3, [(0, 160), (1, 88)], ((600, 1, 3), (1100, .6, 4), (2400, .2, 5)), .7, HIT, .3, (0, 0), .4).whoosh(.02, .4, [(0, 500), (.4, 2100), (1, 700)], .8).thud(0, 85, .6, .12)
    if v == 'b': s.osc(0, .16, [(0, 130), (1, 520)], .8, HOLD, 'tri').noise(.12, .06, 2200, .8).whoosh(.12, .3, [(0, 900), (1, 3000)], .6, 1.6).voice(0, .2, [(0, 220), (1, 160)], ((700, 1, 3), (1200, .5, 4)), .5)
    if v == 'c': s.whoosh(0, .45, [(0, 700), (.4, 5000), (1, 1600)], .7).body(0, 294, PAN, .5, .25).glitter(.05, .35, 8, 2500, 7000, .1).room(.35, .5)
@snd('frostbart_brummt')
def _(s, v):
    if v == 'a':
        s.voice(0, 1.2, [(0, 105), (.2, 122), (1, 58)], (([(0, 400), (.25, 720), (1, 380)], 1, 3), (1050, .6, 4), (2300, .2, 5)), .9, [(0, 0), (.06, 1), (.5, .8), (1, 0)], .25, (6, .03), .55)
        for i in range(8): s.body(.05 + s.r.random() * .7, s.r.uniform(1500, 3800), ICE, .25, .14)
        s.room(.2, .45)
    if v == 'b':
        for t, f, d in ((0, 150, .3), (.33, 135, .28), (.64, 115, .5)): s.voice(t, d, [(0, f), (.3, f * 1.15), (1, f * .8)], (([(0, 400), (.4, 900), (1, 420)], 1, 3), (1300, .5, 4), (2500, .2, 5)), .9, vib=(8, .04), rough=.3)
    if v == 'c': s.pad(0, 1.4, H('A1 E2 A#2'), .5, HOLD).osc(0, 1.2, [(0, 130), (1, 62)], .4, HOLD, 'tri', (7, .04)).glitter(.05, .9, 14, 1800, 6000, .1, .5, ICE).room(.5, .9)
@snd('frostbart_gaehnt')
def _(s, v):
    y = (([(0, 350), (.35, 800), (.7, 600), (1, 320)], 1, 3), ([(0, 800), (.4, 1250), (1, 850)], .6, 4), (2400, .15, 5))
    if v == 'a': s.noise(0, .8, [(0, 500), (1, 1500)], .4, SWELL, q=1.3).voice(.35, 1.7, [(0, 95), (.35, 165), (1, 62)], y, .9, [(0, 0), (.25, .9), (.5, 1), (1, 0)], .35, (4, .02), .25).room(.2, .45)
    if v == 'b': s.voice(0, 1.5, [(0, 170), (.4, 370), (1, 120)], y, .9, SWELL, .1, (5, .03)).osc(1.55, .5, [(0, 700), (1, 380)], .3, SWELL, vib=(8, .03)).bubble(2.05, 330, .3, .08, 1.8)
    if v == 'c': s.voice(0, 1.6, [(0, 120), (.4, 200), (1, 85)], y, .5, SWELL, .2, (4, .02)).pad(0, 2.1, H('E3 H3 G4'), .2).run(.9, H('H5 G5 E5 H4'), .24, BOX, 1.1, .22).room(.5, .9)

# ---------------------------------------------------------------- Ablauf

def one(job):
    name, v = job
    old, rate = read(OLD / (name + '.wav')); goal = loudness(old, rate)
    for take in range(TAKES.get(name, 1)):
        s = Snd('%s%s%d' % (name, v, take)); SOUNDS[name](s, v)
        write('%s_%s%s' % (name, v, take + 1 if take else ''), s, goal)
    return name

if __name__ == '__main__':
    OUT.mkdir(parents=True, exist_ok=True)
    jobs = [(n, v) for n in (sys.argv[1:] or SOUNDS) for v in 'abc']
    with ProcessPoolExecutor(6) as pool: list(pool.map(one, jobs))
    print(len(SOUNDS), 'Geräusche,', len(list(OUT.glob('*.wav'))), 'Dateien')
