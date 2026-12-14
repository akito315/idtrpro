"""Bake contact-corrected actions from our clips and CC0 Quaternius samples in Blender.
Coordinates follow the exported humanoid (+Y up, -Z forward)."""
import math,json
from pathlib import Path
from copy import deepcopy
from mathutils import Euler,Quaternion,Vector
from math import pi,sin,cos,sqrt,atan2
UP=Vector((0,1,0))
DOWN=-UP
X=Vector((1,0,0))
Z=Vector((0,0,1))
def rot(v):return Euler(v,'YXZ').to_quaternion()
def angles(q):return list(q.normalized().to_euler('YXZ'))
def ease(x):
    x=max(0,min(1,x))
    return x*x*(3-2*x)
def turn(q,r,k):return angles(rot(q).slerp(rot(r),k))

def retarget(row,points,mode):
    # World directions remove roll and rig-specific bone-axis differences.
    # The reference faces +Z. Rotate it 180 degrees before fitting.
    p={k:Vector((-x,y,-z)) for k,(x,y,z) in points.items()}
    out=deepcopy(row)
    upright=mode not in ('stroke',)
    forward=(p['upper_arm.R']-p['upper_arm.L']).normalized()
    h=p['thigh.R']-p['thigh.L']
    yaw=atan2(-h.z,h.x)
    swivel=atan2(-forward.z,forward.x)
    lean=(p['neck']-p['hips']).normalized()
    hip=Quaternion(UP,yaw*.64) if upright else Quaternion(X,-1.48)
    chest=Quaternion(UP,swivel*.83)
    chest=(chest@UP).rotation_difference(lean)@chest
    out[1]=angles(hip)
    out[2]=angles(hip.inverted()@chest)
    out[3]=angles(chest.inverted()@Quaternion(UP,swivel*.26)) if upright else [.99,0.,0.]
    out[0]=min(.035,p['hips'].y-.916)
    if mode=='tread':out[0]=-.012+.42*(p['hips'].y-.916)
    for side,letter in enumerate(['.L','.R']):
        s=side*2-1
        for start,chain,base,rest in [
          (6,['upper_arm','forearm','hand','f_middle.01'],chest,[(s*.061,-.301,0),(s*.006,-.231,0),(0,-.075,0)]),
          (12,['thigh','shin','foot','toe'],hip,[(s*.037,-.415,0),(s*.026,-.415,0),(0,-.08,-.159)])]:
            parent=base
            for j in range(3):
                direction=(p[chain[j+1]+letter]-p[chain[j]+letter]).normalized()
                local=Vector(rest[j]).rotation_difference(parent.inverted()@direction)
                out[start+3*side+j]=angles(local)
                parent=parent@local
    return out

def gait(row,ref,phase):
    # Keep the tourist's upper body performance. Resolve the cropped feet
    # using a two-link solve with an arc from toe-off to heel strike.
    r=deepcopy(row)
    for j in (1,2,3,*range(6,12)):
        r[j]=turn(row[j],ref[j],.65 if j>=6 else .41)
    hip=rot(r[1])
    r[0]=-.0065-.061*cos(phase*2*pi)**2
    supports=[]
    for i in range(2):
        sign=i*2-1
        t=(phase+i*.5)%1.
        sign_r=sign*.091
        if t<=.5:
            z=1.32*(t-.25)
            lift=0
            pitch=.13*(1-ease(t/.094))-.29*ease((t-.39)/.11)
            lock=.72+.28*ease(min(t,.5-t)/.065)
        else:
            f=(t-.5)*2
            z=.33+.66*f-1.32*ease(f)
            lift=.034*sin(pi*f)**2+.023*sin(pi*f)
            pitch=-.29+.42*ease(f)-.33*sin(pi*f)**2
            lock=.72*(1-ease(min(f,1-f)/.135))
        supports.append(round(lock,5))
        # Keep heel and toe on opposite sides of the ankle throughout pitch.
        height=.1095*cos(pitch)+max(.074*sin(pitch),-.155*sin(pitch))+lift
        root=Vector((0,r[0],0))+hip@Vector((sign*.081,.939,0))
        line=Vector((sign_r,height,z))-root
        first=Vector((sign*.037,-.415,0))
        second=Vector((sign*.026,-.415,0))
        length=min(first.length+second.length-.0006,line.length)
        direction=line.normalized()
        pole=Vector((sign*.075,0,-1))
        pole=(pole-direction*pole.dot(direction)).normalized()
        step=(first.length_squared-second.length_squared+length*length)/(2*length)
        mid=direction*step+pole*sqrt(max(0.,first.length_squared-step*step))
        thigh=first.rotation_difference(hip.inverted()@mid)
        shin=second.rotation_difference((hip@thigh).inverted()@(direction*length-mid))
        shoe=(hip@thigh@shin).inverted()@Quaternion(UP,-sign*.058)@Quaternion(X,pitch)
        r[12+3*i:15+3*i]=[angles(q) for q in (thigh,shin,shoe)]
    return r,supports

def bake(clips,contacts):
    samples=json.loads((Path(__file__).parent/'data/ual.json').read_text())
    def reference(src,mode,base):
        return [retarget(row,frame,mode) for row,frame in zip(clips[base],samples[src+'_Rig']['rows'])]
    for key,src,base in [
      ('tread','Swim_Idle_Loop','idle'),('stroke','Swim_Fwd_Loop','swim'),
      ('drive','Driving_Loop','seat'),('board','Sitting_Enter','seat'),
      ('alight','Sitting_Exit','seat'),('passenger','Sitting_Idle_Loop','seat'),
      ('chat','Idle_Talking_Loop','idle'),('carry','PickUp_Table','serve'),
      ('repair','Fixing_Kneeling','idle'),('formal','Walk_Formal_Loop','walk'),
      ('step','Walk_Loop','walk'),('reaction','Hit_Chest','shield'),
      ('dance_break','Dance_Loop','dance')]:
        clips[key]=reference(src,key,base)
        if 'Loop' in src:clips[key][-1]=deepcopy(clips[key][0])
    # Reference for the wide recovery arc, using the player's original shoulder
    # rotation and kick timing from swin.mp4 through the rest of the cycle.
    for frame,wide in zip(clips['swim'],clips['stroke']):
        for j in range(6,18):
            frame[j]=turn(frame[j],wide[j],.29 if j<12 else .13)
    clips['swim'][-1]=deepcopy(clips['swim'][0])
    for name in [n for n in clips if n=='walk' or n.startswith('walk_')]:
        style='formal' if name in ('walk_1','walk_23','walk_27') else 'step'
        original=clips[name]
        # Match the phase of maximum left foot reach to the heel strike.
        def span(f):
            def ankle(i):
                q=rot(f[12+i*3])
                return (q@DOWN+q@rot(f[13+i*3])@DOWN).z
            return ankle(1)-ankle(0)
        shift=max(range(47),key=lambda j:span(original[j]))
        rows=[];curve=[]
        for i in range(48):
            r,w=gait(original[(shift+i)%47],clips[style][i],i/47)
            rows.append(r);curve.append(w)
        clips[name]=rows;contacts[name]=curve
    # Per-job arm swing with the same ground-constrained lower body.
    for role in [10,11,18,19,25,26]:
        name='walk_'+str(role)
        clips[name]=deepcopy(clips['walk'])
        for r,formal in zip(clips[name],clips['formal']):
            for j in range(6,12):r[j]=turn(r[j],formal[j],.38+.07*(role%5))
        contacts[name]=contacts['walk']
    # Rise from a low river step, leading on the right knee. Recover the
    # supporting arm before straightening rather than replaying a long fall.
    clips['bank']=[]
    for i in range(48):
        t=i/47
        f=deepcopy(clips['idle'][i])
        pull=1-ease((t-.04)/.87)
        f[0]-=.32*pull
        f[2]=[-.58*pull, .13*pull,-.08*pull]
        f[3]=[.36*pull,0.,0.]
        for j in range(2):
            w=1-ease((t-.17*j)/(.83-.08*j))
            f[6+j*3]=turn(f[6+j*3],[1.02,0.,(-1 if j==0 else 1)*.14],w)
            f[7+j*3]=turn(f[7+j*3],[.8,0.,0.],w)
            f[12+j*3]=turn(f[12+j*3],[.48+.77*j,0.,0.],pull)
            f[13+j*3]=turn(f[13+j*3],[-1.55,0.,0.],pull)
            f[14+j*3]=turn(f[14+j*3],[.51-.23*j,0.,0.],pull)
        clips['bank'].append(f)
    for key in ('step','formal','stroke'):del clips[key]
