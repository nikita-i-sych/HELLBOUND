"""Blender 5, run in background. Author actions on the game skeleton at 60 fps."""
from pathlib import Path
import math,bpy
from math import sin,cos,tau,pi
from mathutils import Quaternion,Euler,Vector
src=Path(__file__).resolve().parent
bpy.ops.wm.open_mainfile(filepath=str(src/'Oracle.blend'))
scene=bpy.context.scene
scene.render.fps=60
rig=next(o for o in scene.objects if o.type=='ARMATURE')
mesh=next(o for o in scene.objects if o.type=='MESH' and o.parent==rig)
rig.animation_data_clear()
for a in list(bpy.data.actions): bpy.data.actions.remove(a)
rig.animation_data_create()
bpy.context.view_layer.objects.active=rig
bpy.ops.object.select_all(action='SELECT')
rig.select_set(True);mesh.select_set(True)
if 'Hem_L' not in rig.data.bones:
    bpy.ops.object.mode_set(mode='EDIT')
    for key,parent,origin in [('Hem_L','Pelvis',(-.13,0,1.12)),('Hem_R','Pelvis',(.13,0,1.12)),('Train','Mantle',(0,.30,.93)),('Stole','Pelvis',(0,-.19,1.15))]:
        bone=rig.data.edit_bones.new(key)
        bone.head=origin;bone.tail=bone.head+Vector((0,0,.14))
        bone.parent=rig.data.edit_bones[parent]
    bpy.ops.object.mode_set(mode='OBJECT')
    for n in ('Hem_L','Hem_R','Train','Stole'): mesh.vertex_groups.new(name=n)
    def transfer(v,a,b,t):
        t=min(1.,max(0.,t))
        if t==0:return
        mesh.vertex_groups[a].add([v.index],1-t,'REPLACE')
        mesh.vertex_groups[b].add([v.index],t,'REPLACE')
    for v in mesh.data.vertices:
        x,y,z=v.co
        group=mesh.vertex_groups[v.groups[0].group].name
        if group=='Pelvis' and z<1.09:
            n='Stole' if y<-.22 and abs(x)<.14 else ('Hem_L' if x<0 else 'Hem_R')
            transfer(v,group,n,(1.09-z)*1.32)
        if group=='Mantle': transfer(v,group,'Train',(1.26-z)*1.48)
        if group.startswith('Arm') and z<1.38: transfer(v,group,'Elbow'+group[-2:],(1.38-z)*3.5)
# Motion is timed in real seconds. Character faces local +Z in the engine.
def ramp(t,l,h):
    t=min(1.,max(0.,(t-l)/(h-l)))
    return t*t*(3.-2*t)
def pulse(t,a,b,c,d):
    return ramp(t,a,b)*(1-ramp(t,c,d))
clips={'Idle':156,'Step':33,'Reverse':33,'Left':33,'Right':33,'Dart':27,'Lash':27,'Focus':43,'Blink':21,'Well':46,'Tempest':56,'Hurt':19,'Dazed':42,'Death':81}
def pose(name,f,frames):
    u=f/frames
    theta=tau*u
    inhale=sin(theta)
    walking=name in ('Step','Reverse','Left','Right')
    bend=.11+.034*inhale; turn=-.19; bank=.03; hips=.04
    lift=-.052+.021*inhale; shift=.0; lunge=0.
    arm=-.32; fore=-.4; flare=.23; left=-.31; elbow=-.24; free=-.18
    tilt=.09+.03*inhale; angle=-.23; crown=0.; chin=-.21; roll=.0
    hem=.055; tail=.12+.05*inhale; sail=.06*sin(theta-.64); flutter=.09*cos(theta)
    stride=.19; walk=0.; kick=0.;side=0.;sink=.0;fall=0.
    if walking:
        swing=sin(theta)
        walk=swing*({'Step':.74,'Reverse':-.74}.get(name,0))
        side=swing*({'Left':-.56,'Right':.56}.get(name,0))
        kick=cos(theta)*(-1 if name in ('Left','Reverse') else 1)
        stride=0.;lift+=.052*abs(swing);shift+=.046*cos(theta)
        bend+=.19 if name=='Step' else -.16 if name=='Reverse' else .03
        turn+=.26*swing;hips-=.22*swing;bank-=.21 if name=='Right' else -.21 if name=='Left' else .0
        arm+=.43*walk;left-=.81*walk;elbow-=.38
        angle-=.21;tilt+=.22*sin(theta-.55)
        tail+=.48;flutter+=.36*sin(theta-1.1);sail+=.16*swing;hem+=.12
    elif name in ('Dart','Lash','Focus','Well','Tempest'):
        strike={'Dart':6,'Lash':6,'Focus':17,'Well':14,'Tempest':19}[name]
        rev=-1 if name=='Lash' else 1
        wind=pulse(f,-1,strike*.52,strike*.63,strike+.6)
        drive=pulse(f,strike*.54,strike+.5,strike+2,frames)
        peak=pulse(f,strike-2,strike+1,strike+2,strike+8)
        whip=pulse(f,strike-1,strike+2,strike+5,frames-1)
        recoil=pulse(f,strike+1,strike+5,strike+6,frames)
        follow=pulse(f,strike+3,strike+9,strike+10,frames+3)
        brace=pulse(f,0,strike*.64,strike+6,frames)
        impact=(drive*.68+peak*.32)
        shift+=rev*(.112*wind-.132*drive+.05*recoil)
        lunge+=-.088*wind+.173*drive-.115*recoil
        turn+=rev*(.67*wind-.89*impact-.24*whip);hips+=rev*(.30*wind-.38*drive)
        bank+=rev*(-.18*wind+.26*impact)
        bend+=-.22*wind+.45*impact-.39*recoil
        sink+=.079*brace+.069*peak;stride+=.27*brace
        left+=-.72*wind+.34*drive-.7*recoil;free-=.46*brace+.46*drive
        arm-=.59*wind+1.32*drive-.35*recoil
        flare+=.84*wind-.11*drive+.25*whip
        fore+=-.62*wind+.27*drive
        tilt+=-.62*wind+.92*drive+.38*whip
        angle+=rev*(-.95*wind+.29*drive+.54*whip)
        sail+=rev*(-.29*wind+.47*whip+.18*follow)
        tail+=.43*whip+.12*brace
        flutter+=.58*follow-.21*whip
        crown+=-.33*wind+.52*whip; hem+=.12*whip
        if name=='Lash':
            angle=-.23+.82*wind+.45*drive-.46*whip
            tilt+=.19*drive
            turn-=.92*drive;hips-=.35*drive
            flare-=.47*drive
        if name=='Focus':
            turn+=.21*wind+.26*drive;shift+=.12*drive
            left-=1.46*drive;elbow-=.51*brace;free+=.79*drive
            tilt=.12+.14*wind+1.37*drive;angle=-.18+.41*wind+.22*drive
            arm-=.62*wind+.29*recoil;fore-=.15*wind
            flare-=.91*wind;chin-=.1*wind;bank-=.18*drive
            lunge-=.12*recoil
        if name=='Well':
            turn-=.37*drive
            angle-=.32*drive;tilt-=.31*whip
            arm-=.98*wind;free-=.32*drive
            tail+=.21*drive;sail+=.37*recoil
            sink+=.146*drive;bank+=.18*drive
        if name=='Tempest':
            shift*=.5; turn*=.47;hips*=.42
            bend=.16+.55*wind-.53*drive
            chin-=.55*drive;bank*=.36
            arm=-.55+.41*wind-2.37*drive
            fore=-.33-.56*wind+.36*drive
            left=-.2-.84*wind-1.96*drive;free=-.25-.83*drive
            angle=-.24-.24*wind+.14*drive;tilt=.21+1.41*wind-.37*drive
            sink=.24*wind-.175*drive+.12*follow;stride=.14
            hem+=.22*drive;tail+=.35*drive
    elif name=='Blink':
        coil=pulse(f,-1,2,3,7);burst=pulse(f,2,7,9,21)
        turn+=.89*coil-.84*burst;hips+=.34*coil-.21*burst
        sink+=.32*coil+.12*burst;bend+=.52*coil+.27*burst
        flare+=.77*burst;arm-=.72*coil;left-=.93*burst;free-=.89*burst
        angle-=.92*coil+.43*burst;tilt+=.91*burst
        tail+=1.02*burst;flutter+=.72*sin(u*pi);sail+=.32*burst
        stride+=.37*burst
    elif name in ('Hurt','Dazed','Death'):
        hit=pulse(f,0,4,5,frames) if name=='Hurt' else .83+.11*inhale
        bend+=(-.45 if name=='Hurt' else .47)*hit
        bank+=.27*hit;turn+=.43*hit;arm+=.25*hit;tilt-=.38*hit
        sink+=.16*hit
        if name=='Death':
            fall=1.38*ramp(f,7,49);sink+=.66*ramp(f,0,43)
            tilt+=1.71*ramp(f,4,42);angle-=.74*ramp(f,23,60)
    p={'Root':(0,0,0),'Pelvis':(fall,hips,0),'Spine':(bend,turn,bank),
       'Head':(chin-.55*bend,-turn*.55,-bank*.66),'Mantle':(tail-bend*.42,-turn*.65,sail),
       'Train':(flutter,-.47*sail,-.35*sail),'Stole':(-hem,0,sail*.66),
       'Arm_R':(arm,0,flare),'Elbow_R':(fore,0,-.17),'Grip_R':(0,0,0),
       'Arm_L':(left,0,free),'Elbow_L':(elbow,0,.24),'Grip_L':(.04,.31,0)}
    for suffix,k in [('_L',-1),('_R',1)]:
        knee=.1+max(0,-k*kick)*.91+max(0,sink)*2.76
        p['Thigh'+suffix]=(k*(stride+walk)-knee*.52,0,k*(.13+side))
        p['Calf'+suffix]=(knee,0,0)
        p['Hem'+suffix]=(-hem+k*.56*(stride+walk)+.067*flutter,0,k*(.075+.74*side)+.17*sail)
    p={n:Euler(v,'ZXY').to_quaternion() for n,v in p.items()}
    # Solve wrist in the full moving shoulder frame. The staff lags the hand.
    parent=p['Pelvis']@p['Spine']@p['Arm_R']@p['Elbow_R']
    p['Grip_R']=parent.inverted()@Euler((tilt,crown,angle),'ZXY').to_quaternion()
    return p,(shift,lift-sink,lunge)
for name,length in clips.items():
    action=bpy.data.actions.new(name);action.use_fake_user=True
    rig.animation_data.action=action
    prev={}
    for f in range(length+1):
        scene.frame_set(f)
        poses,offset=pose(name,f,length)
        for key,q in poses.items():
            b=rig.pose.bones[key]
            if key in prev and prev[key].dot(q)<0:q.negate()
            prev[key]=q;b.rotation_mode='QUATERNION';b.rotation_quaternion=q
            b.keyframe_insert(data_path='rotation_quaternion',frame=f,group=key)
            if key=='Pelvis':
                b.location=offset;b.keyframe_insert(data_path='location',frame=f,group=key)
    rig.animation_data.action=None
rig.animation_data.action=bpy.data.actions['Idle']
scene.frame_start=0;scene.frame_end=156;scene.frame_set(0)
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(src/'Oracle.blend'))
bpy.ops.export_scene.gltf(filepath=str(src.parent/'game'/'models'/'Oracle.glb'),export_format='GLB',use_selection=True,export_animations=True,export_animation_mode='ACTIONS',export_frame_range=False,export_force_sampling=True)
print('Oracle',len(clips),'clips',len(rig.pose.bones),'bones')
