"""Welche Fassung jedes Geräuschs im Spiel ist, ausgesucht am 30.12.2026. Wer hier nicht steht, blieb beim ursprünglichen Klang aus klang.py.
Einbauen, im Ordner newGame: python tools_src/klangwahl.py, dann python tools_src/klangwahl_ergebnis.py"""
import shutil
from pathlib import Path

GEWAEHLT = {
    'a': 'klick landen schnarchen schild frieren dampf zischen plopp knacken glas tropfen raetsel zaehlen hinweis tor einrasten schalter piep schnurren kuckuck toaster_warnt toaster_schiesst toast wind weggeweht frostbart_gaehnt',  # Echt
    'b': 'ruf_funke ruf_eis hilflos sturz schmelzen platsch stufe rollen miau fauchen toaster_huepft schneeball frostbart_holt_luft frostbart_wirft frostbart_brummt',  # Verspielt
    'c': 'tick stern greifen ablegen gerettet klatsch fest gas kontrollpunkt geschafft falsch gleiten toaster_schlaeft wusch ton1 ton2 ton3 ton4 ton5',  # Zauber
}
NAMEN = {name: v for v, liste in GEWAEHLT.items() for name in liste.split()}

if __name__ == '__main__':
    ziel = Path('game/sound'); n = 0
    for name, v in NAMEN.items():
        for take in ('', '2', '3', '4'):
            quelle = ziel / 'auswahl' / f'{name}_{v}{take}.wav'
            if quelle.exists():
                shutil.copyfile(quelle, ziel / (f'{name}_{take}.wav' if take else f'{name}.wav')); n += 1
            elif not take: raise SystemExit(f'{quelle} fehlt')
    print(len(NAMEN), 'Geräusche,', n, 'Dateien eingebaut')
