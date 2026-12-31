"""Schreibt alle elf Abschnitte als Godot-Szenen. Aufruf im Projektordner: python tools_src/abschnitte.py
Änderungen an Abschnitten hier machen, sonst überschreibt der nächste Lauf sie."""
import re,sys
from pathlib import Path
sys.path.insert(0,str(Path(__file__).parent))
import wege
src=Path('game/scenes/test_room.tscn').read_text(encoding='utf-8')
FLOOR='0.44, 0.27, 0.21'; HOLZ,FLIESE,ZUCKER,KERAMIK,METALL,TOAST,STEIN,PAPIER,KOHLE,GLUT,REIF=range(11)
DEEP='0.20, 0.12, 0.11'; WALL='0.30, 0.12, 0.085'; SUGAR='0.85, 0.82, 0.74'
def n3(*v): return 'Vector3('+', '.join(str(round(x,3)) for x in v)+')'
class L:
    def __init__(s,name,title,song='nacht',width=14,wall=True,ambient='0.80, 0.55, 0.48',moon='0.72, 0.88, 1.0'):
        s.name=name;s.title=title;s.song=song;s.w=width;s.wall=wall;s.n=[];s.b=[];s.k=0;s.cps=[];s.goal=None;s.floors=[];s.ambient=ambient;s.moon=moon;s.ground=KOHLE;s.tone=FLOOR;s.stars=[];s.extras=[];s.xn=0;s.hold=0;s.hz=[];s.cold=False;s.wallc=WALL;s.sides=[];s.riddles=[];s.knobs=0;s.rooms=0;s.side_n=0;s.strips=[];s.cuts=[];s.start=0.0;s.fixed=set();s.locks=[];s.keys={};s.chests=[]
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
    def weg(self,z,art,**p):
        """Schneidet den Bauplan bei z durch, siehe wege.py. Vor allen Böden aufrufen."""
        assert not self.strips; self.cuts.append(dict(p,z=float(z),art=art)); return self
    def floor(s,a,b,y,deep=False,color=None):
        inside=[c['z'] for c in s.cuts if b<c['z']<a]
        if inside: s.floor(a,inside[0],y,deep,color); return s.floor(inside[0],b,y,deep,color)
        s.k+=1; top=y-.4 if deep else y; h=max(1,top+1)
        s.block(f'Boden{s.k}',0,top,(a+b)/2,s.w,h,a-b,color or (DEEP if deep else s.tone),ZUCKER if color==SUGAR else s.ground); s.floors.append((a,b,y)); s.strips.append((a,b,y,False))
    def gapwall(s,a,b,y): s.floors.append((a,b,y)); s.strips.append((a,b,y,True))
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
        y=next(f[2] for f in s.floors if f[0]>=z>f[1]); s.riddles.append((z,z+length)); return s.node(name,'Node3D','World',True,position=n3(0,y,z),script=f'ExtResource("{script}")',length=float(length),**p)
    def cp(s,y,z): s.cps.append((y,z))
    # --- Schlüssel und Schlösser ---
    def lock(s,z,length,*forms):
        """Verkettete Tür bei z. Sie braucht je einen Schlüssel mit diesen Zeichen."""
        y=next(f[2] for f in s.floors if f[0]>=z>f[1]); s.locks.append((z,z+length,forms))
        return s.node('Schloss','Node3D','World',True,position=n3(0,y,z),script='ExtResource("keylock")',length=float(length),forms='Array[int](['+', '.join(map(str,forms))+'])')
    def key(s,form,x,z,where,wrap=0,up=0.0):
        """Schlüssel auf der letzten Seitenfläche. where: steht im letzten Hinweis am Schloss."""
        assert form not in s.keys,(s.name,'zweimal dasselbe Zeichen'); s.keys[form]=z
        return s.node(f'Schluessel{form+1}','Node3D','World',position=n3(x,s.at[1]+up+.05,z),script='ExtResource("key")',form=form,wrap=wrap,where=f'"{where}"')
    def chest(s,form,x,z,turn=0.0):
        s.chests.append(form); return s.node('Truhe','Node3D','World',position=n3(x,s.at[1],z),rotation_degrees=n3(0,turn,0),script='ExtResource("chest")',form=form)
    # --- Seitenflächen rechts neben dem Weg, nur zum Umsehen ---
    def side(s,a,b,color,pattern,depth=10,lift=0.0):
        """Fläche von z=a bis z=b rechts neben dem Weg. Sie liegt ganz auf einem Boden und nie neben Rätsel oder Gefahr, sonst wäre sie eine Abkürzung."""
        fa,fb,y=next(f for f in s.floors if f[0]>=a and f[1]<=b); up=min(s.floors,key=lambda f:abs(f[0]-fb))
        if up[2]>y+1.2: assert b-fb>=4.5,(s.name,a,b,'zu nah an der Stufe')
        for ra,rb in s.riddles: assert b>=rb or a<=ra,(s.name,a,b,'neben einem Rätsel')
        for _,z in s.hz: assert z>a+.9 or z<b-.9,(s.name,a,b,'neben einer Gefahr')
        s.at=(s.w/2+depth/2,y+lift,(a+b)/2,depth,a-b); s.side_n+=1; s.sides.append((a,b,depth,y+lift,color,pattern,s.side_n)); return s
    def put(s,name,x,z,sx,h,sz,color,pattern,up=0.0,turn=0.0,tilt=0.0,roll=0.0):
        """Fester Klotz auf der letzten Seitenfläche. h: seine Höhe, up: wie hoch er liegt."""
        s.xn+=1; p=dict(rotation_degrees=n3(tilt,turn,roll)) if turn or tilt or roll else {}
        return s.block(f'{name}{s.xn}',x,s.at[1]+up+h,z,sx,h,sz,color,pattern,**p)
    def hills(s,color,texture,bumps,west=0.0):
        """Hügeliges Gelände auf der letzten Seitenfläche, west: so weit reicht es auf den Weg hinüber."""
        cx,y,cz,d,l=s.at; s.xn+=1; w=d+west; mx=cx-west/2; s.hill=(mx,cz,w,l,bumps)
        for x,_,z in s.stars: assert not(mx-w/2<x and abs(z-cz)<l/2) or s.hill_at(x,z)<.08,(s.name,'Stern im Hügel',x,z)
        return s.node(f'Gelaende{s.xn}','StaticBody3D','World',position=n3(mx,y,cz),script='ExtResource("landscape")',area=f'Vector2({w}, {l})',color=f'Color({color}, 1)',texture=f'"{texture}"',
            bumps='Array[Vector4](['+', '.join(f'Vector4({round(x-mx,3)}, {round(z-cz,3)}, {r_}, {h})' for x,z,r_,h in bumps)+'])')
    def hill_at(s,x,z):
        t=0
        for bx,bz,r_,h in s.hill[4]:
            q=max(0,min(1,1-((x-bx)**2+(z-bz)**2)**.5/r_)); t+=h*q*q*(3-2*q)
        return t
    def hide(s,form,x,z,room=-1,turn=0.0,color='0.436, 0.65, 0.788',lock=0,glow=.4,up=0.0,room_z=None):
        s.xn+=1; p={}
        if room>=0:
            c=room_z if room_z is not None else s.at[2]; y=s.at[1]
            for ra,rb in s.riddles: assert c-4.6>=rb or c+4.6<=ra,(s.name,'Geheimraum neben Rätsel',c)
            for cy,cz in s.cps+[s.goal]: assert cz+1.5<c-4.6 or cz+1.5>=z,(s.name,'Geheimraum hinter Kontrollpunkt',cz,c)
            p=dict(room=room,room_at=n3(100+s.rooms*50,y,c),glow=glow); s.rooms+=1; s.knobs+=3
        return s.node(f'Versteck{s.xn}','Node3D','World',position=n3(x,s.at[1]+up,z),rotation_degrees=n3(0,turn,0),script='ExtResource("hideout")',form=form,color=f'Color({color}, 1)',lock=lock,**p)
    def knob(s,x,z,up=0.0):
        s.knobs+=1; s.xn+=1; return s.node(f'Goldknopf{s.xn}','Node3D','World',position=n3(x,s.at[1]+up,z),script='ExtResource("gold")')
    def toy(s,script,x,z,up=0.0,turn=0.0,**p):
        s.xn+=1; return s.node(f'Spielzeug{s.xn}','Node3D','World',position=n3(x,s.at[1]+up,z),rotation_degrees=n3(0,turn,0),script=f'ExtResource("{script}")',**p)
    def thingy(s,shape,x,z,scale,solid,turn=0.0,color=None,up=0.0):
        """Küchenkram mit fester Mitte. solid: (Breite, Höhe, Tiefe), man kann nicht hinauf."""
        s.xn+=1; deco(s,f'Kram{s.xn}',shape,x,s.at[1]+up,z,scale,turn,color)
        return s.block(f'KramFest{s.xn}',x,s.at[1]+up+solid[1],z,*solid,invisible=True)
    def nook(s,x,y,z,what):
        """Was am Ende einer Sackgasse wartet, in Raumkoordinaten."""
        def add(name,script,x,y,z,**p): s.xn+=1; s.fixed.add(len(s.n)); s.node(f'{name}{s.xn}','Node3D','World',position=n3(x,y,z),script=f'ExtResource("{script}")',**p)
        def lump(x,z,sx,h,sz,color,pattern,up=0.0,turn=0): s.xn+=1; s.fixed.add(len(s.n)); s.block(f'Nische{s.xn}',x,y+up+h,z,sx,h,sz,color,pattern,rotation_degrees=n3(0,turn,0))
        s.knobs+=1
        if what=='knopf': lump(x,z-.6,2.6,.8,1.8,'0.52, 0.13, 0.08' if not s.cold else '0.30, 0.46, 0.74',PAPIER,turn=10); add('Goldknopf','gold',x,y+.8,z-.6)
        elif what=='pudding': add('Spielzeug','pudding',x+.6,y,z+1.2); lump(x-.4,z-1.4,2.4,2.2,1.8,'0.62, 0.36, 0.24',PAPIER,turn=6); add('Goldknopf','gold',x-.4,y+2.2,z-1.4)
        elif what=='turm':
            lump(x+1.6,z+.4,1.5,.9,1.5,SUGAR,ZUCKER); lump(x,z-.7,1.6,1.8,1.6,'0.36, 0.5, 0.62',METALL); lump(x-1.6,z-.7,1.6,2.7,1.6,'0.70, 0.52, 0.24',PAPIER); add('Goldknopf','gold',x-1.6,y+2.7,z-.7)
    def tidy(s,rects):
        """Große Sachen neben dem Weg stehen nach dem Umbau vielleicht im Weg oder zwischen Kamera und Figuren. Dann weiter nach links damit."""
        def bad(x,y,z,size,window):
            low,top=(y-2.2*size,y+2.2*size) if window else (y,y+3.2*size); wide=size*(.5 if window else 1.15)
            for q in rects:
                if not q.x0-wide-.4<x<q.x1+wide+.4: continue
                if q.z0-size*1.3<z<q.z1+size*1.3 and low<q.top+3: return True
                far,near=q.z0,min(q.z1,z)  # Blick der Kamera: 40 Grad von oben
                if near>far and z-near<18 and q.y+.6+max(z-near,0)*.84<top and q.top+1.6+min(z-far,18)*.84>low: return True
            return False
        for i,text in enumerate(s.n):
            m=re.search(r'"([A-Z]\w*)" type="Node3D" parent="World"\]\nposition = Vector3\(([^)]*)\)',text)
            if not m or 'ExtResource("prop")' not in text or m[1].startswith(('Kram','Lauerkatze')): continue
            x,y,z=map(float,m[2].split(',')); size=float(re.search(r'\nsize = ([\d.]+)',text)[1]); window=m[1].startswith(('Fenster','Gitter','Regal'))
            if any(q.x0<x<q.x1 and q.z0<z<q.z1 and q.st%2==0 for q in rects) or not bad(x,y,z,size,window): continue
            free=next((x-d*.5 for d in range(1,140) if not bad(x-d*.5,y,z,size,window)),None)
            if free is None: print('  weg:',s.name,m[1]); s.n[i]=''
            else: s.n[i]=text.replace(f'Vector3({m[2]})',n3(free,y,z),1)
    def write(s):
        type(s).last=s
        off,rects,ways=wege.lay(s); wege.check(s,rects)
        if '--karte' in sys.argv: print(s.name,off); print(wege.plan_picture(s,rects,ways))
        def place(x,y,z): o=off[sum(1 for c in s.cuts if z<c['z'])]; return x+o[0],y+o[1],z+o[2]
        for z,b,forms in s.locks:
            for c in s.cuts: assert not z-.3<c['z']<b,(s.name,'Schnitt im Schloss',z)
            for ra,rb in s.riddles: assert b<=ra or z>=rb,(s.name,'Schloss im Rätsel',z)
            for sa,sb,*_ in s.sides: assert not sb<z-.3<z<sa,(s.name,'Seitenfläche führt am Schloss vorbei',z)
            for f in forms: assert s.keys[f]>z+1,(s.name,'Schlüssel hinter dem Schloss',f)
        assert sorted(s.keys)==sorted([f for q in s.locks for f in q[2]]+s.chests),(s.name,'Schlüssel und Schlösser passen nicht zusammen')
        for c in s.cuts:  # Belohnung in der Sackgasse
            if 'nische' in c: s.nook(*c['nische'],c.get('was','knopf'))
        s.node('Stars','Node3D','World',True)
        for i,p in enumerate(s.stars): s.node(f'Stern{i+1}','Node3D','World/Stars',position=n3(*p),script='ExtResource("star")')
        assert len(s.stars)==10,(s.name,len(s.stars))
        spot=re.compile(r'(\nposition = )Vector3\(([^)]*)\)')
        for i,text in enumerate(s.n):
            if i not in s.fixed: s.n[i]=spot.sub(lambda m:m[1]+n3(*place(*map(float,m[2].split(',')))),text,1)
        s.tidy(rects); wege.build(s,rects); wege.route(s,off,rects,ways)
        ext=src[:src.index('[sub_resource')]
        ext=ext.replace('res://scripts/world/test_room.gd',f'res://scripts/levels/{getattr(s,"script",s.name)}.gd')
        extra=[('weg','world/route'),('lift','world/lift'),('corn','things/corn'),('heavy','world/heavy'),('handle','world/handle'),('front','levels/heat_front'),('toaster','levels/toaster'),('slot','levels/toast_slot'),('prop','look/prop'),('star','things/star'),('drip','hazards/drip'),('roller','hazards/roller'),('jet','hazards/gas_jet'),('duck','fun/duck'),('window','riddles/frost_window'),('song','riddles/glass_song'),('sponges','riddles/sponge_scale'),('kettle','riddles/kettle'),('dials','riddles/twin_dials'),('watch','riddles/cat_watch'),('lids','riddles/lid_memory'),('change','riddles/spot_change'),('pantry','riddles/pantry'),('gust','hazards/gust'),('lights','riddles/light_lids'),('slide','riddles/ice_slide'),('path','riddles/step_path'),('floe','things/floe'),('frostbart','levels/frostbart'),('heart','levels/heart_dials'),('hideout','fun/hideout'),('gold','fun/gold_button'),('landscape','fun/landscape'),('pudding','fun/pudding'),('tone','fun/tone_plate'),('cat','look/cat'),('key','things/lost_key'),('keylock','riddles/key_lock'),('chest','fun/key_chest')]
        ext=ext.rstrip()+'\n'+''.join(f'[ext_resource type="Script" path="res://scripts/{p}.gd" id="{i}"]\n' for i,p in extra if Path(f'game/scripts/{p}.gd').exists())+'\n'
        subs=src[src.index('[sub_resource'):src.index('[node name="TestRoom"')].replace('Color(0.554, 0.714, 0.806, 1)',f'Color({s.ambient}, 1)').replace('size = Vector3(13.6, 0.04, 3)',f'size = Vector3({s.w-.4}, 0.04, 3)')
        head=f'[node name="Level" type="Node3D"]\nprocess_mode = 3\nscript = ExtResource("room")\ntitle = "{s.title}"\nsong = "{s.song}"\n{"cold = true"+chr(10) if s.cold else ""}\n[node name="World" type="Node3D" parent="."]\nprocess_mode = 1\n\n[node name="Blocks" type="Node3D" parent="World"]\n\n'
        cps='[node name="Checkpoints" type="Node3D" parent="World"]\nunique_name_in_owner = true\n\n'+''.join(f'[node name="Punkt{i+1}" type="Marker3D" parent="World/Checkpoints"]\nposition = {n3(*place(0,y,z))}\n\n' for i,(y,z) in enumerate(s.cps))
        goal=f'[node name="Goal" type="Node3D" parent="World"]\nunique_name_in_owner = true\nposition = {n3(*place(0,*s.goal))}\n\n'
        tail=src[src.index('[node name="Funke"'):].replace('Color(0.831, 0.906, 0.949, 1)',f'Color({s.moon}, 1)')
        if hasattr(s,'cam'): tail=tail.replace('script = ExtResource("cam")\n',f'script = ExtResource("cam")\nextra_distance = {s.cam}.0\n')
        Path(f'game/scenes/levels/{s.name}.tscn').write_text(ext+subs+head+'\n'.join(s.n)+'\n'+cps+goal+tail,encoding='utf-8',newline='\n')

EXTRAS={'Zuckerwuerfel':(SUGAR,ZUCKER),'Buch':('0.52, 0.13, 0.08',PAPIER),'Schachtel':('0.62, 0.36, 0.24',PAPIER),
    'Brett':('0.56, 0.38, 0.27',HOLZ),'Dose':('0.36, 0.5, 0.62',METALL),'Untersetzer':('0.42, 0.642, 0.78',KERAMIK),'Knaecke':('0.78, 0.52, 0.28',TOAST)}
def deco(l,name,shape,x,y,z,scale=1.0,turn=0.0,color=None):
    p=dict(position=n3(x,y,z),rotation_degrees=n3(0,turn,0),script='ExtResource("prop")',shape=shape,size=scale)
    if color:p['color']=f'Color({color}, 1)'
    l.node(name,'Node3D','World',**p)
TASSE,ROHR,KARTON,DOSE,KAESE,BROT,EISBLOCK,TUCH=range(8)  # Formen der hohlen Gegenstände
BECHER,LEITUNG,PACKUNG,MAUSENEST,SPIELDOSE,SCHNEEKUGEL,KABINETT,KAESEHOEHLE,BACKSTUBE,AQUARIUM,UHRWERK,DOSENMOND,KINO,EISDISCO,GARTEN,ATELIER=range(16)
STERN,HERZ,MOND,RAUTE=range(4)  # Zeichen der Schlüssel
IMEIS,INGLUT=1,2  # was einen Schlüssel festhält
MARSHMALLOW,PILZ,SCHWAMM,HEFETEIG=range(1,5)  # was außer Pudding noch federt  # was darin steckt
MEHL='0.74, 0.70, 0.62'; SCHNEE='0.80, 0.90, 0.96'; STAHL='0.70, 0.78, 0.82'; GRUEN='0.20, 0.42, 0.33'; ROT='0.62, 0.20, 0.14'; PAPPE='0.72, 0.42, 0.20'
CUP,BOWL,GLASS,WINDOW,SPOON,JAR,PAN,PLUG,SHELF,CUBES,MILK,BOTTLE,EGGS,CARROT,RACK=range(15)
DECO=Path('game/scripts/look/prop.gd').exists()

def zuckerdose():
    l=L('zuckerdose','1  Zuckerdose'); l.hold=12
    l.weg(-10,'seite',s=-1,dh=3,irr=6,irrh=.7,was='turm',blick='Links oder rechts? Links stapeln sich Bücher.',rat='Links die Bücher hinauf. Rechts geht es nicht weiter, aber da glänzt etwas.')
    l.weg(-23.5,'seite',s=1,dh=-3,via='rampe',blick='Ein Lineal führt hinunter.',rat='Rechts das Lineal hinunter, dort unten steht das Fenster.')
    l.weg(-35.4,'kehre',s=1,R=15,dh=-1,blick='Hinter dem Fenster geht es um die Ecke.',rat='Rechts herum und zurück nach vorn, dann seht ihr die Zuckerdose.')
    l.weg(-53.2,'seite',s=-1,S=24,D=15,dh=4,via='aufzug',blick='Oben scheint der Mond. Eine Waagschale steht bereit.',rat='Stellt euch beide auf die Waagschale links hinten, sie trägt euch hinauf.')
    l.ground=KOHLE; l.tone='0.494, 0.289, 0.233'
    l.floor(2,-8,0); l.floor(-8,-10,1,color=SUGAR); l.floor(-10,-14,2)
    l.pool('Puddle',-14,-23,2); l.floor(-23,-47,2); l.riddle('window','Fensterbotschaft',-35,11); l.floor(-47,-58,5.2)
    l.block('Tin',0,3.6,-41,2,1.6,2,'0.435, 0.653, 0.788',KERAMIK,parent='World',script='heavy',uniq=True,travel=n3(0,0,-5))
    l.cp(0,0); l.cp(2,-12); l.cp(2,-37); l.goal=(5.2,-55)
    if DECO:
        deco(l,'Fenster',WINDOW,-12,8,-14,3.2,90); deco(l,'Zuckerdose',BOWL,-11.2,0,-36,2.6); deco(l,'Tasse',CUP,-11,0,-2,2.4); deco(l,'Wuerfel',CUBES,5.4,5.2,-56.6,1); deco(l,'Loeffel',SPOON,9.5,-1,-28,2.4,10); deco(l,'Regal',SHELF,-13,10,-48,3,90)
    l.extra('Zuckerwuerfel',5.6,-3,1.4,1,1.4); l.extra('Zuckerwuerfel',5.6,-4.4,1.4,2,1.4); l.extra('Buch',-5,-2.5,3,.6,2.2); l.extra('Untersetzer',5,-37.6,2.6,.5,2.6); l.extra('Dose',-5.6,-38,1.6,1,1.6)
    l.star(5.6,-4.4,2).star(-5,-2.5,.6).star(-6,-12).star(6,-12.6).star(5.4,-18.5).star(-6,-24.6).star(5.8,-26).star(5,-37.6,.5).star(-5.6,-38,1).star(6,-55)
    l.duck(-6.2,1.3,30)
    l.side(1.6,-6.6,'0.56, 0.38, 0.27',HOLZ)
    l.hills(MEHL,'zucker',[(15.0,-.6,3.0,1.1),(12.2,1.0,1.8,.5),(16.2,-4.6,2.4,.9)])
    l.hide(TASSE,11.6,-3.4,BECHER,turn=-14,glow=.8,room_z=-4.0); l.hide(ROHR,8.7,-5.0,color=GRUEN)
    l.put('Buch',8.8,.3,2.4,.45,1.8,'0.52, 0.13, 0.08',PAPIER,turn=12); l.knob(15.2,-.6,1.05); l.toy('pudding',8.9,-2.4,look=MARSHMALLOW,color='Color(0.95, 0.90, 0.86, 1)')
    l.lock(-9.4,2.8,STERN); l.key(STERN,14.4,-5.7,'rechts vom Weg hinter der großen Tasse')
    l.side(-47.6,-53.0,'0.42, 0.30, 0.26',STEIN,lift=.4)
    l.put('Zuckerwuerfel',8.0,-48.4,1.2,.5,1.0,SUGAR,ZUCKER,turn=10); l.put('Buch',12.2,-51.9,2.6,.6,1.8,'0.16, 0.34, 0.46',PAPIER,turn=-8)
    l.hide(ROHR,10.0,-50.2,color=GRUEN); l.hide(ROHR,12.9,-49.3,color=GRUEN); l.hide(ROHR,15.6,-50.6,LEITUNG,color=GRUEN,glow=0.0,room_z=-47.2); l.knob(12.2,-51.9,.6)
    l.write()
def glas():
    l=L('glas','2  Übergelaufenes Glas',ambient='0.50, 0.68, 0.86'); l.hold=10
    l.at0=(0,4,0)
    l.weg(-15.4,'seite',s=-1,dh=-3,irr=6,was='pudding',blick='Es geht hinunter. Aber wo?',rat='Links die Stufen hinunter ans Becken.')
    l.weg(-33.9,'seite',s=-1,dh=3,via='aufzug',blick='Weiter oben klickt etwas. Eine Waagschale steht bereit.',rat='Stellt euch beide auf die Waagschale links, sie trägt euch hinauf.')
    l.weg(-43.4,'seite',s=1,dh=-4,blick='Tief unten steht ein Tor im Wasser.',rat='Rechts die Stufen hinunter.')
    l.weg(-65.3,'seite',s=1,dh=3,via='rampe',S=24,blick='Von oben tropft es.',rat='Rechts das Lineal hinauf zum Wasserhahn.')
    l.weg(-78.3,'kehre',s=1,R=14,dh=-3,blick='Hier geht es um die Ecke.',rat='Rechts herum und zurück nach vorn, dort liegen die Deckel.')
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
    l.side(-23.6,-33.8,'0.30, 0.44, 0.52',FLIESE,lift=-.3)
    l.hills(MEHL,'zucker',[(9.6,-31.6,2.6,.9),(15.6,-25.0,2.4,.8)])
    l.put('Buch',10.6,-26.6,3.2,.7,2.4,'0.52, 0.13, 0.08',PAPIER,turn=8); l.put('Buch',10.9,-26.8,2.6,.7,2.0,'0.70, 0.52, 0.24',PAPIER,up=.7,turn=-6); l.put('Buch',10.7,-26.7,2.0,.7,1.5,'0.16, 0.34, 0.46',PAPIER,up=1.4,turn=14)
    l.hide(KARTON,14.4,-28.9,PACKUNG,turn=-10,color=PAPPE,glow=.25,room_z=-28.7); l.hide(TASSE,8.8,-28.6,color=ROT,turn=24)
    l.toy('pudding',13.0,-26.0); l.knob(10.7,-26.7,2.1)
    l.chest(MOND,8.7,-24.7,20); l.key(MOND,16.3,-32.4,'rechts vom Weg')
    l.side(-60.4,-64.6,'0.30, 0.44, 0.52',FLIESE,depth=8); l.hide(DOSE,12.2,-62.3,DOSENMOND,color=STAHL,turn=-72,glow=.2,room_z=-61.6); l.put('Dose',9.2,-63.4,1.4,1.0,1.4,'0.36, 0.5, 0.62',METALL); l.knob(9.2,-63.4,1.0)
    l.lock(-77.7,2.4,HERZ); l.key(HERZ,8.4,-61.4,'vor den Tropfen rechts vom Weg, in einem Eisklotz',IMEIS)
    l.write()
def butterdose():
    l=L('butterdose','3  Butterdose',ambient='0.86, 0.60, 0.50')
    l.weg(-14,'seite',s=1,dh=2,irr=6,was='turm',blick='Drüben! Und jetzt?',rat='Rechts die Bücher hinauf. Links ist nur etwas zum Naschen.')
    l.weg(-28,'seite',s=-1,dh=-4.4,via='rampe',S=24,blick='Von unten duftet es nach Schokolade.',rat='Links das Lineal hinunter zur Schokolade.')
    l.weg(-44.7,'hoch',dh=4,D=13,via='aufzug',tw=4.6,blick='Der Weg endet an einer hohen Kante.',rat='Stellt euch beide auf die Waagschale vor der Kante, sie trägt euch hinauf.')
    l.weg(-68,'seite',s=-1,dh=2,irr=6,irrh=.7,was='pudding',blick='Etwas rumpelt weiter oben.',rat='Links die Bücher hinauf zu den Walnüssen.')
    l.weg(-81.6,'kehre',s=-1,R=20,dh=-5,blick='Hier geht es um die Ecke.',rat='Links herum, zurück nach vorn und hinunter zum Tablett.')
    l.ground=KOHLE; l.tone='0.50, 0.31, 0.24'
    l.floor(2,-7,0); l.thing('Butter',1,0,0,-6,2,.9,1.5,flow_offset=n3(0,0,-4.25),flow_size=n3(6,.5,6.5)); l.gapwall(-7,-13.5,0)
    l.floor(-13.5,-27,0); l.thing('Cheese',1,-1.8,0,-23.4,2,3,2,cheese='true',flow_offset=n3(3,1.6,-2.4),flow_size=n3(3.4,1.6,2.4))
    l.floor(-27,-50,3.4); l.riddle('kettle','Schokolade',-44,11); l.thing('Soft2',1,0,3.4,-49,2,.9,1.5,flow_offset=n3(0,0,-6),flow_size=n3(6,.5,10),remelt_time=4.0); l.gapwall(-50,-60,3.4)
    l.floor(-60,-102,3.4); l.riddle('change','WasIstAnders',-96,10.5)
    l.hazard('roller',0,-69,7.4,0,nut='true'); l.hazard('roller',0,-73.5,6.4,1.5,nut='true'); l.hazard('roller',0,-78,5.6,3,nut='true')
    l.cp(0,0); l.cp(0,-16); l.cp(3.4,-30); l.cp(3.4,-46.5); l.cp(3.4,-62.5); l.cp(3.4,-83.5); l.goal=(3.4,-99)
    if DECO:
        deco(l,'Butterdose',BOWL,-11.4,0,-8,2.8,0,'1.0, 0.81, 0.27'); deco(l,'Fenster',WINDOW,-12,9,-30,3.2,90); deco(l,'Messer',SPOON,9.6,-1,-38,2.6,0); deco(l,'Glas',GLASS,-11.2,0,-52,3)
    l.extra('Brett',5.2,-2.4,2.8,.6,3); l.extra('Knaecke',-5.4,-1.6,2.2,.4,2.2); l.extra('Schachtel',5.4,-16.4,2,1,1.6); l.extra('Dose',5.4,-18.2,1.6,2,1.6); l.extra('Buch',-5.2,-17,3,.6,2.2); l.extra('Untersetzer',5,-29.4,2.6,.5,2.6); l.extra('Zuckerwuerfel',-5.6,-64,1.4,1,1.4); l.extra('Zuckerwuerfel',-5.6,-65.4,1.4,2,1.4)
    l.star(5.2,-2.4,.6).star(-5.4,-1.6,.4).star(6,-15).star(5.4,-18.2,2).star(-5.2,-17,.6).star(-6,-25).star(5,-29.4,.5).star(-5.6,-32).star(-5.4,-75.8).star(-5.6,-65.4,2)
    l.duck(6.2,-26.3,-60)
    l.side(1.6,-4.6,'0.50, 0.36, 0.28',HOLZ,depth=7); l.hide(BROT,10.8,-.9,BACKSTUBE,color='0.74, 0.46, 0.22',turn=-8,glow=.5,room_z=-3.2)
    l.side(-14.4,-21.8,'0.62, 0.46, 0.30',HOLZ,lift=.3)
    l.hills('0.80, 0.56, 0.24','toast',[(8.8,-20.6,1.9,.6),(16.2,-15.4,2.4,1.2),(12.4,-21.4,1.8,.7)])
    l.hide(KAESE,13.6,-18.1,KAESEHOEHLE,color='0.94, 0.69, 0.22',turn=-12,glow=.15,room_z=-18.6); l.hide(KAESE,9.4,-17.6,color='0.94, 0.69, 0.22',turn=16)
    l.knob(16.2,-15.4,1.15)
    l.side(-60.4,-67.4,'0.50, 0.36, 0.28',HOLZ,lift=-.4)
    l.hide(ROHR,9.4,-65.6,color=GRUEN); l.hide(ROHR,12.4,-64.6,color=GRUEN); l.toy('pudding',15.2,-62.6,color='Color(0.95, 0.72, 0.2, 1)'); l.put('Schachtel',15.4,-66.0,2.4,2.3,1.8,'0.62, 0.36, 0.24',PAPIER,turn=6); l.knob(15.4,-66.0,2.3)
    l.lock(-81.0,2.2,STERN,RAUTE); l.key(STERN,10.9,-66.7,'vor den Walnüssen rechts, hinter den Rohren'); l.key(RAUTE,12.6,-61.4,'vor den Walnüssen rechts, mitten in der Glut',INGLUT)
    l.node('Tor','Marker3D','World',True,position=n3(-5,0,-21.6))
    l.write()
def popcorn():
    l=L('popcorn','4  Popcornschüssel',ambient='0.86, 0.50, 0.42'); l.hold=7.5
    l.weg(-15.6,'seite',s=1,dh=2,blick='Der Turm geht weiter. Nur wo?',rat='Rechts die Bücher hinauf. Eiswürfel nimmt den Mais mit.')
    l.weg(-27.9,'seite',s=-1,dh=2,irr=6,was='turm',blick='Weiter hinauf! Vergesst den Mais nicht.',rat='Links die Bücher hinauf, mit dem Mais.')
    l.weg(-47.9,'kehre',s=1,R=12,dh=-3,blick='Hier geht es um die Ecke.',rat='Rechts herum und zurück nach vorn, mit dem Mais.')
    l.weg(-70.7,'seite',s=-1,S=23.7,dh=3,via='aufzug',blick='Oben schnurrt etwas.',rat='Stellt euch beide auf die Waagschale links, sie trägt euch hinauf.')
    l.weg(-84.5,'seite',s=-1,dh=2,blick='Fast an der Spitze.',rat='Links die letzten Bücher hinauf.')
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
    l.side(1.6,-7.0,'0.44, 0.24, 0.18',STEIN,lift=.3)
    l.hills('0.86, 0.80, 0.66','zucker',[(9.6,-5.6,2.2,.8),(15.4,-1.0,2.2,.7)]); l.hide(TASSE,13.2,-3.6,turn=18,color='0.78, 0.55, 0.20'); l.hide(ROHR,9.2,-1.6,color=GRUEN); l.knob(15.9,-6.1); l.toy('pudding',12.2,.7,look=SCHWAMM,color='Color(0.94, 0.78, 0.28, 1)')
    l.side(-57.6,-70.4,'0.50, 0.30, 0.24',HOLZ,depth=12)
    l.hills('0.90, 0.82, 0.62','zucker',[(17.0,-59.4,3.2,1.5),(9.0,-69.6,2.6,.9),(16.8,-69.4,3.0,1.3),(13.6,-58.6,1.8,.6)])
    l.hide(DOSE,13.6,-65.0,SPIELDOSE,color='0.62, 0.20, 0.16',lock=1,turn=-6,room_z=-64.8); l.hide(KARTON,9.6,-61.8,KINO,color=PAPPE,turn=14,glow=.2,room_z=-62.4)
    for i in range(5): l.toy('tone',8.4+i*1.3,-67.2,tone=i+1)
    l.put('Buch',17.2,-64.2,2.2,.9,2.6,'0.16, 0.34, 0.46',PAPIER); l.put('Buch',17.4,-64.4,1.8,.9,2.0,'0.70, 0.52, 0.24',PAPIER,up=.9); l.knob(17.4,-64.4,1.8); l.knob(17.0,-59.4,1.4)
    l.lock(-87.0,2.2,MOND); l.key(MOND,12.8,-69.3,'vor dem Aufzug rechts, hinter den Klangplatten')
    l.node('Lauerkatze','Node3D','World',position=n3(27.0,-1.4,-68.0),rotation_degrees=n3(0,-30,0),scale=n3(4.2,4.2,4.2),script='ExtResource("cat")')
    l.write()
def vorratsschrank():
    l=L('vorratsschrank','5  Der Vorratsschrank',ambient='0.74, 0.56, 0.54')
    l.at0=(0,6,0)
    l.weg(-16.3,'seite',s=-1,S=24,dh=-6,irr=6,was='pudding',blick='Unten steht eine Schranktür offen.',rat='Links die Stufen hinunter in den Vorratsschrank.')
    l.weg(-37.5,'seite',s=-1,dh=5,via='aufzug',blick='Frische Luft! Sie kommt von oben.',rat='Stellt euch beide auf die Waagschale links, sie trägt euch hinauf.')
    l.ground=KOHLE; l.tone='0.532, 0.313, 0.25'
    l.floor(2,-50,0); l.riddle('pantry','Schrank',-36,14)
    l.cp(0,0); l.cp(0,-18); l.goal=(0,-47)
    if DECO:
        deco(l,'Fenster',WINDOW,-12,8,-8,3.2,90); deco(l,'Regal',SHELF,-13,9,-28,3,90); deco(l,'Krug',JAR,-11.4,0,-16,2.8); deco(l,'Tasse',CUP,-11,0,-44,2.6); deco(l,'Wuerfel',CUBES,5.6,0,-49,1)
    l.extra('Buch',5,-3,3,.6,2.2); l.extra('Schachtel',5.4,-8.4,2,1,1.6); l.extra('Schachtel',5.4,-10,2,2,1.6); l.extra('Dose',-5.6,-10,1.5,1,1.5); l.extra('Zuckerwuerfel',5.6,-41,1.4,1,1.4); l.extra('Knaecke',-5.4,-41,2.2,.4,2.2)
    l.star(5,-3,.6).star(-5.8,-4).star(5.4,-10,2).star(-5.6,-10,1).star(6,-14.5).star(-6.2,-23.6).star(6.2,-23.6).star(5.6,-41,1).star(-5.4,-41,.4).star(5,-46)
    l.duck(-6.1,-46,40)
    l.side(1.6,-15.6,'0.46, 0.30, 0.24',HOLZ,depth=12,lift=-.3)
    l.hills(MEHL,'zucker',[(16.6,-.6,3.0,1.4),(9.4,-13.6,2.8,1.0),(14.0,-14.4,2.6,1.5),(11.6,-6.6,1.7,.5)])
    l.hide(TUCH,-6.93,-6.2,MAUSENEST,turn=90,color='0.69, 0.22, 0.12',glow=0.0,up=.3,room_z=-7.0)
    l.hide(BROT,15.4,-7.4,color='0.74, 0.46, 0.22',turn=-14); l.hide(ROHR,9.6,-2.0,color=GRUEN); l.hide(DOSE,11.6,-10.0,UHRWERK,color=STAHL,turn=22,glow=.3,room_z=-9.0); l.toy('pudding',12.8,-3.2,color='Color(0.35, 0.68, 0.36, 1)')
    l.thingy(BOTTLE,17.6,-11.2,1.5,(1.8,5,1.8),color='0.37, 0.68, 0.43'); l.thingy(JAR,17.4,-4.2,1.0,(2.0,3,2.0),color='0.78, 0.3, 0.2')
    for i in range(5): l.toy('tone',8.2,-4.4-i*1.3,turn=90,tone=5-i)
    l.knob(14.0,-14.4,1.45); l.knob(18.3,1.0)
    l.lock(-15.9,2.6,HERZ); l.key(HERZ,17.9,-13.6,'rechts hinten, hinter der grünen Flasche')
    l.write()
def herdkante():
    l=L('herdkante','6  Herdkante',song='flucht',ambient='0.92, 0.44, 0.33',moon='0.95, 0.72, 0.75'); l.hold=7
    l.weg(-19.9,'seite',s=1,S=20,dh=1.2,via='rampe',blick='Rechts hinauf!',rat='Rechts hinauf!')
    l.weg(-42.4,'seite',s=-1,S=20,dh=1.8,blick='Links hinauf!',rat='Links hinauf!')
    l.weg(-70,'seite',s=-1,S=20,dh=-2,blick='Links hinunter!',rat='Links hinunter!')
    l.weg(-85.4,'seite',s=1,S=22,dh=3,via='rampe',blick='Rechts hinauf!',rat='Rechts hinauf!')
    l.weg(-118,'seite',s=1,S=20,dh=-2.6,blick='Rechts hinunter!',rat='Rechts hinunter!')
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
    l.weg(-18.3,'seite',s=1,S=19,dh=1.8,blick='Er hüpft davon! Rechts hinauf.',rat='Rechts die Stufen hinauf, hinter ihm her.')
    l.weg(-41,'seite',s=-1,S=19,dh=1.8,blick='Er hüpft weiter! Links hinauf.',rat='Links die Stufen hinauf, hinter ihm her.')
    l.ground=STEIN; l.tone='0.526, 0.309, 0.247'
    l.script='toasterkampf'
    l.floor(2,-13.8,0)
    l.n[-1]=l.n[-1].replace('Vector3(12, 1,','Vector3(12, 6,')
    [l.block(f'Ablage{i}',-12.7,-2.4,(a+b)/2,12.5,1,a-b,DEEP) for i,(a,b) in enumerate(((3,-17.6),(-19.4,-40.4),(-42,-67)))]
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
    l.node('Toaster','Node3D','World',True,position=n3(-8.9,-2.4,-8),script='ExtResource("toaster")')
    l.cam=5
    l.cp(0,0); l.cp(0,-19.9); l.cp(0,-42.6); l.goal=(3.4,-90)
    if DECO: deco(l,'Fenster',WINDOW,-20,7,-26,4,90); deco(l,'Tasse',CUP,-17.5,-2.4,-40,2.6); deco(l,'Regal',SHELF,-19,10,-56,3,90)
    l.star(-4.8,-1).star(4.8,-1).star(-4.6,-11).star(4.6,-16).star(-4.8,-19.6).star(4,-28).star(-4,-33.6).star(4.6,-37).star(4.4,-49.5).star(-4.6,-57)
    l.duck(5.3,-58.8,-40)
    l.write()
COLD=dict(song='kalt',ambient='0.50, 0.76, 0.96',moon='0.86, 0.94, 1.0')
def tuerfach():
    l=L('tuerfach','8  Das Türfach',**COLD).fridge(); l.hold=10
    l.at0=(0,3,0)
    l.weg(-17.9,'seite',s=-1,dh=-3,irr=6,was='turm',blick='Zwei Wege. Unten schimmert etwas Weißes.',rat='Links die Stufen hinunter zur Milch.')
    l.weg(-38.7,'seite',s=1,dh=4,via='aufzug',blick='Der Weg endet. Aber da steht eine Waagschale.',rat='Stellt euch beide auf die Waagschale rechts, sie trägt euch hinauf.')
    l.weg(-50.35,'kehre',s=1,R=4,dh=-3,blick='Hier geht es um die Ecke.',rat='Rechts herum und zurück nach vorn, dann hinunter.')
    l.ground=KERAMIK; l.tone='0.2, 0.323, 0.4'
    l.floor(2,-24,0); l.wind('Wind1',-10,12); l.pool('Milch',-24,-33,0); l.n[-1]+='tint = Color(0.93, 0.95, 1, 1)\n'; l.wind('Wind2',-28.5,9)
    l.floor(-33,-66,0); l.riddle('lights','Leuchtdeckel',-50,11)
    l.hazard('roller',0,-54.5,6.2,0); l.hazard('roller',0,-58,5.6,1.5)
    l.cp(0,0); l.cp(0,-19.5); l.cp(0,-35.5); l.cp(0,-52); l.goal=(0,-63)
    deco(l,'Milch1',MILK,-11.5,0,-4,2.6,20); deco(l,'Flasche1',BOTTLE,-11.2,0,-15,2.6,0,'0.37, 0.68, 0.43'); deco(l,'Eier',EGGS,-12,2,-29,1.6,90); deco(l,'Milch2',MILK,-11.5,0,-44,2.8,-15); deco(l,'Flasche2',BOTTLE,-11.2,0,-58,2.8,0,'0.79, 0.5, 0.23'); deco(l,'Gitter',RACK,-13,9,-36,2.4,90)
    l.extra('Untersetzer',5,-1,2.6,.5,2.6); l.extra('Dose',-5.6,-1.4,1.5,1,1.5); l.extra('Schachtel',5.4,-19.4,2,1,1.6); l.extra('Schachtel',5.4,-21,2,2,1.6); l.extra('Knaecke',-5.4,-36.4,2.2,.4,2.2); l.extra('Dose',5.6,-36.4,1.5,1,1.5)
    l.star(5,-1,.5).star(-5.6,-1.4,1).star(-5.6,-8).star(5.6,-13).star(5.4,-21,2).star(-5.4,-28.5).star(-5.4,-36.4,.4).star(5.6,-36.4,1).star(-5.8,-56.2).star(5.8,-60)
    l.duck(-6.2,-21,40)
    l.side(1.6,-3.4,'0.36, 0.52, 0.62',METALL,depth=8); l.hills(SCHNEE,'zucker',[(12.6,-1.2,2.4,1.1),(9.2,-3.0,1.4,.4)]); l.knob(12.6,-1.2,1.05)
    l.key(STERN,8.6,.9,'rechts vom Start')
    l.side(-17.9,-23.4,'0.36, 0.52, 0.62',FLIESE,lift=.3)
    l.hills(SCHNEE,'zucker',[(9.0,-22.4,2.2,.7),(16.0,-18.9,2.0,.9)])
    l.hide(KARTON,13.4,-19.4,BECHER,color='0.30, 0.46, 0.74',turn=-10,glow=.2,room_z=-20.4); l.hide(ROHR,9.6,-19.2,color='0.26, 0.42, 0.56')
    l.lock(-38.35,2.2,RAUTE); l.key(RAUTE,16.2,-22.3,'vor der Milch rechts, hinter dem Karton',IMEIS)
    l.side(-33.6,-38.6,'0.36, 0.52, 0.62',METALL,lift=-.4); l.hide(EISBLOCK,13.0,-35.4,EISDISCO,color='0.56, 0.78, 0.90',turn=-16,glow=.5,room_z=-33.0); l.toy('pudding',9.4,-36.2,color='Color(0.35, 0.68, 0.86, 1)'); l.put('Schachtel',15.8,-37.6,1.8,2.2,1.4,'0.62, 0.36, 0.24',PAPIER); l.put('Schachtel',10.8,-37.9,1.6,1.1,1.2,'0.62, 0.36, 0.24',PAPIER); l.knob(15.8,-37.6,2.2)
    l.chest(STERN,16.0,-34.8,-10)
    l.write()
def gemuesefach():
    l=L('gemuesefach','9  Das Gemüsefach',**COLD).fridge()
    l.at0=(0,2,0)
    l.weg(-13.3,'seite',s=1,dh=2,irr=6,was='pudding',blick='Trocken! Links oder rechts?',rat='Rechts die Stufen hinauf. Eiswürfel nimmt den Mais mit.')
    l.weg(-28.8,'seite',s=-1,dh=-5,S=24,blick='Weit unten steht ein Eisblock.',rat='Links die Stufen hinunter zum Eisblock.')
    l.weg(-40.7,'seite',s=-1,dh=4,via='aufzug',blick='Oben riecht es nach Butter.',rat='Stellt euch beide auf die Waagschale links, sie trägt euch hinauf.')
    l.weg(-62,'kehre',s=-1,R=16,dh=-3,blick='Hier geht es um die Ecke.',rat='Links herum und zurück nach vorn, vorsichtig hinunter.')
    l.ground=FLIESE; l.tone='0.19, 0.31, 0.34'
    l.floor(2,-20,0); l.corn('Mais',-1.5,0,-3,'World',True)
    for row,z in enumerate((-7.5,-11.5)):
        for i,x in enumerate((-4.8,-2.4,0,2.4,4.8)): l.hazard('drip',x,z,2.8,((i+row)%2)*1.4+row*.35)
    l.floor(-20,-47,3.2); l.riddle('slide','Gleitblock',-40,11); l.thing('Butterrest',1,0,3.2,-46,2,.9,1.5,flow_offset=n3(0,0,-6),flow_size=n3(6,.5,10),remelt_time=4.0); l.gapwall(-47,-57,3.2)
    l.floor(-57,-82,3.2)
    for i,(z,every) in enumerate(((-63,6.4),(-67,5.6),(-71,5.0))): l.hazard('roller',0,z,every,i*1.4,tomato='true')
    l.cp(0,0); l.cp(3.2,-23); l.cp(3.2,-42.4); l.cp(3.2,-59.3); l.goal=(3.2,-79)
    deco(l,'Moehre1',CARROT,-10.5,0,-6,2.6,20); deco(l,'Moehre2',CARROT,-11,0,-14,3,-25); deco(l,'Flasche',BOTTLE,-11.2,2,-30,2.6,0,'0.459, 0.676, 0.801'); deco(l,'Moehre3',CARROT,9.8,-1,-38,3,10); deco(l,'Milch1',MILK,-11.5,1,-52,2.8,15); deco(l,'Gitter',RACK,-13,11,-44,2.4,90); deco(l,'Eier',EGGS,-12,3.2,-70,1.7,90)
    l.extra('Dose',5.6,-1,1.5,1,1.5); l.extra('Dose',5.6,-2.5,1.5,2,1.5); l.extra('Untersetzer',-5,-1,2.6,.5,2.6); l.extra('Schachtel',5.4,-24.4,2.2,1,1.6); l.extra('Knaecke',-5.4,-24,2.2,.4,2.2); l.extra('Zuckerwuerfel',-5.6,-60,1.4,1,1.4)
    l.star(5.6,-2.5,2).star(-5,-1,.5).star(6,-9.5).star(-6,-16).star(5.4,-24.4,1).star(-5.4,-24,.4).star(5.8,-27.6).star(-6,-43.5).star(-5.6,-60,1).star(5.6,-69)
    l.duck(6.2,-45.2,-50)
    l.side(-20.6,-28.6,'0.26, 0.46, 0.44',FLIESE,lift=-.3)
    l.hills(SCHNEE,'zucker',[(9.2,-27.4,2.2,.8),(15.8,-21.6,2.2,.8),(16.6,-27.8,2.0,1.0)])
    l.hide(EISBLOCK,12.8,-24.2,SCHNEEKUGEL,color='0.56, 0.78, 0.90',lock=2,turn=-8,room_z=-24.2); l.hide(TASSE,9.4,-22.6,GARTEN,color='0.37, 0.68, 0.43',turn=28,room_z=-24.4); l.knob(16.4,-27.7,.95)
    l.lock(-75.8,3.5,HERZ,STERN); l.key(HERZ,13.2,-27.9,'weit vorn, rechts hinter dem Eisblock')
    l.side(-57.4,-61.6,'0.26, 0.46, 0.44',FLIESE,depth=8); l.hide(ROHR,10.0,-59.6,color='0.26, 0.42, 0.56'); l.put('Dose',13.2,-60.4,1.6,1.0,1.6,'0.36, 0.5, 0.62',METALL); l.put('Dose',13.2,-60.4,1.2,1.0,1.2,'0.62, 0.36, 0.24',METALL,up=1.0); l.knob(13.2,-60.4,2.0)
    l.key(STERN,11.8,-61.0,'vor den Tomaten rechts, zwischen Rohr und Dosen')
    l.write()
def eisschale():
    l=L('eisschale','10  Die Eiswürfelschale',**COLD).fridge(); l.hold=8
    l.at0=(0,5,0)
    l.weg(-20.5,'seite',s=-1,dh=-5,S=24,irr=6,was='turm',blick='Von unten steigt Dampf auf.',rat='Links die Stufen hinunter ans Tauwasser.')
    l.weg(-48.3,'seite',s=1,dh=5,via='aufzug',S=24,blick='Oben heult der Wind.',rat='Stellt euch beide auf die Waagschale rechts, sie trägt euch hinauf.')
    l.weg(-79.4,'kehre',s=1,R=14,dh=-3,blick='Hier geht es um die Ecke.',rat='Rechts herum und zurück nach vorn, dann hinunter.')
    l.ground=METALL; l.tone='0.21, 0.339, 0.42'
    l.floor(2,-30,0); l.riddle('path','Gleichschritt',-20,12.5)
    l.pool('Tauwasser',-30,-39,0); l.hot('Abtauplatte',-39,-48,0)
    l.floor(-48,-88,0); l.wind('Wind',-59,14); l.riddle('slide','Gleitblock',-79,11,least=5)
    l.cp(0,0); l.cp(0,-23); l.cp(0,-50); l.cp(0,-67.2); l.goal=(0,-85)
    deco(l,'Milch1',MILK,-11.5,0,-6,2.8,10); deco(l,'Flasche1',BOTTLE,-11.2,0,-22,2.8,0,'0.79, 0.5, 0.23'); deco(l,'Wuerfel',CUBES,9.6,-1,-34,2.4); deco(l,'Eier',EGGS,-12,2,-44,1.7,90); deco(l,'Milch2',MILK,-11.5,0,-62,2.8,-20); deco(l,'Gitter',RACK,-13,9,-54,2.4,90); deco(l,'Flasche2',BOTTLE,-11.2,0,-78,2.6,0,'0.37, 0.68, 0.43')
    l.extra('Schachtel',5.4,-1,2,1,1.6); l.extra('Schachtel',5.4,-2.6,2,2,1.6); l.extra('Untersetzer',-5,-2,2.6,.5,2.6); l.extra('Dose',5.6,-24,1.5,1,1.5); l.extra('Knaecke',-5.4,-24,2.2,.4,2.2)
    l.star(5.4,-2.6,2).star(-5,-2,.5).star(6,-6.2).star(5.6,-24,1).star(-5.4,-24,.4).star(4.6,-34.5).star(-5,-43.5).star(-5.6,-56).star(5.6,-62).star(-5.8,-83)
    l.duck(6.2,-27.4,-40)
    l.side(1.6,-5.6,'0.38, 0.54, 0.66',METALL,lift=.3); l.hills(SCHNEE,'zucker',[(15.4,-.4,2.6,1.2),(9.0,-4.6,2.0,.6)]); l.hide(KARTON,12.4,-2.0,ATELIER,color='0.30, 0.46, 0.74',turn=16,glow=.3,room_z=-2.0); l.toy('pudding',8.9,-.6,look=MARSHMALLOW,color='Color(0.94, 0.72, 0.80, 1)'); l.knob(15.4,-.4,1.15)
    l.key(RAUTE,16.2,-4.9,'gleich am Anfang rechts')
    l.side(-20.6,-29.4,'0.38, 0.54, 0.66',FLIESE,lift=-.3)
    l.hills(SCHNEE,'zucker',[(16.2,-28.4,2.4,1.1),(9.0,-28.2,1.8,.5)])
    l.hide(ROHR,9.6,-22.6,color='0.26, 0.42, 0.56'); l.hide(ROHR,12.4,-24.0,AQUARIUM,color='0.26, 0.42, 0.56',glow=0.0,room_z=-25.4); l.hide(ROHR,15.4,-22.8,color='0.26, 0.42, 0.56'); l.hide(ROHR,9.6,-25.6,color='0.26, 0.42, 0.56'); l.hide(ROHR,15.4,-25.9,KABINETT,color='0.26, 0.42, 0.56',glow=0.0,room_z=-25.0); l.knob(12.6,-28.2)
    l.lock(-66.7,1.2,MOND); l.key(MOND,12.5,-26.3,'vor dem Tauwasser rechts, zwischen den Rohren'); l.chest(RAUTE,12.4,-21.6)
    l.write()
def eisfach():
    l=L('eisfach','Der Frostbart',width=12,wall=False,**dict(COLD,song='boss')); l.cold=True
    l.weg(-27.6,'seite',s=1,S=19,dh=1.8,blick='Er gleitet davon! Rechts hinauf.',rat='Rechts die Stufen hinauf, hinter ihm her.')
    l.weg(-51,'seite',s=-1,S=19,dh=1.8,blick='Er gleitet weiter! Links hinauf.',rat='Links die Stufen hinauf, hinter ihm her.')
    l.ground=METALL; l.tone='0.22, 0.349, 0.43'; l.script='frostbartkampf'
    l.group('Winds'); l.group('Gates'); l.group('Floes')
    l.floor(2,-31,0); l.wind('Wind1',-7.5,9,3.2,0,'World/Winds'); l.thing('Eiswand',4,0,0,-14.2,12,3,.6); l.wind('Wind2',-19.6,8.6,3.2,1.2,'World/Winds')
    [l.block(f'Schiene{i}',-13,-2.4,(a+b)/2,13,1,a-b,DEEP) for i,(a,b) in enumerate(((3,-26.8),(-28.8,-50.4),(-52.2,-70)))]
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
if __name__=='__main__':
    BUTTONS=[]
    for f in (zuckerdose,glas,butterdose,popcorn,vorratsschrank,herdkante,toaster,tuerfach,gemuesefach,eisschale,eisfach): f(); BUTTONS.append(L.last.knobs)
    p=Path('game/scripts/world/game.gd'); t=p.read_text(encoding='utf-8'); a=t.index('const BUTTONS'); e=t.index('\n',a)
    p.write_text(t[:a]+f'const BUTTONS: Array[int] = {BUTTONS}'+t[e:],encoding='utf-8',newline='\n'); print(BUTTONS,sum(BUTTONS))
