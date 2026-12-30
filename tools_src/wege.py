"""Legt die geraden Teile eines Abschnitts als gewundenen Weg in den Raum: um Ecken, zurück, hinauf und hinunter.

Im Bauplan (abschnitte.py) läuft jeder Abschnitt weiter gerade nach -z. l.weg(z, ...) schneidet ihn bei z durch,
der nächste Teil wird versetzt aufgebaut und dazwischen entsteht ein Gang mit Treppe, Rampe oder Aufzug.
Im Spiel rechnet route.gd zwischen Bauplan und Raum um."""
import math

HOLZ, FLIESE, ZUCKER, KERAMIK, METALL, TOAST, STEIN, PAPIER = range(8)
WARM = [('0.52, 0.13, 0.08', PAPIER), ('0.70, 0.52, 0.24', PAPIER), ('0.36, 0.5, 0.62', METALL), ('0.56, 0.38, 0.27', HOLZ), ('0.16, 0.34, 0.46', PAPIER), ('0.78, 0.52, 0.28', TOAST)]
KALT = [('0.62, 0.78, 0.88', KERAMIK), ('0.30, 0.46, 0.74', PAPIER), ('0.36, 0.52, 0.62', METALL), ('0.80, 0.90, 0.96', ZUCKER)]
RISE = 0.95      # höher zieht sich niemand hoch
FALL = 1.4       # hinunter darf es weiter sein, das ist aber eine Einbahnstraße


def n3(*v): return 'Vector3(' + ', '.join(str(round(x + 0.0, 3)) for x in v) + ')'


class Rect:
    def __init__(s, x0, x1, z0, z1, y, st, kind, top=None, look=None, name=None):
        s.x0, s.x1 = sorted((x0, x1)); s.z0, s.z1 = sorted((z0, z1)); s.y = y; s.st = st; s.kind = kind
        s.top = y if top is None else top; s.look = look; s.name = name


def steps(r, x0, x1, z0, z1, ya, yb, along, st, l, art):
    """Füllt das Feld von ya nach yb. along: Richtung, in die gelaufen wird (x+, x-, z+, z-). Anfang und Ende gehören den Nachbarn."""
    x0, x1 = sorted((x0, x1)); z0, z1 = sorted((z0, z1)); dh = yb - ya; long = abs(x1 - x0) if along[0] == 'x' else abs(z1 - z0)
    if art == 'rampe':
        assert abs(dh) / long < .6, (l.name, 'Rampe zu steil', dh, long)
        r.append(Rect(x0, x1, z0, z1, min(ya, yb), st, 'rampe', max(ya, yb))); r[-1].along = along; r[-1].ya = ya; r[-1].yb = yb
        return
    if art == 'aufzug':
        assert dh > 1.2 and long >= 3.6, (l.name, 'Aufzug', dh, long)
        r.append(Rect(x0, x1, z0, z1, ya, st, 'aufzug', yb)); return
    n = max(1, math.ceil(abs(dh) / (RISE if dh > 0 else FALL) - 1e-6)); parts = max(n - 1, 1)
    assert long / parts >= 1.15, (l.name, 'Treppe zu eng', long, n)
    for i in range(parts):
        a, b = i / parts, (i + 1) / parts; y = ya + dh * (i + 1) / n if n > 1 else min(ya, yb)
        if along[0] == 'x':
            q = (x0 + (x1 - x0) * a, x0 + (x1 - x0) * b) if along == 'x+' else (x1 - (x1 - x0) * a, x1 - (x1 - x0) * b); box = (*q, z0, z1)
        else:
            lo, hi = min(z0, z1), max(z0, z1); q = (lo + (hi - lo) * a, lo + (hi - lo) * b) if along == 'z+' else (hi - (hi - lo) * a, hi - (hi - lo) * b); box = (x0, x1, *q)
        looks = KALT if l.cold else WARM; l.tritt = getattr(l, 'tritt', 0) + 1
        r.append(Rect(*box, y, st, 'tritt', look=looks[l.tritt % len(looks)])); r[-1].base = min(ya, yb)


def lay(l):
    """Rechnet Versätze, Flächen und Wege aus."""
    h = l.w / 2; cuts = l.cuts; r = []; ways = []; off = [(l.at0[0], l.at0[1], l.at0[2])] if hasattr(l, 'at0') else [(0.0, 0.0, 0.0)]
    end = min(b for a, b, *_ in l.strips)
    def height(z, front):
        for a, b, y, void in l.strips:
            if abs((a if front else b) - z) < .01: return y
        raise AssertionError((l.name, 'kein Boden an', z))
    for i, c in enumerate(cuts):
        z, art, p = c['z'], c['art'], c; st = 2 * i + 1
        for cy, cz in l.cps: assert cz > z or z >= cz + 1.59, (l.name, 'Kontrollpunkt zu nah am Schnitt', z, cz)
        for a, b in l.riddles: assert not a - .3 < z < b, (l.name, 'Schnitt im Rätsel', z, a, b)
        for a, b, *_ in l.sides: assert not b < z < a, (l.name, 'Schnitt in Seitenfläche', z, a, b)
        ox, oy, oz = off[-1]; X = ox; Z = z + oz; Y = height(z, False) + oy; yn = height(z, True)
        s = p.get('s', 1); dh = p.get('dh', 0); D = p.get('D', 8); mw = p.get('mw', 5.2); via = p.get('via', 'treppe'); Y2 = Y + dh
        if art == 'seite':      # um die Ecke nach links (-1) oder rechts (1)
            NX = X + s * p.get('S', 22); zb = Z - D
            r.append(Rect(X - h, X + h, zb, Z, Y, st, 'platz'))
            a, b = X + s * h, NX - s * h; m0, m1 = zb + .9, zb + .9 + mw
            if dh:
                if via == 'aufzug' and abs(b - a) > 4.6:   # erst hinüber, dann hinauf
                    mid = b - s * 4.0; r.append(Rect(a, mid, m0, m1, Y, st, 'platz')); steps(r, mid, b, m0, m1, Y, Y2, 'x+' if s > 0 else 'x-', st, l, via)
                else: steps(r, a, b, m0, m1, Y, Y2, 'x+' if s > 0 else 'x-', st, l, via)
            else: r.append(Rect(a, b, m0, m1, Y, st, 'platz'))
            r.append(Rect(NX - h, NX + h, zb, zb + mw + 1.8, Y2, st, 'platz')); mz = (m0 + m1) / 2
            way = [(X, Y, Z), (X, Y, mz), (a, Y, mz), (b, Y2, mz), (NX, Y2, mz), (NX, Y2, zb)]; nz = zb
        elif art == 'kehre':    # um die Ecke und auf die Kamera zu zurück
            aw = p.get('aw', 6.0); R = p['R']; S = p.get('S', 9.2 + aw + 1.5 + h); NX = X + s * S; zb = Z - D; zf = Z + R; F = p.get('F', 6.5)
            a0 = X + s * (h + 1.6); a1 = a0 + s * aw; ax = (a0 + a1) / 2; mz = zb + mw / 2 + .4
            r.append(Rect(X - h, X + h, zb, Z, Y, st, 'platz')); r.append(Rect(X + s * h, a0, zb + .4, zb + .4 + mw, Y, st, 'platz'))
            t0 = zb + .8 + mw; t1 = zf - .4   # Treppe im Gang
            r.append(Rect(a0, a1, zb, t0, Y, st, 'platz'))
            run = max(p.get('lang', 0), 3.4 * abs(dh) if via == 'rampe' else 1.35 * abs(dh) + 1.4, 4.0) if dh else 0
            if dh:
                q = t0 + max((t1 - t0 - run) * p.get('teil', .5), 0); assert q + run <= t1 + .01, (l.name, 'Gang zu kurz', t1 - t0, run)
                if q < t0 + .3: q = t0   # sonst bliebe ein Spalt, und dort stünde eine Wand
                else: r.append(Rect(a0, a1, t0, q, Y, st, 'platz'))
                steps(r, a0, a1, q, q + run, Y, Y2, 'z+', st, l, via); t0 = q + run
            if t0 < zf - .05: r.append(Rect(a0, a1, t0, zf, Y2, st, 'platz'))
            r.append(Rect(a0, NX + s * h, zf, zf + F, Y2, st, 'platz')); m2 = zf + F / 2
            way = [(X, Y, Z), (X, Y, mz), (ax, Y, mz), (ax, Y2, m2), (NX, Y2, m2), (NX, Y2, zf)]; nz = zf
            if dh: way[3:3] = [(ax, Y, q), (ax, Y2, q + run)]
        elif art == 'hoch':     # geradeaus weiter, aber auf einer anderen Ebene, seitlich versetzt um jog
            jog = p.get('jog', 0); NX = X + jog; A = p.get('A', 4.5); B = p.get('B', 4.5); q = D - A - B; tx = X + p.get('tx', jog / 2); tw = p.get('tw', 5.2) / 2; zb = Z - D
            r.append(Rect(X - h, X + h, Z - A, Z, Y, st, 'platz')); steps(r, tx - tw, tx + tw, Z - A - q, Z - A, Y, Y2, 'z-', st, l, via)
            assert X - h <= tx - tw and tx + tw <= X + h and NX - h <= tx - tw and tx + tw <= NX + h, (l.name, 'Treppe neben dem Weg')
            r.append(Rect(NX - h, NX + h, zb, zb + B, Y2, st, 'platz'))
            way = [(X, Y, Z), (tx, Y, Z - A / 2), (tx, Y, Z - A), (tx, Y2, zb + B), (NX, Y2, zb + B / 2), (NX, Y2, zb)]; nz = zb
        if p.get('irr'):        # Sackgasse auf der anderen Seite: Man weiß erst einmal nicht, wohin
            e = p['irr']; lift = p.get('irrh', .7); x = X - s * h
            r.append(Rect(x, x - s * e, zb + .5, zb + 6.5, Y + lift, st, 'platz')); c['nische'] = (x - s * e / 2, Y + lift, zb + 3.5)
        ways.append(way); off.append((NX, Y2 - yn, nz - z))
    for a, b, y, void in l.strips:
        k = sum(1 for c in cuts if (a + b) / 2 < c['z']); o = off[k]
        r.append(Rect(o[0] - h, o[0] + h, b + o[2], a + o[2], y + o[1], 2 * k, 'leer' if void else 'boden'))
    for a, b, d, t, color, pattern, n in l.sides:
        k = sum(1 for c in cuts if (a + b) / 2 < c['z']); o = off[k]
        r.append(Rect(o[0] + h, o[0] + h + d, b + o[2], a + o[2], t + o[1], 2 * k, 'seite', look=(color, pattern), name=f'Seite{n}'))
    return off, r, ways


def check(l, r):
    """Flächen verschiedener Teile dürfen sich weder berühren noch überdecken, und keine hohe Fläche darf vor einer niedrigen stehen."""
    bad = 0
    for i, a in enumerate(r):
        for b in r[i + 1:]:
            if a.st == b.st and a.st % 2 == 0: continue
            gx = max(a.x0, b.x0) - min(a.x1, b.x1); gz = max(a.z0, b.z0) - min(a.z1, b.z1)
            if gx < -.01 and gz < -.01: print(l.name, 'ÜBERLAPPT', a.kind, a.st, (a.x0, a.x1, a.z0, a.z1), b.kind, b.st, (b.x0, b.x1, b.z0, b.z1)); bad += 1
            elif abs(a.st - b.st) > 1 and gx < 1.1 and gz < 1.1: print(l.name, 'ZU NAH', a.kind, a.st, (a.x0, a.x1, a.z0, a.z1), b.kind, b.st, (b.x0, b.x1, b.z0, b.z1)); bad += 1
    hidden = {}
    for a in r:
        if a.kind in ('leer', 'rampe'): continue
        for b in r:
            if b.st == a.st or min(a.x1, b.x1) - max(a.x0, b.x0) < 1 or b.z1 > a.z0 + .1 or a.top - b.y < .5: continue
            reach = (a.top - b.y - .6) / math.tan(math.radians(40)) - (a.z0 - b.z1)
            if reach > 1.2: hidden[(a.st, b.st)] = max(hidden.get((a.st, b.st), 0), round(reach, 1))
    if hidden: print(l.name, 'verdeckt (Teil vorn, Teil hinten: Meter)', hidden)
    assert not bad, l.name


def gaps(rect, side, r):
    """Stücke dieser Kante, an die keine andere Fläche stößt."""
    if side in 'lr': lo, hi, at = rect.z0, rect.z1, rect.x0 if side == 'l' else rect.x1
    else: lo, hi, at = rect.x0, rect.x1, rect.z0 if side == 'b' else rect.z1
    probe = at + (-.05 if side in 'lb' else .05); free = [(lo, hi)]
    for o in r:
        if o is rect: continue
        a, b, c, d = (o.z0, o.z1, o.x0, o.x1) if side in 'lr' else (o.x0, o.x1, o.z0, o.z1)
        if not c - .001 < probe < d + .001: continue
        free = [q for f in free for q in ((f[0], min(f[1], a)), (max(f[0], b), f[1])) if q[1] - q[0] > .02]
    return free, at


def build(l, r):
    """Schreibt Gänge, Wände und unsichtbare Grenzen."""
    def put(*a, **k): l.fixed.add(len(l.n)); l.block(*a, **k)
    n = 0; w = 0; rear = 0
    r = sorted(r, key=lambda q: (q.st, -q.z1))
    for q in r:
        cx, cz, sx, sz = (q.x0 + q.x1) / 2, (q.z0 + q.z1) / 2, q.x1 - q.x0, q.z1 - q.z0
        if q.kind == 'seite': put(q.name, cx, q.y, cz, sx, q.y + 13.0, sz, *q.look)
        elif q.kind == 'platz':
            n += 1; low = min([o.y for o in r if o.st == q.st] + [q.y]); put(f'Platz{n}', cx, q.y, cz, sx, q.y - low + 1.4, sz, l.tone, l.ground)
        elif q.kind == 'tritt': n += 1; put(f'Tritt{n}', cx, q.y, cz, sx, q.y - q.base + 1.2, sz, *q.look)
        elif q.kind == 'rampe':
            n += 1; dh = q.yb - q.ya; long = sx if q.along[0] == 'x' else sz; tilt = math.degrees(math.atan2(dh, long)); full = math.hypot(dh, long) + .12
            # Drehung um z hebt die rechte Seite, Drehung um x senkt die hintere
            turn = dict(rotation_degrees=n3(0, 0, tilt if q.along == 'x+' else -tilt)) if q.along[0] == 'x' else dict(rotation_degrees=n3(tilt if q.along == 'z-' else -tilt, 0, 0))
            size = (full, .5, sz) if q.along[0] == 'x' else (sx, .5, full)
            put(f'Rampe{n}', cx, (q.ya + q.yb) / 2, cz, *size, '0.72, 0.50, 0.26' if not l.cold else '0.62, 0.78, 0.88', HOLZ if not l.cold else METALL, **turn)
        elif q.kind == 'aufzug':
            n += 1; put(f'Aufzug{n}', cx, q.y, cz, sx - .06, .5, sz - .06, '0.72, 0.60, 0.30' if not l.cold else '0.62, 0.78, 0.88', METALL, parent='World', script='lift', rise=round(q.top - q.y, 3))
    last = max(q.st for q in r); end = min(q.z0 for q in r if q.st == last and q.kind != 'seite'); k = 0
    for q in r:
        for side in 'lrbf':
            free, at = gaps(q, side, r)
            for a, b in free:
                k += 1; low, high = q.y - 4, q.top + 16; mid = (a + b) / 2; out = .3 if side in 'rf' else -.3
                where = (at + out, high, mid, .6, high - low, b - a) if side in 'lr' else (mid, high, at + out, b - a, high - low, .6)
                put(f'Grenze{k}', *where, invisible=True)
                if not l.wall or q.kind in ('tritt', 'rampe', 'aufzug', 'seite') or b - a < 1.4: continue
                look = (l.wallc, 10 if l.cold else 9)
                if side == 'l': w += 1; put(f'Wand{w}', at - .5, q.y + 2.5, mid, 1, 4.2, b - a, *look)
                elif side == 'b' and q.st == last and abs(at - end) < .1: put('WandEnde', mid, q.y + 2.5, at - .5, b - a + 2, 4.2, 1, *look)
                elif side == 'b' and q.kind != 'leer': rear += 1; put(f'Rueck{rear}', mid, q.y + 2.5, at - .5, b - a, 4.2, 1, *look)


def route(l, off, r, ways):
    """Knoten, aus dem route.gd den Weg liest."""
    floats = lambda v: ', '.join(str(round(x + 0.0, 3)) for x in v)
    boxes = ', '.join(f'AABB({floats((q.x0, q.y - 1.6, q.z0, q.x1 - q.x0, q.top - q.y + 13, q.z1 - q.z0))})' for q in r)
    text = lambda key, other: 'PackedStringArray(' + ', '.join('"' + c.get(key, other) + '"' for c in l.cuts) + ')'
    end = min(b for a, b, *_ in l.strips)
    l.fixed.add(len(l.n))
    l.node('Weg', 'Node', 'World', True, script='ExtResource("weg")', cuts=f'PackedFloat32Array({floats(c["z"] for c in l.cuts)})', last=float(end),
        offsets=f'PackedVector3Array({floats(x for o in off for x in o)})', areas=f'Array[AABB]([{boxes}])', stations=f'PackedInt32Array({", ".join(str(q.st) for q in r)})',
        ways=f'Array[PackedVector3Array]([{", ".join("PackedVector3Array(" + floats(x for p in w for x in p) + ")" for w in ways)}])',
        looks=text('blick', 'Wo geht es weiter?'), advice=text('rat', 'Hier geht es weiter. Schaut euch um.'))


def plan_picture(l, r, ways, scale=1.0):
    """Grobe Karte von oben für die Konsole. Ziffern: Höhe in Metern."""
    x0 = min(q.x0 for q in r); z0 = min(q.z0 for q in r); x1 = max(q.x1 for q in r); z1 = max(q.z1 for q in r)
    out = []
    z = z0
    while z < z1:
        line = ''; x = x0
        while x < x1:
            q = next((q for q in r if q.x0 <= x + .75 < q.x1 and q.z0 <= z + 1.2 < q.z1), None)
            line += ' ' if q is None else {'leer': '~', 'rampe': '/', 'aufzug': 'A'}.get(q.kind, '0123456789abcdefghijk'[max(0, int(round(q.y)))])
            x += 1.5
        out.append(line.rstrip()); z += 2.4
    return '\n'.join(out)
