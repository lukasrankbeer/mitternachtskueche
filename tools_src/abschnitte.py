"""Schreibt alle elf Abschnitte als Godot-Szenen. Aufruf im Projektordner: python tools_src/abschnitte.py
Änderungen an Abschnitten hier machen, sonst überschreibt der nächste Lauf sie."""
import sys
from pathlib import Path
src=Path('game/scenes/test_room.tscn').read_text(encoding='utf-8')
FLOOR='0.44, 0.27, 0.21'; HOLZ,FLIESE,ZUCKER,KERAMIK,METALL,TOAST,STEIN,PAPIER,KOHLE,GLUT,REIF=range(11)
DEEP='0.20, 0.12, 0.11'; WALL='0.30, 0.12, 0.085'; SUGAR='0.85, 0.82, 0.74'
def n3(*v): return 'Vector3('+', '.join(str(round(x,3)) for x in v)+')'
class L:
    def __init__(s,name,title,song='nacht',width=14,wall=True,ambient='0.80, 0.55, 0.48',moon='0.72, 0.88, 1.0'):
        s.name=name;s.title=title;s.song=song;s.w=width;s.wall=wall;s.n=[];s.b=[];s.k=0;s.cps=[];s.goal=None;s.floors=[];s.ambient=ambient;s.moon=moon;s.ground=KOHLE;s.tone=FLOOR;s.stars=[];s.extras=[];s.xn=0;s.hold=0;s.hz=[];s.cold=False;s.wallc=WALL
    def node(s,name,typ,parent,uniq=False,inst=None,**p):
        t=f'[node name="{name}" '+(f'parent="{parent}" instance=ExtResource("{inst}")]' if inst else f'type="{typ}" parent="{parent}"]')+'\n'
        if uniq:t+='unique_name_in_owner = true\n'
        for k,v in p.items(): t+=f'{k} = {v}\n'
        s.n.append(t); return s
    def block(s,name,x,y,z,sx,sy,sz,color=FLOOR,pattern=0,invisible=False,parent='World/Blocks',script='block',uniq=False,**p):
        q=dict(position=n3(x,y,z),script=f'ExtResource("{script}")',size=n3(sx,sy,sz),color=f'Color({color}, 1)')
        if pattern:q['pattern']=pattern
        if invisible:q['invisible']='true'
        q.update(p); return s.node(name,'StaticBody3D',parent,uniq,**q)
    def fridge(s): s.cold=True; s.wallc='0.34, 0.55, 0.70'; return s
    def floor(s,a,b,y,deep=False,color=None):
        s.k+=1; top=y-.4 if deep else y; h=max(1,top+1)
        s.block(f'Boden{s.k}',0,top,(a+b)/2,s.w,h,a-b,color or (DEEP if deep else s.tone),ZUCKER if color==SUGAR else s.ground); s.floors.append((a,b,y))
        if s.wall: s.block(f'Wand{s.k}',-s.w/2-.5,y+2.5,(a+b)/2,1,y+4,a-b,s.wallc,REIF if s.cold else GLUT)
    def gapwall(s,a,b,y):
        s.k+=1
        if s.wall: s.block(f'Wand{s.k}',-s.w/2-.5,y+2.5,(a+b)/2,1,y+4,a-b,s.wallc,REIF if s.cold else GLUT)
        s.floors.append((a,b,y))
    def thing(s,name,kind,x,y,z,sx,sy,sz,parent='World',uniq=True,script='thing',**p):
        return s.node(name,'Node3D',parent,uniq,position=n3(x,y,z),script=f'ExtResource("{script}")',kind=kind,size=n3(sx,sy,sz),**p)
    def held(s): return dict(hold_time=float(s.hold)) if s.hold else {}
    def pool(s,name,a,b,y,parent='World',uniq=True): s.floor(a,b,y,True); return s.thing(name,0,0,y,(a+b)/2,s.w,.4,a-b,parent,uniq,**s.held())
    def hot(s,name,a,b,y,parent='World',uniq=True): s.floor(a,b,y,True); return s.thing(name,2,0,y,(a+b)/2,s.w,.4,a-b,parent,uniq,**s.held())
    def group(s,name): return s.node(name,'Node3D','World',True)
    def plate(s,name,x,y,z): return s.node(name,'', 'World',True,'plate',position=n3(x,y,z))
    def corn(s,name,x,y,z,parent='World/Corns',uniq=False): return s.node(name,'Node3D',parent,uniq,position=n3(x,y,z),script='ExtResource("corn")',kind=3,size=n3(.8,.8,.8))
    def step(s,name,x,z,h,sx,sz,parent='World/Steps',color=SUGAR): return s.block(name,x,-.1 if True else 0,z,sx,h,sz,color,parent=parent,pattern=TOAST if color!=SUGAR else ZUCKER,script='step',raised_height=float(h))
    def extra(s,what,x,z,sx,h,sz):
        """Klettersachen abseits des Wegs. Abstand zu Wänden, Becken und Lücken, sonst ließe sich ein Rätsel umgehen."""
        a,b,y=next(f for f in s.floors if f[0]>=z>=f[1]); s.xn+=1
        color,pattern=EXTRAS[what]; s.extras.append((what,x,z,h))
        assert abs(x)-sx/2>=3.3 and abs(x)+sx/2<=s.w/2,(s.name,what,x)
        up=[f for f in s.floors if f[0]<=b+.01 and f[1]<b]; ahead=max(up,key=lambda f:f[0]) if up else None
        if ahead and ahead[2]>y+1.2: assert z-sz/2-b>=5,(s.name,what,'zu nah an der Wand')
        return s.block(f'{what}{s.xn}',x,y+h,z,sx,h,sz,color,pattern)
    def star(s,x,z,up=0.0):  # Höhe über dem Boden an dieser Stelle
        a,b,y=next((f for f in s.floors if f[0]>=z>=f[1]),(0,0,0)); s.stars.append((x,y+up,z)); return s
    def hazard(s,script,x,z,every,shift=0.0,**p):
        y=next(f[2] for f in s.floors if f[0]>=z>=f[1]); s.hz.append((script,z)); return s.node(f'{script.capitalize()}{len(s.hz)}','Node3D','World',position=n3(x,y,z),script=f'ExtResource("{script}")',every=float(every),shift=float(shift),**p)
    def wind(s,name,z,length,every=3.2,shift=0.0,parent='World',width=None):
        y=next(f[2] for f in s.floors if f[0]>=z>=f[1]); assert length/5.0>every-1.7+.05,(s.name,name,'allein zu schaffen')
        return s.node(name,'Node3D',parent,position=n3(0,y,z),script='ExtResource("gust")',length=float(length),width=float(width or s.w-.4),every=float(every),shift=float(shift))
    def duck(s,x,z,turn):
        y=next(f[2] for f in s.floors if f[0]>=z>=f[1]); return s.node('Ente','Node3D','World',True,position=n3(x,y,z),rotation_degrees=n3(0,turn,0),script='ExtResource("duck")')
    def riddle(s,script,name,z,length,**p):  # Rätselraum: Tür bei z, der Raum liegt davor
        y=next(f[2] for f in s.floors if f[0]>=z>f[1]); return s.node(name,'Node3D','World',True,position=n3(0,y,z),script=f'ExtResource("{script}")',length=float(length),**p)
    def cp(s,y,z): s.cps.append((y,z))
    def write(s):
        end=min(b for a,b,y in s.floors); L=2-end; mid=(2+end)/2; h=s.w/2
        s.block('GrenzeLinks',-h-.5,30,mid,1,40,L+4,invisible=True).block('GrenzeRechts',h+.5,30,mid,1,40,L+4,invisible=True)
        s.block('GrenzeVorn',0,30,2.5,s.w+2,40,1,invisible=True).block('GrenzeHinten',0,30,end-.5,s.w+2,40,1,invisible=True)
        lasty=[y for a,b,y in s.floors if b==end][0]
        if s.wall: s.block('WandEnde',0,lasty+2.5,end-.5,s.w+2,lasty+4,1,s.wallc,REIF if s.cold else GLUT)
        s.node('Stars','Node3D','World',True)
        for i,p in enumerate(s.stars): s.node(f'Stern{i+1}','Node3D','World/Stars',position=n3(*p),script='ExtResource("star")')
        assert len(s.stars)==10,(s.name,len(s.stars))
        ext=src[:src.index('[sub_resource')]
        ext=ext.replace('res://scripts/world/test_room.gd',f'res://scripts/levels/{getattr(s,"script",s.name)}.gd')
        extra=[('corn','things/corn'),('heavy','world/heavy'),('handle','world/handle'),('front','levels/heat_front'),('toaster','levels/toaster'),('slot','levels/toast_slot'),('prop','look/prop'),('star','things/star'),('drip','hazards/drip'),('roller','hazards/roller'),('jet','hazards/gas_jet'),('duck','fun/duck'),('window','riddles/frost_window'),('song','riddles/glass_song'),('sponges','riddles/sponge_scale'),('kettle','riddles/kettle'),('dials','riddles/twin_dials'),('watch','riddles/cat_watch'),('lids','riddles/lid_memory'),('change','riddles/spot_change'),('pantry','riddles/pantry'),('gust','hazards/gust'),('lights','riddles/light_lids'),('slide','riddles/ice_slide'),('path','riddles/step_path'),('floe','things/floe'),('frostbart','levels/frostbart'),('heart','levels/heart_dials')]
        ext=ext.rstrip()+'\n'+''.join(f'[ext_resource type="Script" path="res://scripts/{p}.gd" id="{i}"]\n' for i,p in extra if Path(f'game/scripts/{p}.gd').exists())+'\n'
        subs=src[src.index('[sub_resource'):src.index('[node name="TestRoom"')].replace('Color(0.554, 0.714, 0.806, 1)',f'Color({s.ambient}, 1)').replace('size = Vector3(13.6, 0.04, 3)',f'size = Vector3({s.w-.4}, 0.04, 3)')
        head=f'[node name="Level" type="Node3D"]\nprocess_mode = 3\nscript = ExtResource("room")\ntitle = "{s.title}"\nsong = "{s.song}"\n{"cold = true"+chr(10) if s.cold else ""}\n[node name="World" type="Node3D" parent="."]\nprocess_mode = 1\n\n[node name="Blocks" type="Node3D" parent="World"]\n\n'
        cps='[node name="Checkpoints" type="Node3D" parent="World"]\nunique_name_in_owner = true\n\n'+''.join(f'[node name="Punkt{i+1}" type="Marker3D" parent="World/Checkpoints"]\nposition = {n3(0,y,z)}\n\n' for i,(y,z) in enumerate(s.cps))
        goal=f'[node name="Goal" type="Node3D" parent="World"]\nunique_name_in_owner = true\nposition = {n3(0,*s.goal)}\n\n'
        tail=src[src.index('[node name="Funke"'):].replace('Color(0.831, 0.906, 0.949, 1)',f'Color({s.moon}, 1)')
        if hasattr(s,'cam'): tail=tail.replace('script = ExtResource("cam")\n',f'script = ExtResource("cam")\nextra_distance = {s.cam}.0\n')
        Path(f'game/scenes/levels/{s.name}.tscn').write_text(ext+subs+head+'\n'.join(s.n)+'\n'+cps+goal+tail,encoding='utf-8',newline='\n')

EXTRAS={'Zuckerwuerfel':(SUGAR,ZUCKER),'Buch':('0.52, 0.13, 0.08',PAPIER),'Schachtel':('0.62, 0.36, 0.24',PAPIER),
    'Brett':('0.56, 0.38, 0.27',HOLZ),'Dose':('0.36, 0.5, 0.62',METALL),'Untersetzer':('0.42, 0.642, 0.78',KERAMIK),'Knaecke':('0.78, 0.52, 0.28',TOAST)}
def deco(l,name,shape,x,y,z,scale=1.0,turn=0.0,color=None):
    p=dict(position=n3(x,y,z),rotation_degrees=n3(0,turn,0),script='ExtResource("prop")',shape=shape,size=scale)
    if color:p['color']=f'Color({color}, 1)'
    l.node(name,'Node3D','World',**p)
CUP,BOWL,GLASS,WINDOW,SPOON,JAR,PAN,PLUG,SHELF,CUBES,MILK,BOTTLE,EGGS,CARROT,RACK=range(15)
DECO=Path('game/scripts/look/prop.gd').exists()

def zuckerdose():
    l=L('zuckerdose','1  Zuckerdose'); l.hold=12
    l.ground=KOHLE; l.tone='0.494, 0.289, 0.233'
    l.floor(2,-8,0); l.floor(-8,-10,1,color=SUGAR); l.floor(-10,-14,2)
    l.pool('Puddle',-14,-23,2); l.floor(-23,-47,2); l.riddle('window','Fensterbotschaft',-35,11); l.floor(-47,-58,5.2)
    l.block('Tin',0,3.6,-41,2,1.6,2,'0.435, 0.653, 0.788',KERAMIK,parent='World',script='heavy',uniq=True,travel=n3(0,0,-5))
    l.cp(0,0); l.cp(2,-12); l.cp(2,-37); l.goal=(5.2,-55)
    if DECO:
        deco(l,'Fenster',WINDOW,-12,8,-14,3.2,90); deco(l,'Zuckerdose',BOWL,-11.2,0,-36,2.6); deco(l,'Tasse',CUP,-11,0,-2,2.4); deco(l,'Wuerfel',CUBES,5.4,5.2,-50,1); deco(l,'Loeffel',SPOON,9.5,-1,-28,2.4,10); deco(l,'Regal',SHELF,-13,10,-48,3,90)
    l.extra('Zuckerwuerfel',5.6,-3,1.4,1,1.4); l.extra('Zuckerwuerfel',5.6,-4.4,1.4,2,1.4); l.extra('Buch',-5,-2.5,3,.6,2.2); l.extra('Untersetzer',5,-37.6,2.6,.5,2.6); l.extra('Dose',-5.6,-38,1.6,1,1.6)
    l.star(5.6,-4.4,2).star(-5,-2.5,.6).star(-6,-12).star(6,-12.6).star(5.4,-18.5).star(-6,-24.6).star(5.8,-26).star(5,-37.6,.5).star(-5.6,-38,1).star(6,-55)
    l.duck(-6.2,1.3,30)
    l.write()
def glas():
    l=L('glas','2  Übergelaufenes Glas',ambient='0.50, 0.68, 0.86'); l.hold=10
    l.ground=STEIN; l.tone='0.336, 0.514, 0.624'
    l.floor(2,-20,0); l.riddle('song','Melodie',-15,13); l.floor(-20,-23,0,True); l.floors.pop()
    l.block('StufenGrund',2,0,-21.5,2,2.2,3); l.thing('SteamPool',0,-3,0,-21.5,8,.4,3); l.block('Vorsprung',5,3,-21.5,4,4,3,l.tone,l.ground)
    l.group('Steps'); l.step('Stufe1',2,-20.63,1,1.96,1.24); l.step('Stufe2',2,-22.13,2,1.96,1.74)
    l.floor(-23,-51,3); l.plate('StepPlate',0,3,-25); l.riddle('dials','Doppelregler',-43,9); l.plate('NearPlate',0,3,-47.6)
    l.block('Gate',0,6,-50.5,14,3,.5,'0.494, 0.282, 0.224',parent='World',script='door',uniq=True)
    l.pool('LastPool',-51,-60,3); l.floor(-60,-99,3); l.riddle('lids','Memory',-93,10.5); l.plate('FarPlate',0,3,-60.9)
    for row,z in enumerate((-66.5,-70.5,-74.5)):  # Der Wasserhahn tropft
        for i,x in enumerate((-4.8,-2.4,0,2.4,4.8)): l.hazard('drip',x,z,2.8,((i+row)%2)*1.4+row*.35)
    l.cp(0,0); l.cp(0,-17); l.cp(3,-30); l.cp(3,-63); l.cp(3,-80); l.goal=(3,-96)
    if DECO:
        deco(l,'Glas',GLASS,-11,0,-10,3); deco(l,'Fenster',WINDOW,-12,10,-34,3.4,90); deco(l,'Tasse',CUP,-11,0,-50,3,40); deco(l,'Krug',JAR,-11.5,0,-24,2.8)
    l.extra('Untersetzer',-5,-2,2.8,.5,2.8); l.extra('Brett',5.2,-1.6,3,.5,2); l.extra('Schachtel',5.4,-28,2.2,1,1.6); l.extra('Schachtel',5.4,-29.6,2.2,2,1.6); l.extra('Dose',-5.6,-31,1.5,1,1.5); l.extra('Zuckerwuerfel',-5.5,-64.5,1.4,1,1.4)
    l.star(-5,-2,.5).star(5.2,-1.6,.5).star(-6,-7).star(-5.8,-17).star(5,-21.5,3).star(5.4,-29.6,2).star(-5.6,-31,1).star(5.6,-38.5).star(5.5,-72.5).star(-5.5,-64.5,1)
    l.duck(-6.2,-81.2,40)
    l.write()
def butterdose():
    l=L('butterdose','3  Butterdose',ambient='0.86, 0.60, 0.50')
    l.ground=KOHLE; l.tone='0.50, 0.31, 0.24'
    l.floor(2,-7,0); l.thing('Butter',1,0,0,-6,2,.9,1.5,flow_offset=n3(0,0,-4.25),flow_size=n3(6,.5,6.5)); l.gapwall(-7,-13.5,0)
    l.floor(-13.5,-27,0); l.thing('Cheese',1,-1.8,0,-23.4,2,3,2,cheese='true',flow_offset=n3(3,1.6,-2.4),flow_size=n3(3.4,1.6,2.4))
    l.floor(-27,-50,3.4); l.riddle('kettle','Schokolade',-44,11); l.thing('Soft2',1,0,3.4,-49,2,.9,1.5,flow_offset=n3(0,0,-6),flow_size=n3(6,.5,10),remelt_time=4.0); l.gapwall(-50,-60,3.4)
    l.floor(-60,-102,3.4); l.riddle('change','WasIstAnders',-96,10.5)
    l.hazard('roller',0,-69,7.4,0,nut='true'); l.hazard('roller',0,-73.5,6.4,1.5,nut='true'); l.hazard('roller',0,-78,5.6,3,nut='true')
    l.cp(0,0); l.cp(0,-16); l.cp(3.4,-30); l.cp(3.4,-46.5); l.cp(3.4,-62.5); l.cp(3.4,-83.5); l.goal=(3.4,-99)
    if DECO:
        deco(l,'Butterdose',BOWL,-11.4,0,-8,2.8,0,'1.0, 0.81, 0.27'); deco(l,'Fenster',WINDOW,-12,9,-30,3.2,90); deco(l,'Messer',SPOON,9.6,-1,-20,2.6,0); deco(l,'Glas',GLASS,-11.2,0,-52,3)
    l.extra('Brett',5.2,-2.4,2.8,.6,3); l.extra('Knaecke',-5.4,-1.6,2.2,.4,2.2); l.extra('Schachtel',5.4,-16.4,2,1,1.6); l.extra('Dose',5.4,-18.2,1.6,2,1.6); l.extra('Buch',-5.2,-17,3,.6,2.2); l.extra('Untersetzer',5,-29.4,2.6,.5,2.6); l.extra('Zuckerwuerfel',-5.6,-64,1.4,1,1.4); l.extra('Zuckerwuerfel',-5.6,-65.4,1.4,2,1.4)
    l.star(5.2,-2.4,.6).star(-5.4,-1.6,.4).star(6,-15).star(5.4,-18.2,2).star(-5.2,-17,.6).star(-6,-25).star(5,-29.4,.5).star(-5.6,-32).star(-5.4,-75.8).star(-5.6,-65.4,2)
    l.duck(6.2,-26.3,-60)
    l.node('Tor','Marker3D','World',True,position=n3(-5,0,-21.6))
    l.write()
def popcorn():
    l=L('popcorn','4  Popcornschüssel',ambient='0.86, 0.50, 0.42'); l.hold=7.5
    l.ground=KOHLE; l.tone='0.5, 0.293, 0.236'
    l.floor(2,-12,0); l.floor(-12,-32,3.2); l.riddle('sponges','Schwammwaage',-27,11)
    l.floor(-32,-38,6.4); l.pool('Spill',-38,-47,6.4); l.floor(-47,-52,6.4); l.gapwall(-52,-57,6.4); l.floor(-57,-99,8.2); l.riddle('watch','Katzenwache',-82,10)
    l.hazard('roller',0,-90,5.2); l.hazard('roller',0,-94,4.8,1.2)
    l.group('Corns'); l.corn('Mais1',-1.5,0,-3); l.corn('Mais2',-1.5,3.2,-15); l.corn('Mais3',-1.5,6.4,-35.5)
    l.cp(0,0); l.cp(3.2,-14.5); l.cp(6.4,-34.5); l.cp(8.2,-63); l.goal=(8.2,-96.5)
    if DECO:
        deco(l,'Schuessel',BOWL,-12,0,-6,3.4,0,'0.78, 0.2, 0.12'); deco(l,'Fenster',WINDOW,-12,12,-26,3.4,90); deco(l,'Topf',PAN,-12.5,2,-46,3); deco(l,'Krug',JAR,-11.4,4,-60,2.6)
    l.extra('Dose',5.6,-1,1.5,1,1.5); l.extra('Dose',5.6,-2.5,1.5,2,1.5); l.extra('Brett',-5.4,-4.6,2.4,.5,3); l.extra('Untersetzer',5.2,-34,2.6,.5,2.6); l.extra('Knaecke',-5.4,-34,2.2,.4,2.2); l.extra('Schachtel',5.4,-60,2.2,1,1.6)
    l.star(5.6,-2.5,2).star(-5.4,-4.6,.5).star(6,-9).star(-6,-14).star(5.6,-16).star(-6,-24.8).star(5.2,-34,.5).star(5.5,-42.5).star(5.6,-65.5).star(5.4,-60,1)
    l.duck(6.2,-31.3,-50)
    l.write()
def vorratsschrank():
    l=L('vorratsschrank','5  Der Vorratsschrank',ambient='0.74, 0.56, 0.54')
    l.ground=KOHLE; l.tone='0.532, 0.313, 0.25'
    l.floor(2,-50,0); l.riddle('pantry','Schrank',-36,14)
    l.cp(0,0); l.cp(0,-18); l.goal=(0,-47)
    if DECO:
        deco(l,'Fenster',WINDOW,-12,8,-8,3.2,90); deco(l,'Regal',SHELF,-13,9,-28,3,90); deco(l,'Krug',JAR,-11.4,0,-16,2.8); deco(l,'Tasse',CUP,-11,0,-44,2.6); deco(l,'Wuerfel',CUBES,5.6,0,-49,1)
    l.extra('Buch',5,-3,3,.6,2.2); l.extra('Schachtel',5.4,-8.4,2,1,1.6); l.extra('Schachtel',5.4,-10,2,2,1.6); l.extra('Dose',-5.6,-10,1.5,1,1.5); l.extra('Zuckerwuerfel',5.6,-41,1.4,1,1.4); l.extra('Knaecke',-5.4,-41,2.2,.4,2.2)
    l.star(5,-3,.6).star(-5.8,-4).star(5.4,-10,2).star(-5.6,-10,1).star(6,-14.5).star(-6.2,-23.6).star(6.2,-23.6).star(5.6,-41,1).star(-5.4,-41,.4).star(5,-46)
    l.duck(-6.1,-46,40)
    l.write()
def herdkante():
    l=L('herdkante','6  Herdkante',song='flucht',ambient='0.92, 0.44, 0.33',moon='0.95, 0.72, 0.75'); l.hold=7
    l.ground=METALL; l.tone='0.46, 0.25, 0.19'
    l.group('Pools'); l.group('Burners'); l.group('Glasses')
    l.floor(2,-10,0); l.pool('Pfuetze1',-10,-19,0,'World/Pools',False); l.floor(-19,-57,0); l.riddle('dials','Doppelregler1',-32,9,hurry='true'); l.riddle('kettle','Teekessel',-53,9,boiling='true',hurry='true',steps='Array[int]([60])')
    l.thing('Glas1',4,0,0,-37,14,3,.6,'World/Glasses',False)
    l.pool('Pfuetze2',-57,-66,0,'World/Pools',False); l.floor(-66,-70,0); l.floor(-70,-90,1)
    for i,x in enumerate((-5,-2.5,0,2.5,5)): l.hazard('jet',x,-81,3.0,(i%2)*1.5)
    l.pool('Pfuetze3',-90,-99,1,'World/Pools',False); l.hot('Platte3',-99,-108,1,'World/Burners',False); l.floor(-108,-129,1); l.riddle('dials','Doppelregler2',-117,9,hurry='true')
    l.thing('Glas2',4,0,1,-76,14,3,.6,'World/Glasses',False)
    l.node('Front','Node3D','World',True,script='ExtResource("front")',position=n3(0,0,11))
    l.cp(0,0); l.cp(0,-40); l.cp(1,-87); l.goal=(1,-126)
    if DECO:
        deco(l,'Pfanne',PAN,-12.5,0,-20,3.4); deco(l,'Topf',PAN,-12.5,0,-46,3,0,'0.78, 0.2, 0.12'); deco(l,'Fenster',WINDOW,-12,9,-66,3.2,90); deco(l,'Tasse',CUP,-11,0,-80,2.6)
    l.extra('Untersetzer',5,-1,2.6,.5,2.6); l.extra('Dose',-5.4,-20.8,1.6,1,1.6); l.extra('Schachtel',5.4,-20.8,2,.8,1.6); l.extra('Dose',5.4,-41,1.6,1,1.6); l.extra('Knaecke',-5.4,-40,2.2,.4,2.2); l.extra('Buch',5,-121,3,.6,2.2)
    l.star(5,-1,.5).star(-5.6,-6).star(4.6,-14.5).star(-5.4,-20.8,1).star(5.4,-20.8,.8).star(4.6,-27.5).star(5.4,-41,1).star(-5.4,-40,.4).star(-5,-103.5).star(5,-121,.6)
    l.duck(6.2,-56.3,-70)
    l.write()
def toaster():
    l=L('toaster','Der Toaster',song='boss',width=12,wall=False,ambient='0.90, 0.42, 0.32')
    l.ground=STEIN; l.tone='0.526, 0.309, 0.247'
    l.script='toasterkampf'
    l.floor(2,-13.8,0)
    l.n[-1]=l.n[-1].replace('Vector3(12, 1,','Vector3(12, 6,')
    l.block('Ablage',-12.7,-2.4,-32,12.5,1,70,DEEP)
    l.group('Slots'); l.group('Steps'); l.group('Gates')
    for i,(z,h) in enumerate(((-6.8,1.5),(-9.6,3.0),(-12.4,4.5))):
        l.step(f'Toaststufe{i+1}',2.6,z,h,2.6,2.78,color='0.69, 0.42, 0.2')
        l.thing(f'Butterfleck{i+1}',1,2.6,0,z,2.4,.3,2.4,'World/Slots',False,'slot',flow_offset=n3(0,.3,0),flow_size=n3(2.4,.3,2.4),step_path=f'NodePath("../../Steps/Toaststufe{i+1}")')
    l.floor(-13.8,-18.3,6)
    l.node('Lever','Node3D','World',True,position=n3(-2.6,6,-15.6),script='ExtResource("handle")')
    l.block('Tor1',0,9,-17.9,12,3,.4,'0.494, 0.282, 0.224',parent='World/Gates',script='door')
    l.floor(-18.3,-21,0); l.floor(-21,-35,0,True)
    l.group('Tiles')
    for r in range(5):
        for c in range(3): l.thing(f'Feld{r+1}{"abc"[c]}',2,(c-1)*4,0,-22.4-2.8*r,4-.06,.4,2.74,'World/Tiles',False)
    l.floor(-35,-41,0); l.thing('Dome',4,0,0,-38,1.8,2.4,1.8)
    l.block('Tor2',0,3,-40.6,12,3,.4,'0.494, 0.282, 0.224',parent='World/Gates',script='door')
    l.floor(-41,-45,0); l.corn('Mais',-2,0,-43.4,'World',True); l.pool('Spill',-45,-54,0); l.floor(-54,-59.5,0); l.floor(-59.5,-67,3.4)
    l.node('Plug','Node3D','World',True,position=n3(0,3.4,-63.5),script='ExtResource("handle")',plug='true')
    l.node('Toaster','Node3D','World',True,position=n3(-8.9,0,-8),script='ExtResource("toaster")',base_y=-2.4)
    l.cam=5
    l.cp(0,0); l.cp(0,-19.8); l.cp(0,-42.6); l.goal=(3.4,-90)
    if DECO: deco(l,'Fenster',WINDOW,-20,7,-26,4,90); deco(l,'Tasse',CUP,-17.5,-2.4,-40,2.6); deco(l,'Regal',SHELF,-19,10,-56,3,90)
    l.star(-4.8,-1).star(4.8,-1).star(-4.6,-11).star(4.6,-16).star(-4.8,-19.6).star(4,-28).star(-4,-33.6).star(4.6,-37).star(4.4,-49.5).star(-4.6,-57)
    l.duck(5.3,-58.8,-40)
    l.write()
COLD=dict(song='kalt',ambient='0.50, 0.76, 0.96',moon='0.86, 0.94, 1.0')
def tuerfach():
    l=L('tuerfach','8  Das Türfach',**COLD).fridge(); l.hold=10
    l.ground=KERAMIK; l.tone='0.2, 0.323, 0.4'
    l.floor(2,-24,0); l.wind('Wind1',-10,12); l.pool('Milch',-24,-33,0); l.n[-1]+='tint = Color(0.93, 0.95, 1, 1)\n'; l.wind('Wind2',-28.5,9)
    l.floor(-33,-66,0); l.riddle('lights','Leuchtdeckel',-50,11)
    l.hazard('roller',0,-54.5,6.2,0); l.hazard('roller',0,-58,5.6,1.5)
    l.cp(0,0); l.cp(0,-19.5); l.cp(0,-35.5); l.cp(0,-52); l.goal=(0,-63)
    deco(l,'Milch1',MILK,-11.5,0,-4,2.6,20); deco(l,'Flasche1',BOTTLE,-11.2,0,-15,2.6,0,'0.37, 0.68, 0.43'); deco(l,'Eier',EGGS,-12,2,-29,1.6,90); deco(l,'Milch2',MILK,-11.5,0,-44,2.8,-15); deco(l,'Flasche2',BOTTLE,-11.2,0,-58,2.8,0,'0.79, 0.5, 0.23'); deco(l,'Gitter',RACK,-13,9,-36,2.4,90)
    l.extra('Untersetzer',5,-1,2.6,.5,2.6); l.extra('Dose',-5.6,-1.4,1.5,1,1.5); l.extra('Schachtel',5.4,-19.4,2,1,1.6); l.extra('Schachtel',5.4,-21,2,2,1.6); l.extra('Knaecke',-5.4,-36.4,2.2,.4,2.2); l.extra('Dose',5.6,-36.4,1.5,1,1.5)
    l.star(5,-1,.5).star(-5.6,-1.4,1).star(-5.6,-8).star(5.6,-13).star(5.4,-21,2).star(-5.4,-28.5).star(-5.4,-36.4,.4).star(5.6,-36.4,1).star(-5.8,-56.2).star(5.8,-60)
    l.duck(-6.2,-21,40)
    l.write()
def gemuesefach():
    l=L('gemuesefach','9  Das Gemüsefach',**COLD).fridge()
    l.ground=FLIESE; l.tone='0.19, 0.31, 0.34'
    l.floor(2,-20,0); l.corn('Mais',-1.5,0,-3,'World',True)
    for row,z in enumerate((-7.5,-11.5)):
        for i,x in enumerate((-4.8,-2.4,0,2.4,4.8)): l.hazard('drip',x,z,2.8,((i+row)%2)*1.4+row*.35)
    l.floor(-20,-47,3.2); l.riddle('slide','Gleitblock',-40,11); l.thing('Butterrest',1,0,3.2,-46,2,.9,1.5,flow_offset=n3(0,0,-6),flow_size=n3(6,.5,10),remelt_time=4.0); l.gapwall(-47,-57,3.2)
    l.floor(-57,-82,3.2)
    for i,(z,every) in enumerate(((-63,6.4),(-67,5.6),(-71,5.0))): l.hazard('roller',0,z,every,i*1.4,tomato='true')
    l.cp(0,0); l.cp(3.2,-23); l.cp(3.2,-42.4); l.cp(3.2,-59.3); l.goal=(3.2,-79)
    deco(l,'Moehre1',CARROT,-10.5,0,-6,2.6,20); deco(l,'Moehre2',CARROT,-11,0,-14,3,-25); deco(l,'Flasche',BOTTLE,-11.2,2,-30,2.6,0,'0.459, 0.676, 0.801'); deco(l,'Moehre3',CARROT,9.8,-1,-34,3,10); deco(l,'Milch1',MILK,-11.5,1,-52,2.8,15); deco(l,'Gitter',RACK,-13,11,-44,2.4,90); deco(l,'Eier',EGGS,-12,3.2,-70,1.7,90)
    l.extra('Dose',5.6,-1,1.5,1,1.5); l.extra('Dose',5.6,-2.5,1.5,2,1.5); l.extra('Untersetzer',-5,-1,2.6,.5,2.6); l.extra('Schachtel',5.4,-24.4,2.2,1,1.6); l.extra('Knaecke',-5.4,-24,2.2,.4,2.2); l.extra('Zuckerwuerfel',-5.6,-60,1.4,1,1.4)
    l.star(5.6,-2.5,2).star(-5,-1,.5).star(6,-9.5).star(-6,-16).star(5.4,-24.4,1).star(-5.4,-24,.4).star(5.8,-27.6).star(-6,-43.5).star(-5.6,-60,1).star(5.6,-69)
    l.duck(6.2,-45.2,-50)
    l.write()
def eisschale():
    l=L('eisschale','10  Die Eiswürfelschale',**COLD).fridge(); l.hold=8
    l.ground=METALL; l.tone='0.21, 0.339, 0.42'
    l.floor(2,-30,0); l.riddle('path','Gleichschritt',-20,12.5)
    l.pool('Tauwasser',-30,-39,0); l.hot('Abtauplatte',-39,-48,0)
    l.floor(-48,-88,0); l.wind('Wind',-59,14); l.riddle('slide','Gleitblock',-79,11,least=5)
    l.cp(0,0); l.cp(0,-23); l.cp(0,-50); l.cp(0,-67.2); l.goal=(0,-85)
    deco(l,'Milch1',MILK,-11.5,0,-6,2.8,10); deco(l,'Flasche1',BOTTLE,-11.2,0,-22,2.8,0,'0.79, 0.5, 0.23'); deco(l,'Wuerfel',CUBES,9.6,-1,-34,2.4); deco(l,'Eier',EGGS,-12,2,-44,1.7,90); deco(l,'Milch2',MILK,-11.5,0,-62,2.8,-20); deco(l,'Gitter',RACK,-13,9,-54,2.4,90); deco(l,'Flasche2',BOTTLE,-11.2,0,-78,2.6,0,'0.37, 0.68, 0.43')
    l.extra('Schachtel',5.4,-1,2,1,1.6); l.extra('Schachtel',5.4,-2.6,2,2,1.6); l.extra('Untersetzer',-5,-2,2.6,.5,2.6); l.extra('Dose',5.6,-24,1.5,1,1.5); l.extra('Knaecke',-5.4,-24,2.2,.4,2.2)
    l.star(5.4,-2.6,2).star(-5,-2,.5).star(6,-6.2).star(5.6,-24,1).star(-5.4,-24,.4).star(4.6,-34.5).star(-5,-43.5).star(-5.6,-56).star(5.6,-62).star(-5.8,-83)
    l.duck(6.2,-27.4,-40)
    l.write()
def eisfach():
    l=L('eisfach','Der Frostbart',width=12,wall=False,**dict(COLD,song='boss')); l.cold=True
    l.ground=METALL; l.tone='0.22, 0.349, 0.43'; l.script='frostbartkampf'
    l.group('Winds'); l.group('Gates'); l.group('Floes')
    l.floor(2,-31,0); l.wind('Wind1',-7.5,9,3.2,0,'World/Winds'); l.thing('Eiswand',4,0,0,-14.2,12,3,.6); l.wind('Wind2',-19.6,8.6,3.2,1.2,'World/Winds')
    l.block('Schiene',-13,-2.4,-34,13,1,78,DEEP)
    l.node('Lever','Node3D','World',True,position=n3(0,0,-25.6),script='ExtResource("handle")')
    l.block('Tor1',0,3,-27.4,12,3,.4,'0.42, 0.56, 0.8',parent='World/Gates',script='door')
    l.floor(-31,-45,0,True)
    for r in range(5):
        for c in range(3): l.thing(f'Scholle{r+1}{"abc"[c]}',0,(c-1)*4,0,-32.4-2.8*r,3.94,.4,2.74,'World/Floes',False,'floe',hold_time=11.0)
    l.floor(-45,-68,0); l.thing('Dome',4,0,0,-48,1.8,2.4,1.8)
    l.block('Tor2',0,3,-50.6,12,3,.4,'0.42, 0.56, 0.8',parent='World/Gates',script='door')
    l.node('Regler','Node3D','World',True,position=n3(0,0,-61.5),script='ExtResource("heart")')
    l.node('Frostbart','Node3D','World',True,position=n3(-9.8,-2.4,-8),rotation_degrees=n3(0,54,0),script='ExtResource("frostbart")')
    l.cam=5
    l.cp(0,0); l.cp(0,-29.2); l.cp(0,-53); l.goal=(0,-90)
    deco(l,'Milch',MILK,-18,-2.4,-22,3.2,20); deco(l,'Flasche',BOTTLE,-18.5,-2.4,-44,3.2,0,'0.37, 0.68, 0.43'); deco(l,'Gitter',RACK,-20,9,-34,3,90); deco(l,'Eier',EGGS,-18,-2.4,-62,2.4,80)
    l.star(-4.8,-1).star(4.8,-1).star(4.6,-8).star(-4.6,-19).star(4.8,-24.6).star(-4.8,-29).star(4,-35.2).star(-4,-40.8).star(4.6,-47.4).star(-4.8,-55)
    l.duck(5.2,-66.6,-40)
    l.write()
def klangwiese():
    """Spielwiese der Klangwerkstatt. Kein Abschnitt des Spiels, deshalb nicht in der Liste von Game."""
    l=L('klangwiese','Klangwiese',ambient='0.80, 0.55, 0.48'); l.hold=4
    l.ground=HOLZ; l.tone='0.56, 0.36, 0.26'
    l.floor(2,-2.8,0); l.floor(-2.8,-7.2,0,True); l.floor(-7.2,-12,0); l.floor(-12,-15,0,True); l.floor(-15,-62,0)
    # Becken nur an den Seiten, in der Mitte bleibt ein fester Weg
    l.block('Steg',0,0,-5,2.8,1,4.4,l.tone,l.ground); l.block('Ufer',3,0,-13.5,8,1,3,l.tone,l.ground)
    l.gapwall(-62,-65,0); l.floor(-65,-74,0)
    l.thing('Wasser',0,-4.2,0,-5,5.6,.4,4.4,hold_time=5.0); l.thing('Platte',2,4.2,0,-5,5.6,.4,4.4,hold_time=5.0)
    l.thing('Butter',1,-4,0,-11,2,.9,1.5,flow_offset=n3(0,0,-2.5),flow_size=n3(6,.4,3)); l.corn('Mais',3.4,0,-12,'World',True)
    l.thing('Glas',4,-4,0,-20,4,2.4,.6)
    l.block('Dose',2.6,1.6,-19,2,1.6,2,'0.435, 0.653, 0.788',KERAMIK,parent='World',script='heavy',uniq=True,travel=n3(0,0,-3))
    l.node('Hebel','Node3D','World',True,position=n3(5.4,0,-19),script='ExtResource("handle")')
    l.node('Tor','Marker3D','World',True,position=n3(-3.5,0,-30))
    for i,x in enumerate((-4.8,-2.4,0)): l.hazard('drip',x,-37,2.8,i*.9)
    for i,x in enumerate((2.6,5)): l.hazard('jet',x,-37,3.0,i*1.5)
    l.hazard('roller',0,-43,5.2,nut='true')
    l.wind('Wind',-53,10)
    l.cp(0,0); l.cp(0,-26); l.cp(0,-48); l.goal=(0,-71)
    l.extra('Brett',5,-1.4,2.6,.5,2); l.extra('Buch',5.2,-29,3,.6,2.2); l.extra('Schachtel',5.4,-31.5,2,1,1.6)
    l.star(5,-1.4,.5).star(0,-3).star(-1,-8.5).star(1,-8.5).star(0,-15.5).star(-1,-23).star(5.2,-29,.6).star(5.4,-31.5,1).star(-5.6,-34).star(4,-60)
    l.duck(3,-26,-30)
    l.write()
if __name__=='__main__':
    for f in (zuckerdose,glas,butterdose,popcorn,vorratsschrank,herdkante,toaster,tuerfach,gemuesefach,eisschale,eisfach,klangwiese): f()
