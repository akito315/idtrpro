"""Joint-space fitting in Blender. Y up, -Z forward. No video or marker tracks exported."""
import json,math
import numpy as np
from mathutils import Quaternion, Vector, Euler
from copy import deepcopy

ROLES={'nimAg':('walk',1),'MkSIS':('walk',2),'vzlnL':('run',3),'sORyo':('swim',3),
       'wVPor':('jump',4),'FKrSK':('fall',6),'XcYbi':('walk',23),'Fkxdf':('fall',23),
       'XWzpv':('walk',27),'fnR1K':('run',27),'O1LGk':('swim',25),'tUkgf':('run',26),
       'unD3A':('jump',26),'O5aSz':('spar',24),'eXpJz':('counter',5)}
def fit(clips,path):
    authored=deepcopy(clips)
    tracks=json.loads(path.read_text())
    for source,track in tracks.items():
        kind,role=ROLES.get(source,('spar' if source=='fight' else source,0))
        name=f'{kind}_{role}' if role else kind
        frames=track['frames']
        ids=[i for i,x in enumerate(frames) if x]
        if len(ids)<10:raise ValueError(source)
        raw=np.array([frames[i] for i in ids])
        data=np.array([np.interp(np.arange(len(frames)),ids,c) for c in raw.reshape(len(ids),-1).T]).T.reshape(-1,33,5)
        pad=np.pad(data,((2,2),(0,0),(0,0)),mode='edge')
        data=sum(k*pad[i:i+len(data)] for i,k in enumerate([1,4,6,4,1]))/16
        across=(data[:,12,:3]-data[:,11,:3]).mean(0)
        align=Quaternion((0,1,0),math.atan2(across[2],across[0]))
        data[:,:,:3]=data[:,:,:3]@np.array(align.to_matrix()).T
        a,b=0,len(data)-1
        cycle=kind in ('walk','run','swim')
        if cycle:
            # Match two strides by ankle position, shoulder swing and ankle velocity.
            j=15 if kind=='swim' else 27
            feature=data[:,[j,j+1,13,14],:3].reshape(len(data),-1)
            signal=feature[:,5]-feature[:,2]
            lo,hi={'run':(12,22),'walk':(19,37),'swim':(22,49)}[kind]
            def score(pair):
                start,end=pair
                return np.linalg.norm(feature[start-1:start+2]-feature[end-1:end+2])*.34-(np.ptp(signal[start:end])*.44+signal[(start+(end-start)//4)]*.44)
            a,b=min(((i,i+k) for k in range(lo,hi) for i in range(15,len(data)-k-2)),key=score)
            if source=='walk':
                # The traveller moves towards camera. Past frame 65 the soles
                # leave the image. Retain a full stride with visible landmarks.
                a,b=32,60
        elif source=='jump':a,b=47,132
        elif source=='fall':a,b=61,119
        elif kind in ('spar','counter'):a,b=16,min(b,82)
        print('Fit',name,source,a,b,flush=True)
        poses=[]
        level=np.median(data[a:b,23:25,4])
        for f,t in enumerate(np.linspace(a,b,48)):
            k=int(t);m=data[k]*(1-t+k)+data[min(k+1,b)]*(t-k)
            pos=[Vector(p[:3]) for p in m]
            row=deepcopy(authored[kind][f])
            def adjust(idx,target,amount):
                prior=Euler(row[idx],'YXZ').to_quaternion()
                out=prior.slerp(target,min(1,max(0,float(amount))))
                row[idx]=list(out.to_euler('YXZ'))
                return out
            hips=pos[24]-pos[23]
            right=pos[12]-pos[11]
            up=(pos[11]+pos[12]-pos[23]-pos[24])*.5
            yaw=lambda v:max(-.55,min(.55,math.atan2(-v.z,v.x)))
            prone=kind in ('fall','swim')
            hip=adjust(1,Quaternion((0,1,0),yaw(hips)),0 if prone else .46)
            torso=Vector((0,1,0)).rotation_difference(up.normalized()) @ Quaternion((0,1,0),yaw(right))
            chest=hip @ adjust(2,hip.inverted()@torso,.18 if prone else .72)
            head=pos[0]-(pos[7]+pos[8])*.5
            adjust(3,chest.inverted()@Vector((0,0,-1)).rotation_difference(head.normalized()),.08 if prone else .36)
            if not prone:
                row[0]+=float(np.clip((level-m[23:25,4].mean())*1.65,-.065,.04))*(.32 if kind=='jump' else .55)
            for side in range(2):
                s=2*side-1
                for arm,start,index,parent in [(True,11,6,chest),(False,23,12,hip)]:
                    for joint in range(3):
                        j=start+side+joint*2
                        dest=j+2 if joint<2 else (19 if arm else 31)+side
                        axis=parent.inverted()@(pos[dest]-pos[j])
                        rest=Vector(((.18 if arm else .08)*s if joint==0 else .0,-1,0))
                        if not arm and joint==2:rest=Vector((0,-.27,-1))
                        turn=rest.rotation_difference(axis)
                        amount=.83 if arm else .68
                        if joint==2:amount*=.46
                        if prone:amount*=.61
                        if kind in ('eat','smoke'):amount*=.71 if arm else .24
                        confidence=min(m[j,3],m[dest,3])
                        parent=parent@adjust(index+3*side+joint,turn,amount*confidence)
            poses.append(row)
        if cycle or kind in ('counter','spar','eat','smoke'):
            for i in range(6):
                end=poses[47-i];start=poses[i];w=(1-i/6)**2*.5
                mean=(end[0]+start[0])*.5
                end[0]+=2*w*(mean-end[0]);start[0]+=2*w*(mean-start[0])
                for j in range(1,len(end)):
                    q=Euler(end[j],'YXZ').to_quaternion();r=Euler(start[j],'YXZ').to_quaternion()
                    end[j]=list(q.slerp(r,w).to_euler('YXZ'))
                    start[j]=list(r.slerp(q,w).to_euler('YXZ'))
        clips[name]=poses
    if not {'walk','run','jump','fall','fight','eat','smoke','swim'}<=tracks.keys():raise ValueError('Missing protagonist capture')

def plant(clips):
    """Calculate a continuous heel support weight from actual fitted joint motion."""
    curves={}
    for name,frames in clips.items():
        if name.split('_')[0] not in ('walk','run','idle'):continue
        run=name.startswith('run')
        posed=deepcopy(frames)
        feet=[]
        for f,row in enumerate(frames):
            for j in (12,13,14,15,16,17):
                # Symmetric filter on SO(3) respects wrap through +/-pi.
                left,center,right=[Euler(posed[k%47][j],'YXZ').to_quaternion() for k in (f-1,f,f+1)]
                row[j]=list(center.slerp(left.slerp(right,.5),.34).to_euler('YXZ'))
            sample=[]
            for i,s in enumerate((-1,1)):
                hip=Euler(row[1],'YXZ').to_quaternion()
                thigh=hip@Euler(row[12+i*3],'YXZ').to_quaternion()
                shin=thigh@Euler(row[13+i*3],'YXZ').to_quaternion()
                end=hip@Vector((s*.081,.939,0))+thigh@Vector((s*.037,-.415,0))+shin@Vector((s*.026,-.415,0))
                sole=shin@Euler(row[14+i*3],'YXZ').to_quaternion()
                heel=end+sole@Vector((0,-.109,.053))
                toe=end+sole@Vector((0,-.097,-.164))
                sample.append([min(heel.y,toe.y),end.z,end.x])
            feet.append(sample)
        trace=np.asarray(feet)
        height=trace[:,:,0]
        # A forward swing just above the surface must not latch on as a step.
        vel=(np.roll(trace,-1,axis=0)-np.roll(trace,1,axis=0))*.5
        swing=np.maximum(-vel[:,:,1],0)+abs(vel[:,:,2])*.6

        dy=np.clip(-height.min(axis=1),-.12,.03)
        weights=np.clip(1-(height+dy[:,None])/(.064 if run else .045),0,1)
        weights*=1.-.92*np.clip((swing-.008)/.045,0,1)
        weights=.66*weights+.17*(np.roll(weights,1,axis=0)+np.roll(weights,-1,axis=0))
        for j,row in enumerate(frames):
            row[0]=row[0]*.28+float(dy[j])*.72
        curves[name]=(weights**2*(3-2*weights)).round(4).tolist()
    return curves
