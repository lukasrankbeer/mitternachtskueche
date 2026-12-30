"""Welche Fassung jedes Geräuschs im Spiel ist, ausgesucht am 30.12.2026. Wer hier nicht steht, blieb beim ursprünglichen Klang aus klang.py.
Einbauen, im Ordner newGame: python tools_src/klangwahl.py, dann python tools_src/klangwahl_ergebnis.py"""
import array, math, shutil, wave
from pathlib import Path

GEWAEHLT = {
    'a': 'klick landen schnarchen schild frieren dampf zischen plopp knacken glas tropfen raetsel zaehlen hinweis tor einrasten schalter piep schnurren kuckuck toaster_warnt toaster_schiesst toast wind weggeweht frostbart_gaehnt',  # Echt
    'b': 'ruf_funke ruf_eis hilflos sturz schmelzen platsch stufe rollen miau fauchen toaster_huepft schneeball frostbart_holt_luft frostbart_wirft frostbart_brummt',  # Verspielt
    'c': 'tick stern greifen ablegen gerettet klatsch fest gas kontrollpunkt geschafft falsch gleiten toaster_schlaeft wusch ton1 ton2 ton3 ton4 ton5',  # Zauber
}
NAMEN = {name: v for v, liste in GEWAEHLT.items() for name in liste.split()}

# Zu spitz: Höhen oberhalb dieser Frequenz sanft absenken, gleich laut wie vorher.
WEICHER = {'zischen': 2400}

def weicher(datei, hz):
    with wave.open(str(datei)) as w: p = w.getparams(); d = array.array('h', w.readframes(p.nframes))
    k = 1 - math.exp(-2 * math.pi * hz / p.framerate); aus = [0.0] * len(d)
    for c in range(p.nchannels):
        y = 0.0
        for i in range(c, len(d), p.nchannels): y += k * (d[i] - y); aus[i] = y
    laut = lambda s: math.sqrt(sum(x * x for x in s))
    g = min(laut(d) / laut(aus), 32000 / max(map(abs, aus)))
    with wave.open(str(datei), 'wb') as w: w.setparams(p); w.writeframes(array.array('h', (int(x * g) for x in aus)).tobytes())

if __name__ == '__main__':
    ziel = Path('game/sound'); n = 0
    for name, v in NAMEN.items():
        for take in ('', '2', '3', '4'):
            quelle = Path('entwickler/fassungen') / f'{name}_{v}{take}.wav'
            if quelle.exists():
                shutil.copyfile(quelle, ziel / (f'{name}_{take}.wav' if take else f'{name}.wav')); n += 1
            elif not take: raise SystemExit(f'{quelle} fehlt')
    for name, hz in WEICHER.items(): weicher(ziel / f'{name}.wav', hz)
    print(len(NAMEN), 'Geräusche,', n, 'Dateien eingebaut')
