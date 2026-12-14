"""Bind the continuous CC0 hm08 torso, hands and limbs to the travelling rig.
All fitting happens in Blender rest space. The source face boundary is shared
with anatomy.py. Clothes cover a single intact silhouette at bends."""
import numpy as np
from anatomy import points
from pathlib import Path
from mathutils import Quaternion, Vector
polys=[]
for line in (Path(__file__).parent/'data'/'human.obj').open():
    if line.startswith('g ') and 'body' not in line:break
    if line.startswith('f '):
        f=[int(s.split('/')[0])-1 for s in line.split()[1:]]
        if min(points[i][1] for i in f)>=5.93:continue
        polys.extend((f[0],f[j-1],f[j]) for j in range(2,len(f)))
used=sorted({k for f in polys for k in f})
source=np.asarray(points)[used]
lookup={k:i for i,k in enumerate(used)}
faces=[tuple(lookup[k] for k in f) for f in polys]
def ease(x):
    x=np.clip(x,0,1)
    return x*x*(3-2*x)
def fit_body(role,style,skin,top,trouser,idx,neck):
    female=style in (2,3,11,13) or role==27
    sari=style in (2,3,13)
    slim=role in (4,6,8,14,16,24)
    heavy=role in (5,9,10,12,18,23)
    x,y,z=source.T
    s=np.where(x>0,-1,1)
    a=abs(x)
    side=(s>0).astype(int)
    # Signed geodesic proxies on the source A-pose. Don't catch the fingertips in the hips.
    arm=ease((a-1.42-1.07*np.maximum(0,4.79-y))/.71)
    arm=np.maximum(arm,ease((a-2.25)/.46)*ease((y-.32)/1.5))
    arm=np.maximum(arm,ease((a-2.95)/.34))
    head=ease((y-5.41)/.56)
    h=np.interp(y,[-8.46,-7.45,-3.69,.49,2.1,4,5.25,5.93],[.002,.109,.524,.939,1.124,1.305,1.422,neck+.030])
    hip=ease((1.3-y)/1.95)
    trunk=1+.056*heavy-.044*slim-.055*female
    bulk=.014*heavy-.007*slim
    leg_centre=np.interp(y,[-7.45,-3.69,.49],[2.2,1.58,1.1])
    outside=np.interp(y,[-7.45,-3.69,.49],[.144,.118,.081])
    # Drape jeans, pressed navy slacks and narrow churidar differently around the ankle.
    short_leg=(style in (6,8) and role!=26)
    cuff=.32 if style==8 else .5
    skin_leg=(h<cuff if short_leg else h<.101)
    roomy=np.interp(h,[.07,.12,.2,.35,.52,.64,.88],[1,1.49,1.37,1.18,1.31,1.13,1])
    roomy=np.where(skin_leg,1,roomy*(.91 if style==1 else (1.09 if heavy else 1)))
    bend=np.exp(-((h-.51)/.064)**2)+np.exp(-((h-.18)/.057)**2)
    crease=np.sin(139*h+3*z+s*.8)*bend*.052
    roomy*=1+crease
    shin=outside+(a-leg_centre)*.095*roomy
    breadth=.099*trunk*(1+.075*np.exp(-((h-1.27)/.14)**2))
    tx=a*breadth*(1-hip)+hip*shin
    tz=(.285-z)*.121*(1-hip)+(.12-z)*.102*roomy*hip
    tz-=bulk*np.exp(-((h-1.1)/.115)**2)
    tz-=(.015 if female else .007)*np.exp(-((h-1.284)/.07)**2)*ease(z)
    # Anatomical forearm twist, including the thumb opposition in the original topology.
    A=np.array([1.68,5.25,.15]);E=np.array([3.13,3.49,.13]);W=np.array([4.31,2.45,1.76])
    src=np.stack([a,y,z],axis=1)
    u=(src-A)@(E-A)/np.sum((E-A)**2)
    v=(src-E)@(W-E)/np.sum((W-E)**2)
    elbow=ease((u+v-.63)/.75)
    def basis(origin,d,rest,t,scale):
        q=Vector(d).rotation_difference(Vector(t))
        return (src-origin)@np.array(q.to_matrix()).T*scale+rest
    upper=basis(A,E-A,[.18,1.422,0],[.043,-.301,0],.131)
    # Hand line through the middle metacarpal rather than through the outside thumb.
    fore=basis(E,W-E,[.223,1.121,0],[-.006,-.231,0],.1026)
    finger=basis(W,np.array([.14,-.89,1.28]),[.217,.89,0],[-.015,-.17,-.006],.108)
    join=ease((v-.79)/.35)
    fore+=join[:,None]*(finger-fore)
    X,Y,Z=(upper+elbow[:,None]*(fore-upper)).T
    distal=.89-Y
    X-=.011*ease((distal-.08)/.081)
    end=1.245 if sari or style in (6,9,10,12) or role in (23,27) else (.999 if style==4 else .905)
    fabric=ease((Y-end)*160+.5)
    sleeve=(1+.29*elbow+.055*heavy+.05*np.cos(143*Y+s)*np.exp(-((Y-1.12)/.064)**2))
    axis=np.interp(Y,[.89,1.121,1.422],[.217,.223,.18])
    X+=(X-axis)*fabric*(sleeve-1)
    Z*=1+fabric*(sleeve-1)
    p=np.stack([s*((1-arm)*tx+arm*X),h+arm*(Y-h),tz+arm*(Z-tz)],axis=1)
    p+=head[:,None]*(np.stack([-.099*x,neck+(y-6.14)*.086+.048,(.463-z)*.105-.019],axis=1)-p)
    layer=ease((h-.916)/.022)
    exposed=(1-arm)*np.maximum(head,skin_leg.astype(float))+arm*(1-fabric)
    cloth=(1-arm)*layer+arm
    color=trouser+(top-trouser)*cloth[:,None]
    if role in (23,27,1) or sari:
        band=(arm>.95)&(abs(Y-end)<.013)
        color[band]=np.array([.60,.37,.095]) if sari or role==1 else np.array([.38,.26,.17])
    color+=exposed[:,None]*(skin-color)
    color*=(1-.18*crease-.095*(z<0)*hip-.23*np.exp(-((h-.94)/.023)**2)*(1-arm))[:,None]
    ids=np.zeros((len(p),4),np.int32)
    weights=np.zeros_like(ids,dtype='f')
    wrist=ease((distal+.038)/.076)
    curl=ease((distal-.059)/.036)
    tips=ease((distal-.107)/.027)
    knee=ease((.604-h)/.16)
    ankle=ease((.16-h)/.10)
    chest=ease((h-.89)/.21)
    def pair(name):
        return np.where(side,idx[name+'1'],idx[name+'0'])
    def put(slot,key,weight):
        ids[:,slot]=key
        weights[:,slot]=weight
    put(0,idx['chest'],chest)
    put(1,idx['body'],(1-chest)*(1-hip))
    put(2,pair('leg'),(1-chest)*hip*(1-knee))
    put(3,pair('knee'),knee)
    for mask,joints,values in [
      (ankle>0,[pair('knee'),pair('ankle')],[1-ankle,ankle]),
      (head>0,[idx['chest'],idx['neck']],[1-head,head]),
      (arm>0,[idx['chest'],pair('arm'),pair('elbow'),pair('wrist')],[1-arm,arm*(1-elbow),arm*elbow*(1-wrist),arm*elbow*wrist]),
      ((arm>.95)&(curl>0),[pair('wrist'),pair('curl'),pair('tips')],[1-curl,curl*(1-tips),curl*tips])]:
        weights[mask]=0
        for j,(bone,val) in enumerate(zip(joints,values)):
            ids[mask,j]=np.broadcast_to(bone,(len(p),))[mask]
            weights[mask,j]=val[mask]
    return (p.tolist(),faces,color.tolist()),(ids,weights,exposed,layer*(1-arm)*(1-head))
def bind(ob,idx,fit):
    ids,weights,_,_=fit
    for name,index in idx.items():
        w=np.rint(64*np.sum(weights*(ids==index),axis=1)).astype(int)
        if not w.any():continue
        group=ob.vertex_groups.new(name=name)
        for strength in np.unique(w):
            if strength:group.add(np.flatnonzero(w==strength).tolist(),strength/64,'REPLACE')
    return ids,weights
