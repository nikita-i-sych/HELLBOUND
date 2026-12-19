"""Author combat clips on the actual Warden armature. Use Blender in background mode."""
import bpy,math
from math import sin,cos,pi,tau
from mathutils import Euler,Quaternion,Vector
from pathlib import Path
src=Path(__file__).resolve().parent
bpy.ops.wm.open_mainfile(filepath=str(src/'Warden.blend'))
scene=bpy.context.scene
scene.render.fps=30
rig=next(o for o in scene.objects if o.type=='ARMATURE')
rig.animation_data_clear()
for a in list(bpy.data.actions): bpy.data.actions.remove(a)
rig.animation_data_create()
bpy.context.view_layer.objects.active=rig
bpy.ops.object.select_all(action='SELECT')
# timing, stance and weapon follow-through are sampled together, exported at 30 Hz
durations={'Idle':90,'Walk':28,'Run':20,'StartRun':8,'Brake':10,'Pivot':9,
 'Cut':16,'Backhand':16,'Cleave':20,'Gather':33,'Crush':23,'Recover':8,'Ram':10,
 'Quake':25,'Oath':23,'Hurt':10,'Dazed':22,'Death':38}
def ramp(t,a,b):
    v=max(0,min(1,(t-a)/(b-a)))
    return v*v*(3-2*v)
def curve(t,*keys):
    for (a,x),(b,y) in zip(keys,keys[1:]):
        if t<=b: return x+(y-x)*ramp(t,a,b)
    return keys[-1][1]
def sample(name,t):
    wave=sin(t*tau); breath=.024*wave
    # Positive x tips the torso forward. Negative x raises the sword arm.
    bent=.075+breath; twist=-.17; roll=0; hips=0; crouch=.016; step=.14
    arm=-.13; fore=-.09; wrist=-1.38; pitch=.025; out=-.07; free=.13
    back=.055; tail=.24; stride=0; kick=0; lift=0; lean=0; sink=0
    if name in ('Walk','Run','StartRun','Brake'):
        power={'Walk':.55,'Run':1,'StartRun':ramp(t,0,.7),'Brake':1-ramp(t,.1,.91)}[name]
        stride=power*wave*.67
        kick=power*cos(t*tau)
        lift=.081*power*abs(wave)
        step=.14*(1-power)
        twist+=stride*.37
        hips=-stride*.18
        arm+=.43*stride
        free-=stride*.84
        fore-=power*.16
        wrist+=.38*power-.2*stride
        pitch+=.19*stride
        back+=power*(.52+.08*cos(t*4*pi)); tail+=.15*wave
        bent+=.235*power
        if name=='StartRun': bent+=.21*sin(pi*t); crouch+=.085*sin(pi*t)
        if name=='Brake': bent-=.37*sin(pi*t); crouch+=.13*sin(pi*t)
    elif name=='Pivot':
        twist-=.49*sin(pi*t); hips+=.29*sin(pi*t); back+=.27*sin(pi*t)
        roll=.13*wave; arm-=.23*sin(pi*t); step+=.19*sin(pi*t); tail+=.4*sin(pi*t)
    elif name in ('Cut','Backhand','Cleave','Crush','Quake'):
        reverse=name=='Backhand'
        overhead=name in ('Cleave','Crush','Quake')
        heavy=name in ('Crush','Quake')
        contact={'Cut':.27,'Backhand':.27,'Cleave':.36,'Crush':.27,'Quake':.39}[name]
        wind=curve(t,(0,1 if name=='Crush' else 0),(contact*.54,1),(contact+.01,0))
        swing=ramp(t,contact*.42,contact+.13)
        brace=ramp(t,.02,contact*.85)*(1-ramp(t,.51,.98))
        follow=swing*(1-ramp(t,.56,1))
        impact=ramp(t,contact-.07,contact+.085)*(1-ramp(t,.46,.91))
        sign=-1 if reverse else 1
        hips=sign*(-.32*wind+.51*follow)
        twist+=sign*(-.64*wind+.8*follow)
        roll=sign*(.12*wind-.21*impact)
        bent-=.13*wind; bent+=impact*(.77 if heavy else .45 if overhead else .26)
        step+=sign*(.21*brace+.11*follow)
        crouch+=.035*wind+impact*(.26 if heavy else .13)
        arm-=wind*(2.14 if overhead else .76)+follow*(.48 if overhead else 1.01)
        out-=.43*wind+.23*follow
        fore-=.55*wind+.2*follow
        free-=wind*(1.71 if overhead else .48)+.45*follow
        if overhead:
            wrist+=1.94*wind+1.81*follow
            pitch+=1.65*wind+.46*follow-.34*impact
            out+=.81*wind
        else:
            wrist+=((2.61 if reverse else -.21)*wind+(.22 if reverse else 2.64)*follow)
            pitch+=.45*wind+.4*follow
        back+=.48*follow; tail+=sign*(.56*follow-.28*wind)
    elif name=='Gather':
        f=ramp(t,0,.81); arm-=2.14*f; free-=1.71*f; fore-=.55*f
        out+=.38*f; wrist+=1.94*f; pitch+=1.65*f
        twist-=.64*f; hips-=.32*f; bent-=.13*f; step+=.16*f
        crouch+=.062*f; back+=.29*f
    elif name=='Recover':
        f=1-ramp(t,0,1); bent+=.25*f; arm-=.41*f; wrist+=.53*f; crouch+=.07*f
    elif name=='Ram':
        f=sin(pi*(.17+.77*t)); crouch+=.22*f; bent+=.78*f; twist+=.6*f
        roll=.29*f; stride=.51*f; free-=1.48*f; arm+=.48*f; wrist-=.38*f; back+=.53*f
    elif name=='Oath':
        f=ramp(t,.12,.43)*(1-ramp(t,.63,1))
        bent-=.24*f; crouch+=.21*max(0,sin(t*pi*3.1))*(1-f)
        arm-=2.05*f; out+=.45*f; fore-=.31*f; wrist+=1.95*f; pitch+=1.8*f; free-=.96*f; tail+=.25*wave
    elif name in ('Hurt','Dazed'):
        f=sin(t**.66*pi) if name=='Hurt' else .7+.16*wave
        bent+=(-.58 if name=='Hurt' else .59)*f
        twist-=.34*f; roll=.19*f; crouch+=.13*f; free+=.26*f
    elif name=='Death':
        f=ramp(t,.09,.66); crouch+=.38*ramp(t,0,.4)*(1-f)
        lean=-1.51*f-.12*sin(pi*ramp(t,.64,.78))
        sink=.81*f
        free+=.4*f; arm+=.21*f; out-=.56*f; back-=.4*f; roll+=.19*f
    poses={'Root':(0,0,0),'Pelvis':(lean,hips,0),'Spine':(bent,twist,roll),
        'Head':(-.21-bent*.61,-twist*.55,-roll*.49),'Mantle':(back-bent*.55,-.56*twist+.052*wave,tail),
        'Arm_L':(arm,0,out),'Arm_R':(free,0,.12-.27*max(0,-free)),
        'Elbow_L':(fore,0,.04),'Elbow_R':(-.22-.17*abs(free),0,-.17),
        'Grip_L':(pitch,wrist,.04),'Grip_R':(0,0,0)}
    for side,k in [('_L',-1),('_R',1)]:
        bend=max(0,k*kick)*.96+crouch*2.7
        poses['Thigh'+side]=(k*(step+stride)-bend*.55,0,.105*k)
        poses['Calf'+side]=(bend+.06,0,0)
    if name in ('Cut','Backhand','Cleave','Crush','Quake','Gather'):
        parent=Quaternion()
        for bone in ('Pelvis','Spine','Arm_L','Elbow_L'):
            parent @= Euler(poses[bone],'ZXY').to_quaternion()
        w=Euler(poses['Grip_L'],'ZXY').to_quaternion()
        if name=='Gather':
            theta,elev,weight=.28,1.34,ramp(t,.1,.76)
        else:
            theta=.28 if overhead else curve(t,(0,-1.62*sign),(contact-.13,-1.64*sign),(contact,.22),(contact+.19,1.67*sign))
            elev=curve(t,(0,1.34),(contact-.14,1.34),(contact,-.44),(contact+.12,-.79)) if overhead else .1-.26*swing
            weight=(1 if name=='Crush' else ramp(t,0,.135))*(1-ramp(t,.54,1))
        target=Vector((sin(theta)*cos(elev),sin(elev),cos(theta)*cos(elev)))
        blade=parent @ w @ Vector((-.61,-.499,.71)).normalized()
        adjust=parent.inverted() @ blade.rotation_difference(target) @ parent @ w
        poses['Grip_L']=tuple(w.slerp(adjust,weight).to_euler('ZXY'))
    return poses,(0,lift-crouch-sink,0)
for name,length in durations.items():
    action=bpy.data.actions.new(name)
    rig.animation_data.action=action
    action.use_fake_user=True
    prev={}
    for frame in range(length+1):
        scene.frame_set(frame)
        poses,offset=sample(name,frame/length)
        for key,angles in poses.items():
            b=rig.pose.bones[key]
            b.rotation_mode='QUATERNION'
            q=Euler(angles,'ZXY').to_quaternion()
            if key in prev and prev[key].dot(q)<0: q.negate()
            prev[key]=q
            b.rotation_quaternion=q
            b.keyframe_insert(data_path='rotation_quaternion',frame=frame,group=key)
            if key=='Pelvis':
                b.location=offset
                b.keyframe_insert(data_path='location',frame=frame,group=key)
    rig.animation_data.action=None
rig.animation_data.action=bpy.data.actions['Idle']
scene.frame_start=0;scene.frame_end=90;scene.frame_set(0)
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(src/'Warden.blend'))
bpy.ops.export_scene.gltf(filepath=str(src.parent/'game'/'models'/'Warden.glb'),export_format='GLB',use_selection=True,export_animations=True,export_animation_mode='ACTIONS',export_frame_range=False,export_force_sampling=True)
print("Warden actions",len(durations))
