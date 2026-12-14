"""Face correctives and free-end masks shared by Blender and Godot."""
import numpy as np

def controls(key,p,tags):
    x,y,z=np.asarray(p).T
    out=np.zeros((len(p),4),'f')
    if key=='neck':
        face=tags=='face'
        front=np.clip((-z-.048)*26,0,1)*face
        # Compress iris & eyelid texels onto the lash line as the lids close.
        def bell(x0,y0,rx,ry):
            return np.exp(-((abs(x)-x0)/rx)**4-((y-y0)/ry)**4)
        out[:,0]=front*bell(.032,.157,.019,.011)*(.155-y)
        eye=tags=='eye'
        edge=(tags=='lower')|(tags=='upper')
        line=.1558+np.sign(x)*(x-.032*np.sign(x))*.077
        out[eye,0]=line[eye]-y[eye]
        out[edge,0]=(line[edge]-y[edge])*np.clip((.011-abs(y[edge]-.157))/.005,0,1)
        out[:,1]=front*bell(.022,.095,.015,.018)*.007
        out[:,2]=front*bell(.031,.176,.028,.011)*.0055
        out[:,3]=np.where(tags=='lock',-np.clip((.20-y)*8,.12,1.),0.)
        out[eye,3]=-2.-np.clip(1.-(abs(x[eye])-.032)**2/.00016,0,1)
        lip=front*bell(0,.081,.031,.014)
        out[:,3]=np.where(lip>.01,-4.-lip,out[:,3])
        for tag,weight in [('mouth',(np.arange(len(p))//33)%3*.5),('tooth',.24),('tong',.74),('lip',0.),('chin',.97)]:
            mask=tags==tag
            if not mask.any():continue
            extent=np.clip(1.-(x[mask]/.023)**2,0,1)
            if tag=='mouth':
                rows=np.flatnonzero(mask)
                weight=((rows-rows[0])//33)*.5
            out[mask,3]=-4.-extent*weight
            out[mask,1]=.0049*(1.-extent)
    if key=='hem':
        out[:,3]=np.clip(-y*1.28,0,1)**1.4
    if key=='chest':
        out[:,3]=np.where(tags=='wrap',np.clip((.34-y)*.93,0,1)**1.6,0.)
    return out

def shapes(obj,field):
    obj.shape_key_add(name='Basis')
    for j,name in enumerate(['Lids','Smile','Brows']):
        key=obj.shape_key_add(name=name,from_mix=False)
        if j:key.slider_min=-1.
        for i in np.where(abs(field[:,j])>1.e-6)[0]:
            key.data[int(i)].co.z+=field[i,j]

    for name,lo,hi,ax,sign in [('Jaw',-5,-4,2,-.011),('Focus',-3,-2,0,.002)]:
        key=obj.shape_key_add(name=name,from_mix=False)
        for i in np.where((field[:,3]>=lo)&(field[:,3]<=hi))[0]:
            key.data[int(i)].co[ax]+=sign*(hi-field[i,3])

def texture_cut(role,key,x,y,z,tags,pic):
    # Calibrated in pixels on the 448x672 VSE image. Never sample the backdrop.
    fade=lambda k:np.clip(k,0.,1.)
    if key not in ['chest','hem'] and not key.startswith(('arm','elbow','knee','leg')):return None
    name={1:'nimAg_0',2:'MkSIS_0',3:'vzlnL_0',4:'wVPor_0'}.get(role)
    if role in [23,24,25,26,27] and key=='chest':
        source,cx,cy,sx={23:('XcYbi_0',234,287,316),24:('O5aSz_0',219,281,293),
          25:('O1LGk_0',224,286,289),26:('unD3A_0',217,283,320),27:('XWzpv_0',211,271,318)}[role]
        u=cx-x*sx
        v=cy-y*339
        amount=.85*fade((-z-.06)*17)*fade((.515-y)*35)
        if role==25:amount*=.13*fade((.44-y)*36)
        if role in [23,27]:amount*=fade((y-.06)*15)
        return source,u,v,amount
    if not name:return None
    if key.startswith(('arm','elbow')):
        side=1 if key[-1]=='1' else -1
        elbow=key.startswith('elbow')
        d=(.301 if elbow else 0.)-y
        if role in (2,3) and elbow:return None
        center=np.interp(d,[-.04,.08,.28,.49],[151,148,141,132])
        v=122+d*358 if role==1 else 126+d*340
        dx=x*side-(-.004 if elbow else np.clip(-.18*y,0,.043))
        u=center-dx*210
        m=fade((.167-d)*120) if role in (2,3) else fade((.5-d)*75)
        if role==4:m*=fade((.329-d)*72)
        if role==3:u+=5
        m*=.79
    elif key.startswith(('knee','leg')):
        if role!=1:return None
        d=-y+(.415 if key.startswith('knee') else 0.)
        u=178-(x*(1 if key[-1]=='1' else -1)-(.014 if key.startswith('knee') else .026))*215
        v=np.clip(324+d*346,462,594)
        m=fade((d-.33)*32)*.82
    elif key=='hem':
        if role==4:return None
        u,v={
           1:(204-x*341,280-y*309),
           2:(218-x*226,289-y*355),
           3:(193-x*222,273-y*415)
        }[role]
        m=fade((-z+.005)*13)*.96
    else:
        u,v={
            1:(210-x*313,305-y*395),
            2:(219-x*263,302-y*347),
            3:(215-x*267,291-y*353),
            4:(216-x*250,301-y*348)
        }[role]
        if role==1:
            # Set the pocket, brooch, buttons and band collar from the original coat.
            v=290-y*353
            u=203-x*308
        if role==3:
            # Avoid the hand resting on the front panel.
            # Route the obscured part of the texture around the fingers.
            hidden=np.clip((v-201)/31.,0.,1.)*np.clip((273-v)/16.,0.,1.)
            u=u*(1-hidden)+(171-x*91)*hidden
        m=fade((-z+.005)*14)*.975
        if role in [2,3]:
            panel=tags=='wrap'
            u=np.where(panel,(291 if role==3 else 146)-(x+(.255 if role==3 else -.255))*204,u)
            v=np.where(panel,np.clip(304-y*365,142,536),v)
            m=np.where(panel,.9,m)
    a=pic[name]
    rgb=a[np.clip(v,0,671).astype(int),np.clip(u,0,447).astype(int)]
    # The cream suit is lighter than the background. Reject neutral checker squares by chroma.
    if role==1:m*=fade((rgb[:,0]-rgb[:,2]+.004)*34)
    else:m*=fade((.8-rgb.min(axis=1))*9)
    return name,u,v,m
