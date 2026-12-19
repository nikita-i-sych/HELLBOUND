"""Blender 5.3. Rebuild the costume and the modular kit in isolation."""
import bpy, math, random, sys
import numpy as np
from pathlib import Path
from math import sin, cos, pi, tau
from mathutils import Vector as V
src=Path(__file__).resolve().parent
forge=src.parent
out=forge.parent/'game'/'models'
# Share the project's low-level loft, UV, garment and binding tools without
# invoking the original batch exporter or writing to the campaign directories.
def library(name,start,end):
    s=(forge/name).read_text(encoding="utf-8-sig")
    exec(compile(s[s.index(start):s.index(end)],name,'exec'),globals())
library('sculpt.py','steel,edge,black','palette=')
library('sculpt.py','def xyz','def export')
library('companions.py',"B='Spine'",'def oracle')
random.seed(184)
np.random.seed(98)
def shader(name,tex=None):
    m=bpy.data.materials.new(name)
    m.use_nodes=True
    if tex:
        tree=m.node_tree
        bs=next(n for n in tree.nodes if n.type=='BSDF_PRINCIPLED')
        t=tree.nodes.new('ShaderNodeTexImage'); t.image=tex
        tree.links.new(t.outputs['Color'],bs.inputs['Base Color'])
    return m

# Pigment bands, stitched piping, interrupted drybrush strokes, worn highlights.
def coat(col,id):
    y,x=np.mgrid[0:256,0:256]
    c=np.array(list(bytes.fromhex(col)))/255.
    metal=id in (0,1,6,7)
    a=x+y*(.69 if metal else .13)+4*np.sin(y/38)
    p=.83+.21*np.sin(a/22)+.1*np.cos(a/6.7)
    p+=.3*(np.sin(a/22)>.84)-.21*(np.cos(a/11)<-.77)
    for i in range(324):
        cx,cy=np.random.randint(-20,276,2)
        r=np.random.uniform(3,59)
        h=np.random.uniform(.4,6)
        dx=x-cx+(y-cy)*(.79 if metal else -.19)
        colr=np.random.choice([-.44,-.13,.14,.33,.2])*(.7+1/h)
        p+=(abs(dx)/h+abs(y-cy)/r<1)*colr
    p*=.63+.37*np.sin(y/256*pi)**.42
    p+=.33*((y<17)|(y>239))-.37*((y<12)|(y>244))
    v=c*p[:,:,None]
    if id in (12,13):
        diamonds=np.abs((x%32)-16)*1.3+np.abs(y-31)
        stripes=((y>19)&(y<23))|((y>229)&(y<234))|((diamonds<10)&(diamonds>5))
        v[stripes]=[.99,.64,.27]
        arch=abs((x%64)-32)*1.42+abs(y-107)
        v[(arch>44)&(arch<49)]*=[.48,.33,.41]
        v[(arch>42)&(arch<44)]*=[1.54,1.63,1.05]
        v[(arch<17)&(abs((x%64)-32)<4)]=[.98,.59,.19]
    return np.clip(v,.01,1)
def costume():
    bpy.ops.wm.open_mainfile(filepath=str(forge/'Oracle.blend'))
    rig=next(o for o in bpy.context.scene.objects if o.type=='ARMATURE')
    for o in list(bpy.context.scene.objects):
        if o.type=='MESH':bpy.data.objects.remove(o,do_unlink=True)
    colors='95829d fcedb0 130d1c 42233c bc2334 714135 ffb64b 65414e e58426 481e30 d46c28 f9ebb1 9935de e9ac48 2f183f fde7fc'.split()
    sw=[coat(v,i) for i,v in enumerate(colors)]
    arr=np.vstack([np.hstack(sw[i:i+4]) for i in range(0,16,4)])
    im=bpy.data.images.new('Vellum',1024,1024,alpha=False)
    im.pixels.foreach_set(np.dstack((arr,np.ones((1024,1024)))).astype('f').flatten())
    im.filepath_raw=str(src/'Vellum.png');im.file_format='PNG';im.save();im.pack()
    reset();torso()
    for k in (-1,1):
        legs(k,False)
        sleeves(k,violet,True)
        ar=limbs(k)[2]
        def tip(p,j,i,a):
            return p+V((.015*k*cos(2*a),.0,.07*sin(a)*k))
        loft(ar,bronze,[(1.502,.355*k,0,.183,.192),(1.54,.355*k,0,.186,.194),(1.708,.337*k,0,.144,.146),(1.83,.41*k,-.05,.023,.041)],12,tip,trim=[0])
        loft(ar,navy,[(1.56,.36*k,0,.182,.197),(1.73,.34*k,0,.142,.133),(1.81,.39*k,-.04,.054,.06)],12,tip)
        loft(ar,bronze,[(1.17,.493*k,.079,.161,.204),(1.235,.49*k,.06,.154,.193)],12,tip)
        for i in range(3):
            shaft(ar,edge,(.38*k,-.13+i*.08,1.7),((.58-.055*i)*k,-.2+i*.11,1.9-.037*i),.087,.002,5)
    def flare(p,j,i,a):
        r=.034*cos(9*a+.64*j)
        return p+V((sin(a)*r,cos(a)*r, (.08*cos(a*5)+.19*max(0,cos(a))) if j<2 else 0))
    loft(P,violet,[(.10,0,-.07,.59,.471),(.19,0,-.07,.55,.457),(.75,0,-.025,.32,.284),(1.16,0,0,.224,.172),(1.35,0,0,.216,.159)],36,flare,trim=[0])
    loft(B,navy,[(1.12,0,0,.193,.162),(1.58,0,0,.277,.206),(1.73,0,0,.253,.164)],16,pleats)
    for k in (-1,1):
        wrap(B,linen,[(.08*k,.18,1.19),(.072*k,.217,1.39),(.17*k,.19,1.6),(.2*k,.076,1.762)],.047)
        wrap(P,red,[(.29*k,.39,.39),(.21*k,.232,.73),(.136*k,.149,1.21)],.059)
        # Winnowed swallowtail pennons on the animated train.
        cloth('Mantle',violet if k<0 else red,[(.52+.22*k,.59*k,-1.32,.055,.061),(.68+.19*k,.54*k,-1.21,.154,.054),(.79,.42*k,-.97,.176,.071),(1.11,.24*k,-.67,.185,.041),(1.35,.17*k,-.39,.177,.063),(1.74,0,-.146,.21,.062)],12,.154,.028)
    cloth(P,navy,[(.155,0,.479,.054,-.031),(.42,0,.388,.173,-.041),(.744,0,.279,.14,-.024),(1.2,0,.181,.099,-.005)],14,.0,.013)
    wrap(P,bronze,[(0,.499,.208),(0,.412,.402),(0,.31,.752),(0,.21,1.22)],.031)
    sash(red)
    for b,y,z in [(B,.201,1.57),(P,.203,1.18)]:
        shaft(b,bronze,(0,y,z),(0,y+.078,z),.133,.096,4)
        shaft(b,ember,(0,y+.08,z),(0,y+.119,z),.07,.008,4)
    loft(B,red,[(1.55,0,.017,.326,.219),(1.71,0,.012,.327,.258),(1.839,0,0,.211,.174)],18,lambda p,j,i,a:p-V((0,0,.078*cos(a))))
    start=len(vertices);hood()
    for i in range(start,len(vertices)):
        x,y,z=vertices[i];vertices[i]=(1.21*x,1.136*y,1.94+(z-1.94)*1.18-.19*y)
    for k in (-1,1):
        def hem(t):return (k*t[0],.247+abs(t[0])*.27,t[1])
        pts=[(0,2.214),(.151,2.089),(.239,1.908),(.142,1.774),(0,1.699)]
        for a,b in zip(pts,pts[1:]): shaft(H,bronze,hem(a),hem(b),.019,.021)
        # Amber slits sit inside the narrow shadow of the hood opening.
        shaft(H,ember,(k*.026,.248,1.958),(k*.065,.254,1.988),.011,.023,6)
        shaft(H,ember,(k*.065,.254,1.988),(k*.115,.247,2.025),.023,.001,6)
        shaft(H,bronze,(k*.19,.01,2.01),(k*.326,-.039,2.21),.074,.042)
        shaft(H,edge,(k*.326,-.039,2.21),(k*.281,-.166,2.397),.046,.003)
    b='Grip_R'
    shaft(b,ash,(.496,.29,.041),(.559,.239,2.353),.037,.045,10)
    for z in [.02,.78,.91,1.34,1.92,1.99,2.127]:
        shaft(b,bronze,(.492+z*.03,.29-z*.028,z),(.495+z*.03,.29-z*.028,z+.067),.058,.054,9)
    for k in (-1,1):
        path=[(0,2.05,.065),(.17,2.23,.083),(.248,2.44,.061),(.19,2.612,.04),(.133,2.71,.002)]
        for (x,z,r),(x2,z2,r2) in zip(path,path[1:]):
            shaft(b,bronze,(.559+k*x,.235,z),(.559+k*x2,.235,z2),r,r2,7)
        shaft(b,edge,(.559+k*.212,.235,2.39),(.559+k*.387,.235,2.48),.048,.001)
    loft(b,ember,[(2.211,.559,.239,.002,.001),(2.433,.559,.239,.121,.121),(2.742,.559,.239,.001,.001)],6)
    data=bpy.data.meshes.new("Hierophant")
    data.from_pydata(vertices,[],polys);data.update()
    uv=data.uv_layers.new(name="Vellum")
    for i,p in enumerate(coords):uv.data[i].uv=p
    for name in ('Gilt','Silk'):data.materials.append(shader(name,im))
    for j,f in enumerate(data.polygons):f.material_index=types[j]
    obj=bpy.data.objects.new('Hierophant',data)
    bpy.context.collection.objects.link(obj)
    for key,ids in skin.items():obj.vertex_groups.new(name=key).add(ids,1,'REPLACE')
    obj.parent=rig;obj.modifiers.new('Bind','ARMATURE').object=rig
    for n in ('Hem_L','Hem_R','Train','Stole'): obj.vertex_groups.new(name=n)
    def weight(v,old,new,t):
        t=min(1.,max(0.,t))
        if t==0:return
        obj.vertex_groups[old].add([v.index],1-t,'REPLACE')
        obj.vertex_groups[new].add([v.index],t,'REPLACE')
    for v in data.vertices:
        x,y,z=v.co
        group=obj.vertex_groups[v.groups[0].group].name
        if group=='Pelvis' and z<1.09:
            n='Stole' if y<-.22 and abs(x)<.14 else ('Hem_L' if x<0 else 'Hem_R')
            weight(v,group,n,(1.09-z)*1.32)
        if group=='Mantle':weight(v,group,'Train',(1.26-z)*1.48)
        if group.startswith('Arm') and z<1.38:weight(v,group,'Elbow'+group[-2:],(1.38-z)*3.5)
    bpy.ops.object.select_all(action='DESELECT')
    rig.select_set(True);obj.select_set(True)
    bpy.context.view_layer.objects.active=rig
    bpy.context.preferences.filepaths.save_version=0
    bpy.ops.wm.save_as_mainfile(filepath=str(src/'Hierophant.blend'))
    bpy.ops.export_scene.gltf(filepath=str(out/'Hierophant.glb'),export_format='GLB',use_selection=True,export_animations=True,export_animation_mode='ACTIONS',export_frame_range=False,export_force_sampling=True)
    print('Mage',sum(len(p)-2 for p in polys),'triangles',len(rig.pose.bones),'bones')
if 'kit' not in sys.argv:costume()

# Materials share four quadrants of Gouache. UV boundaries are inset to keep
# neighboring quadrants out of mip levels at combat zoom.
stone,brass,relief,paint,iron,blackened,bone,coals,slag,green=range(10)
names='Basalt Brass Relief Oxide Iron Soot Bone Coals Slag Patina'.split()
def face(ids,uv,mat):
    q=[0,1,2,3,1,0,1,1,3,1][mat]
    polys.append(ids);types.append(mat)
    if mat==relief and len(ids)==4:
        u0,u1=uv[0][0],uv[1][0]
        if abs(u1-u0)<.1:
            uv=[((u*4+1e-5)%1 if i in (0,3) else (u*4-1e-5)%1,v) for i,(u,v) in enumerate(uv)]
    coords.extend([((q%2+.012+.976*u)*.5,(1-q//2+.012+.976*v)*.5) for u,v in uv])
def tower(m,*profile,n=32,x=0,y=0):
    loft('M',m,[(z,x,y,r,r) for z,r in profile],n)
def pin(m,a,b,r=.04,s=None,n=7):
    shaft('M',m,a,b,r,s,n)
def ashlar(m,x,y,z,w,d,h,b=.047):
    b=min(w*.21,d*.21,h*.24,b)
    def layer(t,c):
        a=w/2-c; e=d/2-c
        return [(x+u,y+v,z+t) for u,v in [(-a+b,e),(a-b,e),(a,e-b),(a,-e+b),(a-b,-e),(-a+b,-e),(-a,-e+b),(-a,e-b)]]
    first=len(coords)
    shell('M',m,[layer(-h/2,b),layer(b-h/2,0),layer(h/2-b,0),layer(h/2,b)])
    # Give the four broad faces a full painted panel. Bevels keep their own UVs.
    q=[0,1,2,3,1,0,1,1,3,1][m]
    for i in [0,2,4,6]:
        a=first+(8+i)*4
        coords[a:a+4]=[((q%2+.012+.976*u)*.5,(1-q//2+.012+.976*v)*.5) for u,v in [(0,0),(1,0),(1,1),(0,1)]]
def curving(m,points,n=9):
    for (x,y,z,s),(a,b,c,t) in zip(points,points[1:]):pin(m,(x,y,z),(a,b,c),s,t,n)
def demon(x,y,z,s):
    def head(m,profile):loft('M',m,[(z+a*s,x,y+s*b,s*c,s*d) for a,b,c,d in profile],14)
    def line(m,*pts):
        curving(m,[(x+k*a*s,y+b*s,z+c*s,d*s) for a,b,c,d in pts])
    head(iron,[(-.74,.19,.26,.23),(-.42,.22,.38,.32),(.03,.07,.63,.54),(.48,0,.52,.45),(.62,-.09,.21,.23)])
    head(blackened,[(-.58,.41,.18,.1),(-.36,.41,.34,.19),(-.19,.47,.29,.12)])
    for k in (-1,1):
        line(brass,(.37,0,.21,.26),(.76,0,.31,.217),(1.02,-.1,.69,.14),(.97,-.11,1.08,.085),(.77,-.03,1.33,.002))
        line(iron,(.18,.41,.28,.18),(.49,.39,.39,.16),(.57,.33,.72,.07),(.44,.19,.97,.002))
        line(blackened,(.08,.55,.01,.095),(.38,.466,.155,.14))
        line(coals,(.089,.628,-.009,.047),(.39,.577,.176,.015))
        line(brass,(0,.59,.133,.081),(.46,.51,.28,.091),(.74,.32,.38,.006))
        line(iron,(.12,.545,-.21,.12),(.59,.352,-.05,.136),(.73,.256,.11,.004))
        line(bone,(.251,.575,-.158,.085),(.314,.66,-.48,.002))
        line(brass,(.31,.41,-.43,.069),(.427,.53,-.77,.01))
        for t in range(2):
            line(bone,(.04+t*.085,.586,-.204,.044),(.04+t*.085,.628,-.3-.042*t,.003))
    head(brass,[(-.21,.58,.14,.08),(.034,.536,.071,.129),(.54,.426,.027,.02)])
def pillar():
    tower(blackened,(0,1.19),(.097,1.23),(.25,1.09))
    tower(brass,(.104,1.23),(.143,1.23),(.243,1.12),(.26,1))
    tower(paint,(.24,1.046),(.29,1.063),(.82,1.06),(.9,1.01))
    tower(iron,(.819,1.105),(.95,1.104),(1.03,.82))
    tower(brass,(.872,1.136),(.923,1.136),(.971,1.02))
    tower(iron,(.938,.793),(1.23,.466),(1.56,.422),(2.24,.714),(3.25,.78))
    tower(paint,(1.06,.68),(1.24,.411),(1.52,.438),(2.37,.708),(2.95,.772))
    for z,r in [(1.073,.717),(1.28,.512),(1.56,.497),(2.365,.769),(2.57,.82),(3.135,.895),(3.33,.98)]:
        tower(brass,(z-.067,r*.866),(z,r),(z+.066,r*.937))
    tower(relief,(2.415,.77),(3.091,.813),n=48)
    tower(iron,(3.136,.817),(3.337,1),(3.492,.944))
    tower(slag,(3.49,.846),(3.511,.771))
    for i in range(16):
        t=i*tau/16
        def v(r,z):return (r*sin(t),r*cos(t),z)
        pin(brass,v(.47,1.426),v(.736,2.4),.026,.061)
        pin(iron,v(.768,3.32),v(1.007,3.76+.18*(i%2)),.138,.0,5)
        pin(brass,v(1.01,.816),v(1.09,.566),.087,.006,5)
        pin(iron,v(.78,.952),v(.541,1.171),.087,.034)
    for i in range(4):
        t=i*tau/4
        pin(brass,(sin(t)*1.04,cos(t)*1.04,.569),(sin(t)*1.132,cos(t)*1.132,.569),.202,.136,4)
        pin(coals,(sin(t)*1.133,cos(t)*1.133,.569),(sin(t)*1.163,cos(t)*1.163,.569),.094,.019,4)
def altar():
    tower(iron,(0,1.33),(.21,1.28),(.27,1.21),(.31,1.04))
    tower(green,(.26,1.13),(.43,1.08),(1.43,.937),(1.49,1.04))
    tower(relief,(.417,1.09),(1.397,.986),n=48)
    for z,r in [(.214,1.28),(.421,1.117),(1.44,1.09),(1.59,1.13)]:
        tower(brass,(z-.059,r*.94),(z,r),(z+.067,r*.98))
    tower(blackened,(1.461,1.038),(1.61,1.01))
    tower(coals,(1.606,.815),(1.651,.86))
    for i in range(12):
        t=i*tau/12
        def v(r,z):return (r*sin(t),r*cos(t),z)
        pin(iron,v(.935,1.546),v(1.10,1.984),.128,.0)
        x,y,_=v(.706,0);h=random.uniform(1.88,2.32)
        tower(bone,(1.669,.066),(h,.061),n=8,x=x,y=y)
        tower(coals,(h,.003),(h+.084,.052),(h+.231,.001),n=6,x=x,y=y)
    demon(0,-.106,2.376,.865)
def idol():
    ashlar(blackened,0,0,.233,2.22,1.85,.462,.119)
    ashlar(brass,0,0,.478,2.07,1.7,.133)
    tower(iron,(.473,1.02),(1.36,.649),(2.37,.45),(2.81,.911),(3.12,.73),n=10)
    for k in (-1,1):
        for j in range(5):
            curving(iron,[(k*.7,-.21,2.68,.339),(k*1.35,-.517,3.19-.24*j,.26),(k*(1.59+.14*j),-.896,4.93-.69*j,.021)],5)
        curving(brass,[(k*.721,0,2.948,.264),(k*1.09,.417,2.331,.19),(k*.286,.828,2.075,.134)])
        pin(iron,(k*.312,.746,1.978),(k*.213,.988,2.281),.151,.133)
        pin(brass,(k*.411,.14,2.939),(k*.1,.693,2.61),.129,.042)
    demon(0,.19,3.417,.837)
    pin(brass,(0,.938,.624),(0,.938,2.543),.062,.081)
    pin(bone,(0,.938,2.486),(0,.938,2.855),.103,0)

def chapel():
    ashlar(stone,0,0,.7,4.14,.91,6,.138)
    for x in [-1.87,1.87]:
        ashlar(blackened,x,.48,1.03,.557,.713,5.78)
        for z in [0,2.77,3.54]:
            ashlar(iron,x,.55,z,.72,.84,.234)
        pin(brass,(x,.863,0),(x,.863,2.68),.061)
        pin(brass,(x,.829,3.03),(x,.72,4.59),.221,.0)
    for k in (-1,1):
        pin(iron,(1.689*k,.53,1.09),(k*.86,.522,2.78),.17,.109)
        pin(brass,(.88*k,.531,2.766),(0,.53,3.482),.111,.036)
    ashlar(relief,0,.528,.87,3.13,.274,.997)
    ashlar(iron,0,.53,.27,3.64,.681,.314)
    ashlar(iron,0,.33,3.653,4.14,1.417,.356)
def gate():
    for k in (-1,1):
        ashlar(blackened,1.09*k,0,2.2,2.146,.71,4.43)
        ashlar(paint,1.118*k,.392,2.208,1.854,.182,3.915)
        for z in [0.41,1.394,3.27,4.11]:
            pin(iron,(.115*k,.513,z-.24),(2.14*k,.513,z+.218),.12,.154,6)
            pin(brass,(.124*k,.605,z-.195),(2.15*k,.605,z+.276),.028,.051,5)
        for x in [.12,2.049,2.41]:
            ashlar(iron,k*x,.404,2.145,.191 if x<2.2 else .699,.62,4.861)
        pin(coals,(.023*k,.721,.218),(.023*k,.721,4.214),.022)
    demon(0,.71,2.35,.956)
def grate():
    ashlar(blackened,0,0,-.011,2.32,1.861,.043)
    for k in [-1,1]:
        ashlar(brass,k*1.092,0,.043,.1,1.84,.113)
        ashlar(brass,0,.869*k,.043,2.258,.106,.099)
    for i in range(-5,6):ashlar(iron,i*.18,0,.054,.096,1.714,.123)
    for i in range(-2,3):ashlar(iron,0,i*.34,.066,2.19,.079,.084)
def chain():
    for i in range(19):
        h=.391*i
        a=.4+pi/2*i
        line=[(.147*sin(j*tau/12)*sin(a),.147*sin(j*tau/12)*cos(a),h+.264*cos(j*tau/12),.048) for j in range(13)]
        curving(iron,line,6)
def stair():
    for i in range(8):
        t=i*.231
        l=random.uniform(-1.9,-1.34);r=random.uniform(1.37,1.82)
        a=random.uniform(-.6,.6)
        for x,w in [((a+l)/2,a-l),((r+a)/2,r-a)]:
            ashlar(stone,x,-i*.455,t-.113,w-.014,.48,.225)
            ashlar(iron,x,-i*.455+.226,t-.042,w,.083,.086)
def winch():
    for i in range(4):
        r=[.451,.819,.936,1.042][i]
        pin([brass,blackened,iron,brass][i],(0,0,1.33),(0,.95-i*.194,1.33),r,r,28)
    for i in range(16):
        t=tau*i/16
        pin(iron,(sin(t)*.866,.21,1.33+cos(t)*.866),(sin(t)*1.216,.21,1.33+cos(t)*1.216),.172,.163,4)
        pin(brass,(sin(t)*.683,.721,1.33+cos(t)*.683),(sin(t)*.683,.796,1.33+cos(t)*.683),.073,.056,6)
    pin(iron,(0,.936,1.33),(0,1.1,1.33),.314,.217)
def bridge():
    for i in range(11):
        z=i*.52-2.6
        ashlar(stone,0,z,-.288,3.42,.51,.566)
        for k in (-1,1):
            ashlar(iron,1.66*k,z,-.074,.167,.519,.231)
            if i%2==0:
                ashlar(iron,1.668*k,z,.397,.253,.313,.91)
                pin(brass,(1.668*k,z,.871),(1.668*k,z,1.417),.205,.001)
    for k in (-1,1):ashlar(brass,1.668*k,0,.78,.146,5.677,.147)
def abutment():
    # 3.7 m dressed skirt with individual keys, a raised course, and bolt heads.
    ashlar(blackened,0,0,-1.62,3.719,.94,3.01)
    ashlar(stone,0,.54,-1.37,3.68,.22,1.52)
    ashlar(iron,0,.23,-.328,3.715,.93,.414)
    ashlar(brass,0,.48,-.115,3.708,.362,.12)
    for k in (-1,1):
        ashlar(iron,k*1.516,.63,-1.214,.437,.572,2.503)
        ashlar(blackened,k*1.516,.651,-.274,.696,.776,.521)
        pin(brass,(1.516*k,1.031,-.27),(1.516*k,1.131,-.27),.127,.086)
        pin(iron,(1.511*k,.79,-1.757),(.66*k,.77,-.514),.139)
    for j in range(7):
        x=(j-3)*.361
        ashlar(iron,x,.674,-.433,.255,.26,.416 if j%2 else .32)
def footing():
    tower(blackened,(-4.,1.262),(-1.22,1.239),(-.286,1.621),(-.098,1.54),n=18)
    tower(stone,(-.17,1.53),(-.04,1.573),(-.013,1.401),n=18)
    for j in range(9):
        t=tau*j/9
        pin(iron,(1.16*sin(t),1.16*cos(t),-1.83),(1.43*sin(t),1.43*cos(t),-.26),.146,.212,5)
def crag():
    for j in range(12):
        t=tau*j/12
        h=random.uniform(-1.88,1.113)
        r=random.uniform(1,2.92)
        x,y=sin(t)*r,cos(t)*r
        loft('M',blackened if j%3 else stone,[(-4.3,x,y,1.14,1.06),(-1.7,x,y,.96,.96),(h,x+.19,y,.65,.749),(h+.48,x+.16,y+.23,.53,.42)],7,lambda p,k,i,a:p+V((sin(i*18+k)*.24,.15*cos(i),.33*sin(i*2.67))))
    tower(blackened,(-4.,2.),(-1.,1.837),(-.4,.74),n=10)
def kit():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    tex=bpy.data.images.load(str(out.parent/'benchmark'/'Gouache.png'));tex.pack()
    mats=[shader(n,tex) for n in names]
    for j,fn in enumerate([pillar,altar,idol,chapel,gate,grate,chain,stair,winch,bridge,abutment,footing,crag]):
        reset();fn()
        data=bpy.data.meshes.new(fn.__name__)
        data.from_pydata(vertices,[],polys);data.update()
        uv=data.uv_layers.new(name='Atlas')
        for i,p in enumerate(coords):uv.data[i].uv=p
        keys=sorted(set(types))
        for k in keys:data.materials.append(mats[k])
        for i,f in enumerate(data.polygons):f.material_index=keys.index(types[i])
        obj=bpy.data.objects.new(fn.__name__,data)
        bpy.context.collection.objects.link(obj)
        obj.location=((j%5)*6,(j//5)*8,0)
    bpy.context.preferences.filepaths.save_version=0
    bpy.ops.wm.save_as_mainfile(filepath=str(src/'Kiln.blend'))
    bpy.ops.export_scene.gltf(filepath=str(out/'Kiln.glb'),export_format='GLB',export_animations=False)
if 'mage' not in sys.argv:kit()
