"""Schreibt die Effekte: python tools_src/effekte.py
Das Spiel liest game/scripts/look/efx_recipes.gd und zeichnet alles selbst (siehe efx.gd).
Mit --effekseer [name ...] entstehen zusätzlich .efkproj und .efkefc in entwickler/effekseer, zum Ansehen und Ausprobieren.
Jeder Effekt ist eine Liste von Schichten. Die .efkproj lassen sich im Effekseer-Editor öffnen, er wandelt sie auch um.
Zeiten in Bildern (60 je Sekunde), Wege in Metern je Bild."""
import json, subprocess, sys
from pathlib import Path

OUT = Path('entwickler/effekseer')
REZEPTE = Path('game/scripts/look/efx_recipes.gd')
TOOL = Path('tools/effekseer/Effekseer1.80.8Win/Tool/bin/Effekseer.exe')
EWIG = None
MISCHEN, LEUCHTEN = 1, 2
FLACH = 2          # liegt auf dem Boden
FLUG = 4           # zeigt in Flugrichtung

def span(tag, v):
    a, b = v if isinstance(v, tuple) else (v, v)
    return f'<{tag}><Center>{(a + b) / 2}</Center><Max>{max(a, b)}</Max><Min>{min(a, b)}</Min></{tag}>'
def xyz(tag, v): return f'<{tag}>' + ''.join(span(n, x) for n, x in zip('XYZ', v)) + f'</{tag}>'
def rgba(tag, c):  # nur ganze Zahlen, sonst verwirft Effekseer die Farbe und alles bleibt unsichtbar
    return f'<{tag}>' + ''.join(f'<{n}><Center>{x}</Center><Max>{x}</Max><Min>{x}</Min></{n}>' for n, x in zip('RGBA', c)) + f'</{tag}>'
def fest(tag, c): return f'<{tag}>' + ''.join(f'<{n}>{x}</{n}>' for n, x in zip('RGBA', c)) + f'</{tag}>'

class Schicht(str):
    """Der Effekseer-Knoten als Text, dazu dieselben Werte für das Spiel."""
    werte: dict

def schicht(name, bild, zahl=EWIG, jede=1.0, warte=0, leben=30, ort=(0, 0, 0), weg=(0, 0, 0), zug=(0, 0, 0), gross=(0.5, 0.5), form=None,
            farbe=(255, 255, 255, 255), ende=None, art=LEUCHTEN, dreh=None, wirbel=0, blende=(2, 8), lage=0, folge=False, ring=None, gebunden=False, kinder=()):
    """gross: Anfang und Ende. form: Breite und Höhe dazu. ring: (außen Anfang, außen Ende, innen Anfang, innen Ende). dreh: Anfangswinkel in Grad."""
    ende = ende or (*farbe[:3], 0)
    x = f'<Node><Name>{name}</Name><CommonValues><MaxGeneration>' + ('<Infinite>True</Infinite>' if zahl is EWIG else f'<Value>{zahl}</Value>') + '</MaxGeneration>'
    if gebunden: x += '<LocationEffectType>2</LocationEffectType>'
    x += span('Life', leben) + span('GenerationTime', jede) + span('GenerationTimeOffset', warte) + '</CommonValues>'
    x += '<LocationValues><Type>1</Type><PVA>' + xyz('Location', ort) + xyz('Velocity', weg) + xyz('Acceleration', zug) + '</PVA></LocationValues>'
    if lage == FLACH: x += '<RotationValues><Type>1</Type><PVA>' + xyz('Rotation', (90, 0, dreh or 0)) + xyz('Velocity', (0, 0, wirbel)) + '</PVA></RotationValues>'
    elif dreh is not None or wirbel: x += '<RotationValues><Type>1</Type><PVA>' + xyz('Rotation', (0, 0, dreh or 0)) + xyz('Velocity', (0, 0, wirbel)) + '</PVA></RotationValues>'
    a, b = gross
    if ring: pass
    elif form:
        f = lambda v, k: tuple(q * k for q in v) if isinstance(v, tuple) else v * k
        x += '<ScalingValues><Type>2</Type><Easing>' + xyz('Start', (f(a, form[0]), f(a, form[1]), 1)) + xyz('End', (f(b, form[0]), f(b, form[1]), 1)) + '</Easing></ScalingValues>'
    else: x += '<ScalingValues><Type>4</Type><SingleEasing>' + span('Start', a) + span('End', b) + '</SingleEasing></ScalingValues>'
    x += f'<RendererCommonValues><ColorTexture>Texture/{bild}.png</ColorTexture><AlphaBlend>{art}</AlphaBlend>'
    if blende[0]: x += f'<FadeInType>1</FadeInType><FadeIn><Frame>{blende[0]}</Frame></FadeIn>'
    if blende[1]: x += f'<FadeOutType>1</FadeOutType><FadeOut><Frame>{blende[1]}</Frame></FadeOut>'
    if folge:
        lang = (sum(leben) / 2 if isinstance(leben, tuple) else leben) / 64
        x += f'<UV>2</UV><UVAnimation><AnimationParams><Start><X>0</X><Y>0</Y></Start><Size><X>128</X><Y>128</Y></Size><FrameLength><Value>{max(1, round(lang))}</Value></FrameLength><FrameCountX>8</FrameCountX><FrameCountY>8</FrameCountY><LoopType>0</LoopType></AnimationParams></UVAnimation>'
    x += '</RendererCommonValues>'
    if ring:
        o0, o1, i0, i1 = ring
        paar = lambda t, p, q: f'<{t}>2</{t}><{t}_Easing><Start>{span("X", p)}{span("Y", 0)}</Start><End>{span("X", q)}{span("Y", 0)}</End></{t}_Easing>'
        x += '<DrawingValues><Type>4</Type><Ring><Billboard>2</Billboard><VertexCount>40</VertexCount>' + paar('Outer', o0, o1) + paar('Inner', i0, i1)
        x += fest('OuterColor_Fixed', farbe) + fest('CenterColor_Fixed', farbe) + fest('InnerColor_Fixed', farbe) + '</Ring></DrawingValues>'
    else:
        x += f'<DrawingValues><Type>2</Type><Sprite><Billboard>{lage or (3 if dreh is not None or wirbel else 0)}</Billboard><ColorAll>2</ColorAll><ColorAll_Easing>{rgba("Start", farbe)}{rgba("End", ende)}</ColorAll_Easing></Sprite></DrawingValues>'
    knoten = Schicht(x + '<Children>' + ''.join(kinder) + '</Children></Node>')
    paar = lambda v: [min(v), max(v)] if isinstance(v, tuple) else [v, v]
    drei = lambda v: [paar(q) for q in v]
    knoten.werte = dict(bild=bild, zahl=0 if zahl is EWIG else zahl, jede=jede, warte=warte, leben=paar(leben), ort=drei(ort), weg=drei(weg), zug=[sum(paar(q)) / 2 for q in zug],
        von=paar(gross[0]), bis=paar(gross[1]), form=list(form or (1, 1)), farbe=list(farbe), ende=list(ende if not ring else farbe), leuchtet=art == LEUCHTEN, dreh=paar(dreh or 0), wirbel=paar(wirbel),
        blende=list(blende), lage={FLACH: 1, FLUG: 2}.get(lage, 0), folge=max(1, round(sum(paar(leben)) / 2 / 64)) if folge else 0, ring=list(ring or ()))
    return knoten

def r(a, b=None): return (-a, a) if b is None else (a, b)
WARM, GLUT, ROT = (255, 214, 120, 255), (255, 120, 30, 255), (255, 50, 10, 0)
KALT, HELL, BLAU = (190, 240, 255, 255), (255, 255, 255, 255), (90, 190, 255, 255)
DAMPF, RUSS = (215, 205, 240, 150), (70, 50, 80, 120)
GRAD = (0, 360)

def funkenflug(zahl=EWIG, jede=2.0, ort=(0, 0, 0), kraft=.06, **p):
    return schicht('Funkenflug', 'strich', zahl, jede, leben=(24, 52), ort=ort, weg=(r(kraft * .7), r(kraft * .5, kraft * 1.5), r(kraft * .7)), zug=(0, -.0016, 0), gross=((.12, .26), .04), form=(.5, 1.3), farbe=WARM, ende=ROT, lage=FLUG, **p)
def tropfen(zahl, kraft=.09, ort=(r(.2), .05, r(.2)), **p):
    return schicht('Tropfen', 'tropfen', zahl, .1, leben=(26, 44), ort=ort, weg=(r(kraft * .6), r(kraft * .6, kraft * 1.5), r(kraft * .6)), zug=(0, -.0052, 0), gross=((.08, .2), .05), form=(.8, 1.2), art=MISCHEN, **p)
def welle(gross, leben=26, farbe=(255, 255, 255, 170), warte=0, bild='welle', **p):
    return schicht('Welle', bild, 1, 1, warte, leben, ort=(0, .06, 0), farbe=farbe, ring=(.1, gross, .02, gross * .72), lage=FLACH, blende=(0, leben - 4), **p)
def blitz(gross, farbe=WARM, leben=9): return schicht('Blitz', 'punkt', 1, leben=leben, ort=(0, .4, 0), gross=(gross * .5, gross), farbe=farbe, blende=(0, leben - 2))
def strahlen(gross, farbe=WARM, leben=24): return schicht('Strahlen', 'strahlen', 1, leben=leben, ort=(0, .5, 0), gross=(gross * .4, gross), farbe=farbe, dreh=GRAD, wirbel=.8, blende=(2, leben - 6))

EFFEKTE = {
    # Dauerhaft an Figuren und Dingen
    'aura_funke': [
        schicht('Zungen', 'flammen', jede=5, leben=(30, 44), ort=(r(.13), (.52, .66), r(.1)), weg=(r(.002), (.006, .012), 0), gross=((.5, .72), (.42, .6)), farbe=(255, 255, 255, 215), ende=(255, 120, 60, 0), folge=True, gebunden=True),
        schicht('Glut', 'punkt', jede=5, leben=(40, 80), ort=(r(.2), (.5, 1.0), r(.2)), weg=(r(.007), (.012, .03), r(.007)), gross=((.05, .1), .02), farbe=WARM, ende=ROT),
        schicht('Rauchfaden', 'rauch', jede=26, leben=(60, 80), ort=(r(.05), 1.35, 0), weg=(r(.003), .012, 0), gross=(.25, .8), farbe=RUSS, art=MISCHEN, dreh=GRAD, folge=True)],
    'aura_eis': [
        schicht('Kaeltenebel', 'rauch', jede=12, leben=(55, 80), ort=(r(.3), .12, r(.3)), weg=(r(.006), .001, r(.006)), gross=((.4, .6), (.9, 1.2)), farbe=(190, 235, 255, 80), art=MISCHEN, dreh=GRAD, wirbel=r(.6), folge=True),
        schicht('Flocken', 'flocke', jede=14, leben=(60, 100), ort=(r(.5), (.5, 1.2), r(.45)), weg=(r(.004), (-.009, -.003), r(.004)), gross=((.09, .19), .06), farbe=(225, 248, 255, 230), dreh=GRAD, wirbel=r(2), blende=(14, 20)),
        schicht('Glitzern', 'stern', jede=18, leben=(16, 26), ort=(r(.35), (.3, .85), r(.35)), gross=((.12, .26), .02), farbe=HELL, blende=(6, 10))],
    'glut': [
        schicht('Flaemmchen', 'flammen', jede=6, leben=(44, 76), ort=(r(1.9), (.28, .42), r(1.9)), weg=(0, .004, 0), gross=((.7, 1.5), (.55, 1.1)), farbe=(255, 250, 235, 245), ende=(255, 90, 40, 0), folge=True),
        schicht('Funken', 'strich', jede=11, leben=(40, 80), ort=(r(2), .05, r(2)), weg=(r(.012), (.02, .05), r(.012)), zug=(0, -.0004, 0), gross=((.08, .18), .03), form=(.5, 1.2), farbe=WARM, ende=ROT, lage=FLUG),
        schicht('Hitzeschleier', 'rauch', jede=22, leben=(70, 100), ort=(r(1.8), .2, r(1.8)), weg=(r(.003), (.01, .02), 0), gross=(.7, 1.9), farbe=(255, 120, 50, 34), dreh=GRAD, folge=True)],
    'sprudel': [
        schicht('Blasen', 'blase', jede=11, leben=(30, 60), ort=(r(1.9), -.02, r(1.9)), weg=(0, .0012, 0), gross=((.05, .1), (.12, .24)), farbe=(210, 240, 255, 200), art=MISCHEN, blende=(8, 3)),
        schicht('Ringe', 'ring', jede=34, leben=(50, 80), ort=(r(1.8), .03, r(1.8)), gross=(.15, (.7, 1.2)), farbe=(190, 235, 255, 90), lage=FLACH, blende=(10, 40)),
        schicht('Blinken', 'stern', jede=16, leben=(14, 26), ort=(r(1.9), .06, r(1.9)), gross=((.15, .34), .03), farbe=HELL, blende=(6, 10))],
    'kerze': [
        schicht('Flamme', 'flammen', jede=6, leben=(30, 40), ort=(r(.02), .3, 0), gross=(.62, .55), form=(.7, 1.1), folge=True, farbe=(255, 255, 255, 230)),
        schicht('Schein', 'punkt', jede=20, leben=40, ort=(0, .3, 0), gross=((1.4, 1.7), 1.6), farbe=(255, 150, 60, 60), ende=(255, 150, 60, 50), blende=(18, 18))],
    'zzz': [schicht('Seufzer', 'blase', jede=50, leben=80, ort=(.25, .95, 0), weg=(.003, .008, 0), gross=(.08, .34), farbe=(220, 240, 255, 220), art=MISCHEN, blende=(8, 4))],
    # Kräfte
    'funken': [
        schicht('Feuerstoss', 'flammen', jede=2, leben=(18, 30), ort=(r(.18), (-.05, .2), r(.18)), weg=(r(.012), (.004, .02), r(.012)), gross=((.5, .8), (.8, 1.2)), farbe=(255, 250, 240, 230), ende=(255, 90, 40, 0), dreh=r(35), folge=True),
        funkenflug(jede=1.0, ort=(r(.15), (-.1, .2), r(.15)), kraft=.055),
        schicht('Hitze', 'punkt', jede=6, leben=16, gross=(.7, 1.7), farbe=(255, 110, 30, 90)),
        schicht('Qualm', 'rauch', jede=8, leben=(34, 50), ort=(r(.2), .4, r(.2)), weg=(r(.008), .02, r(.008)), gross=(.4, 1.1), farbe=RUSS, art=MISCHEN, dreh=GRAD, folge=True)],
    'frost': [
        schicht('Kaltstrom', 'rauch', jede=2, leben=(22, 36), ort=(r(.15), r(.2), r(.15)), weg=(r(.022), r(-.008, .014), r(.022)), gross=(.35, (.9, 1.3)), farbe=(185, 235, 255, 120), dreh=GRAD, wirbel=r(3), folge=True),
        schicht('Flocken', 'flocke', jede=1.6, leben=(26, 48), ort=(r(.2), r(.25), r(.2)), weg=(r(.034), r(-.008, .03), r(.034)), zug=(0, -.0006, 0), gross=((.14, .34), .08), farbe=HELL, ende=(120, 210, 255, 0), dreh=GRAD, wirbel=r(5)),
        schicht('Splitter', 'splitter', jede=3, leben=(18, 30), ort=(r(.12), 0, r(.12)), weg=(r(.05), (.01, .06), r(.05)), zug=(0, -.003, 0), gross=((.12, .24), .04), farbe=HELL, art=MISCHEN, dreh=GRAD, wirbel=r(8)),
        schicht('Kaelte', 'punkt', jede=6, leben=16, gross=(.7, 1.7), farbe=(80, 190, 255, 80))],
    # Wechsel
    'dampf': [
        schicht('Schwaden', 'rauch', jede=1.4, leben=(48, 76), ort=(r(2.6), (-.1, .3), r(1.2)), weg=(r(.005), (.03, .055), r(.005)), gross=((.8, 1.2), (1.8, 2.6)), farbe=(225, 220, 245, 120), art=MISCHEN, dreh=GRAD, wirbel=r(.8), folge=True),
        schicht('Troepfchen', 'tropfen', jede=2.5, leben=(24, 40), ort=(r(2.6), .1, r(1.2)), weg=(r(.01), (.05, .1), r(.01)), zug=(0, -.0035, 0), gross=((.05, .12), .04), art=MISCHEN)],
    'schmelzen': [
        schicht('Kleckse', 'punkt', 26, .6, leben=(28, 46), ort=(r(.8), (.3, .9), r(.6)), weg=(r(.03), (.02, .07), r(.03)), zug=(0, -.0042, 0), gross=((.14, .34), .1), farbe=(255, 205, 70, 255), ende=(230, 150, 30, 200), art=MISCHEN),
        schicht('Blasen', 'blase', 16, 2, leben=(24, 44), ort=(r(1), .15, r(.7)), weg=(0, .004, 0), gross=(.08, (.2, .4)), farbe=(255, 225, 130, 255), art=MISCHEN, blende=(6, 3)),
        schicht('Duft', 'rauch', 8, 4, leben=(60, 80), ort=(r(.7), .7, r(.5)), weg=(r(.004), .018, 0), gross=(.5, 1.6), farbe=(255, 225, 170, 80), art=MISCHEN, dreh=GRAD, folge=True)],
    'gefrieren': [
        blitz(3.0, (150, 225, 255, 200), 12), welle(4.2, 34, (170, 235, 255, 210)), welle(3.0, 30, (235, 250, 255, 150), 6),
        schicht('Zapfen', 'splitter', 22, .4, leben=(26, 44), ort=(r(1.7), .1, r(1.4)), weg=(r(.015), (.05, .11), r(.015)), zug=(0, -.0045, 0), gross=((.25, .6), .1), form=(.7, 1.2), art=MISCHEN, dreh=r(40), wirbel=r(4)),
        schicht('Flocken', 'flocke', 34, .5, leben=(50, 100), ort=(r(2), (.1, .9), r(1.7)), weg=(r(.012), (.004, .026), r(.012)), zug=(0, -.0004, 0), gross=((.16, .42), .1), farbe=HELL, dreh=GRAD, wirbel=r(3), blende=(4, 24)),
        schicht('Reif', 'rauch', 12, 1, leben=(50, 76), ort=(r(1.7), .15, r(1.4)), weg=(r(.014), .004, r(.014)), gross=(.8, 2.2), farbe=(200, 240, 255, 110), art=MISCHEN, dreh=GRAD, folge=True)],
    'verpuffen': [
        schicht('Zischen', 'rauch', 26, .7, leben=(44, 76), ort=(r(1.7), .1, r(1.5)), weg=(r(.012), (.03, .07), r(.012)), zug=(0, -.0004, 0), gross=(.6, (1.8, 2.6)), farbe=DAMPF, art=MISCHEN, dreh=GRAD, wirbel=r(1), folge=True),
        schicht('Restglut', 'punkt', 24, .8, leben=(40, 70), ort=(r(1.8), .1, r(1.6)), weg=(r(.01), (.01, .04), r(.01)), gross=((.06, .14), .02), farbe=GLUT, ende=ROT), welle(3.4, 30, (225, 215, 250, 120))],
    'schneeplatz': [
        blitz(2.2, (190, 235, 255, 170), 9), welle(2.6, 26, (205, 240, 255, 200)),
        schicht('Brocken', 'punkt', 22, .1, leben=(26, 44), ort=(r(.4), .2, r(.4)), weg=(r(.07), (.05, .13), r(.07)), zug=(0, -.0058, 0), gross=((.14, .3), .08), farbe=(235, 246, 255, 255), ende=(200, 230, 255, 160), art=MISCHEN),
        schicht('Flocken', 'flocke', 14, .4, leben=(44, 80), ort=(r(.7), (.2, .8), r(.7)), weg=(r(.02), (.01, .04), r(.02)), zug=(0, -.0006, 0), gross=((.14, .32), .1), farbe=HELL, dreh=GRAD, wirbel=r(3), blende=(3, 20)),
        schicht('Pulver', 'rauch', 12, .3, leben=(32, 54), ort=(r(.5), .2, r(.5)), weg=(r(.05), (.006, .025), r(.05)), gross=(.5, (1.4, 2.2)), farbe=(215, 238, 255, 150), art=MISCHEN, dreh=GRAD, folge=True)],
    'entflammen': [
        schicht('Auflodern', 'flammen', 26, .6, leben=(26, 46), ort=(r(1.7), (.3, .5), r(1.6)), weg=(r(.004), (.008, .02), 0), gross=((.8, 1.5), (.7, 1.2)), farbe=(255, 250, 240, 230), ende=(255, 80, 30, 0), folge=True), funkenflug(26, .5, (r(1.6), .1, r(1.5)), .08), welle(3.6, 24, (255, 130, 40, 190))],
    # Einmalige Ereignisse
    'spritzer': [
        schicht('Krone', 'platsch', 2, 3, leben=(40, 48), ort=(0, .5, .1), gross=((1.5, 1.9), 2.0), farbe=(255, 255, 255, 235), ende=(255, 255, 255, 200), art=MISCHEN, folge=True, blende=(0, 6)), tropfen(16), welle(1.7, 34, (210, 240, 255, 190)), welle(1.1, 30, (210, 240, 255, 130), 9)],
    'staub': [
        schicht('Staub', 'rauch', 9, .2, leben=(24, 40), ort=(r(.2), .1, r(.2)), weg=(r(.035), (.002, .014), r(.035)), gross=(.25, (.6, .9)), farbe=(205, 185, 225, 120), art=MISCHEN, dreh=GRAD, folge=True)],
    'plopp': [
        blitz(4.5, (255, 235, 170, 230)), strahlen(6, (255, 220, 120, 190)), welle(4.0, 22, (255, 235, 190, 210)),
        schicht('Popcorn', 'popcorn', 26, .1, leben=(50, 90), ort=(r(.2), .4, r(.2)), weg=(r(.1), (.06, .19), r(.1)), zug=(0, -.0052, 0), gross=((.26, .5), .2), art=MISCHEN, dreh=GRAD, wirbel=r(9), blende=(0, 12)),
        schicht('Puff', 'rauch', 14, .3, leben=(36, 60), ort=(r(.3), .4, r(.3)), weg=(r(.04), (.01, .05), r(.04)), gross=(.7, 2.4), farbe=(255, 240, 215, 170), art=MISCHEN, dreh=GRAD, folge=True)],
    'glasbruch': [
        blitz(5, (190, 215, 255, 200)), welle(5, 26, (200, 225, 255, 170)),
        schicht('Scherben', 'splitter', 60, .08, leben=(40, 80), ort=(r(2.5), (.4, 2.6), r(.3)), weg=(r(.05), (.0, .1), r(.09)), zug=(0, -.0055, 0), gross=((.18, .6), .15), form=(.8, 1.1), farbe=(235, 240, 255, 235), art=MISCHEN, dreh=GRAD, wirbel=r(12)),
        schicht('Funkeln', 'stern', 36, .4, leben=(18, 46), ort=(r(2.6), (.2, 2.6), r(.5)), weg=(r(.02), (-.03, .02), r(.03)), gross=((.25, .6), .05), farbe=HELL, dreh=GRAD, wirbel=r(6))],
    'stern': [
        strahlen(2.6, (255, 215, 110, 230), 26), welle(1.6, 20, (255, 225, 140, 200)),
        schicht('Sternchen', 'stern', 18, .1, leben=(28, 48), ort=(0, .5, 0), weg=(r(.055), r(.055), r(.055)), zug=(0, -.0012, 0), gross=((.22, .5), .05), farbe=(255, 228, 140, 255), dreh=GRAD, wirbel=r(7)),
        schicht('Aufstieg', 'stern', 8, 3, leben=(34, 50), ort=(r(.25), .4, r(.25)), weg=(0, (.02, .045), 0), gross=((.16, .3), .03), farbe=HELL)],
    'rettung': [
        strahlen(3.4, (255, 170, 190, 170), 34), welle(2.2, 30, (255, 190, 205, 180)),
        schicht('Herzen', 'herz', 12, 3, leben=(50, 80), ort=(r(.5), (.3, .8), r(.4)), weg=(r(.008), (.016, .034), 0), gross=((.12, .2), (.26, .44)), farbe=(255, 120, 150, 255), art=MISCHEN, dreh=r(14), blende=(5, 18))],
    'herzen': [schicht('Herzen', 'herz', 7, 7, leben=(60, 90), ort=(r(.5), (.2, .5), 0), weg=(r(.006), (.014, .026), 0), gross=((.16, .24), (.34, .5)), farbe=(255, 120, 150, 255), art=MISCHEN, dreh=r(14), blende=(6, 20))],
    'noten': [schicht('Noten', 'note', 6, 9, leben=(60, 80), ort=(r(.5), .4, 0), weg=(r(.01), (.014, .024), 0), gross=(.2, .42), farbe=(255, 226, 150, 255), art=MISCHEN, dreh=r(18), wirbel=r(.6), blende=(6, 20))],
    'konfetti': [
        blitz(3, (255, 235, 190, 160)),
        *[schicht('Schnipsel', 'schnipsel', 16, .4, leben=(90, 150), ort=(r(.3), .3, r(.3)), weg=(r(.06), (.1, .2), r(.05)), zug=(0, -.0024, 0), gross=((.12, .26), .14), farbe=c, ende=(*c[:3], 180), art=MISCHEN, dreh=GRAD, wirbel=r(12), blende=(0, 24)) for c in ((255, 208, 90, 255), (201, 80, 107, 255), (143, 140, 235, 255), (245, 240, 230, 255), (120, 200, 130, 255))]],
    'toastschuss': [
        blitz(5, (255, 190, 90, 235)), strahlen(6, (255, 160, 60, 160), 20), funkenflug(46, .15, (r(.6), 0, r(1.6)), .13),
        schicht('Stichflamme', 'flammen', 12, .5, leben=(24, 36), ort=(r(.6), (.4, .8), r(1.4)), weg=(0, (.03, .06), 0), gross=((1.4, 2.2), 1.2), form=(.8, 1.3), farbe=(255, 245, 230, 240), ende=(255, 80, 30, 0), folge=True),
        schicht('Qualm', 'rauch', 14, 1, leben=(60, 90), ort=(r(.6), .5, r(1.6)), weg=(r(.01), (.03, .06), r(.01)), gross=(1, 3), farbe=(90, 70, 100, 150), art=MISCHEN, dreh=GRAD, folge=True)],
    'aufschlag': [
        welle(3.4, 24, (255, 220, 160, 210)),
        schicht('Kruemel', 'popcorn', 22, .1, leben=(30, 50), ort=(r(.7), .1, r(.7)), weg=(r(.07), (.04, .12), r(.07)), zug=(0, -.0055, 0), gross=((.08, .18), .06), farbe=(225, 165, 95, 255), ende=(200, 130, 70, 220), art=MISCHEN, dreh=GRAD, wirbel=r(10)),
        schicht('Staub', 'rauch', 14, .2, leben=(34, 54), ort=(r(.6), .1, r(.6)), weg=(r(.06), (.004, .02), r(.06)), gross=(.5, (1.3, 1.9)), farbe=(220, 190, 200, 130), art=MISCHEN, dreh=GRAD, folge=True)],
    'stichflamme': [
        schicht('Saeule', 'flammen', 40, 1.4, leben=(24, 34), ort=(r(.2), (.7, 1.0), r(.2)), weg=(0, (.02, .05), 0), gross=((1.5, 2.0), (1.1, 1.6)), form=(.8, 1.35), farbe=(255, 250, 240, 235), ende=(255, 90, 30, 0), folge=True), funkenflug(34, 1.6, (r(.3), .3, r(.3)), .1), welle(2.0, 20, (255, 140, 50, 220))],
    'feuerwand': [
        schicht('Hinten', 'flammen', jede=2.2, leben=(38, 60), ort=(r(7), (.8, 1.3), (.4, 1.4)), weg=(0, (.006, .016), 0), gross=((2.0, 3.2), (1.6, 2.6)), farbe=(255, 170, 120, 210), ende=(255, 50, 20, 0), folge=True),
        schicht('Vorn', 'flammen', jede=2.2, leben=(28, 46), ort=(r(7), (.45, .8), r(.3)), weg=(0, (.004, .012), 0), gross=((1.2, 2.1), (1.0, 1.6)), farbe=(255, 250, 235, 220), ende=(255, 90, 30, 0), folge=True),
        schicht('Funken', 'strich', jede=1.2, leben=(40, 80), ort=(r(7), (.3, 2), r(.6)), weg=(r(.02), (.03, .08), (-.05, .0)), zug=(0, -.0004, 0), gross=((.12, .3), .04), form=(.5, 1.3), farbe=WARM, ende=ROT, lage=FLUG),
        schicht('Qualm', 'rauch', jede=7, leben=(80, 110), ort=(r(7), 2.4, .8), weg=(r(.004), (.02, .035), 0), gross=(1.4, 3.6), farbe=(60, 35, 60, 120), art=MISCHEN, dreh=GRAD, folge=True)],
}

def bauen(name):
    dauer = 600 if any('<Infinite>True' in s for s in EFFEKTE[name]) else 180
    xml = '<?xml version="1.0" encoding="utf-8"?>\n<EffekseerProject><Root><Name>Root</Name><Children>' + '\n'.join(EFFEKTE[name])
    xml += f'</Children></Root><ToolVersion>1.53c</ToolVersion><Version>3</Version><StartFrame>0</StartFrame><EndFrame>{dauer}</EndFrame><IsLoop>True</IsLoop></EffekseerProject>'
    quelle, ziel = OUT / f'{name}.efkproj', OUT / f'{name}.efkefc'
    quelle.write_text(xml, encoding='utf8', newline='\n')
    vorher = ziel.stat().st_mtime_ns if ziel.exists() else 0
    lauf = subprocess.run([str(TOOL.resolve()), '-cui', '-in', str(quelle.resolve()), '-o', str(ziel.resolve())], capture_output=True, timeout=60)
    return name, ziel.exists() and ziel.stat().st_mtime_ns != vorher, lauf.returncode

def rezepte():
    zeilen = ['class_name EfxRecipes', 'extends RefCounted', '## Von tools_src/effekte.py geschrieben, nicht von Hand ändern. Zeiten in Bildern (60 je Sekunde), Wege in Metern je Bild.', '', 'const ALL := {']
    for name, schichten in EFFEKTE.items():
        zeilen.append(f'\t"{name}": [')
        zeilen += ['\t\t' + json.dumps(s.werte) + ',' for s in schichten]
        zeilen.append('\t],')
    REZEPTE.write_text('\n'.join(zeilen + ['}', '']), encoding='utf8', newline='\n')
    print(len(EFFEKTE), 'Effekte geschrieben')

if __name__ == '__main__':
    rezepte()
    if '--effekseer' in sys.argv:
        OUT.mkdir(parents=True, exist_ok=True)
        # Nacheinander: Alle Effekseer-Prozesse schreiben beim Beenden dieselbe config.option.xml.
        fertig = [bauen(name) for name in [a for a in sys.argv[1:] if a != '--effekseer'] or EFFEKTE]
        print(len(fertig), 'mit Effekseer,', 'nicht geschrieben:', [f for f in fertig if not f[1]])
