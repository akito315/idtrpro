"""Generate a dual-view motion study. Every frame has a timed joint track in the MP4."""
import subprocess,sys,json,math
from pathlib import Path
from PIL import Image,ImageDraw,ImageFont
import numpy as np
from math import sin,cos,pi
out=Path(sys.argv[1])
actions='idle walk run jump fall recover guard spar eat smoke swim wave crouch shield dodge dance seat hang cheer point serve phone bow stretch counter evade'.split()
def pose(kind,u):
 t=u*2*pi;w=sin(t);c=cos(t);r=sin(pi*u)**2
 dy=.005*w
 hip=[0,0,0];chest=[-.042+.018*c,.012*w,0];neck=[.05,.094*w,0]
 arms=[];legs=[]
 for i,s in enumerate([-1,1]):
  f=t+i*pi;a=-.16-.04*w;b=.32;z=.122;tw=.12*s
  thigh=.063;shin=-.125;outward=.04;foot=0
  if kind in ('walk','run','dodge'):
   run=int(kind=='run');m=sin(f)
   thigh=(.41+.43*run)*m+.08+.113*run
   shin=-.14-(.56+.76*run)*max(0,-cos(f))**1.5
   foot=-.82*(thigh+shin)-.04-.35*max(0,-cos(f))
   a=-.17-.34*run-m*(.37+.45*run);b=.44+.91*run
   hip[1]=-.095*w;chest=[-.05-run*.199,.21*w,-.04*c];neck=[.06+.11*run,-.092*w,0]
   dy=-.026+.022*cos(2*f)+run*(.04*cos(2*f)+.043)
   if kind=='dodge':outward=.34+.29*s*w;dy-=.11;chest[2]=.34*w;a=.5;z=.83
  elif kind in ('counter','evade'):
   # Beat map from the paired studio clip. Shift, reset, slip and recover.
   def hit(beat,span):return max(0,1-abs(u-beat)/span)**2
   right=hit(.18,.15);left=hit(.56,.18);parry=hit(.38,.15);slip=hit(.82,.16)
   drive=right if i else left
   cover=parry if i else slip
   if kind=='evade':
    drive=parry if i else slip
    cover=left if i else right
   twist=(right-left) if kind=='counter' else (parry-slip)
   duck=left+right if kind=='evade' else slip+parry
   chest=[-.14-.34*duck,.5*twist,.21*twist]
   neck=[.11+.2*duck,-.23*twist,.03*c]
   a=.35+.99*drive+.14*cover;b=2.02-1.84*drive+.23*cover
   z=.18+.09*cover;tw=s*(.38-.35*drive)
   shin=-.5-.31*duck;thigh=.29+.17*s+.2*duck
   foot=-thigh-shin;outward=.21
   hip=[-.036,.17*twist,.047*twist];dy=-.078-.063*duck+.009*cos(t*4)
  elif kind=='jump':
   tuck=sin(pi*u)
   chest[0]=-.53*tuck-.24*w;a=-.15-1.3*w;b=.45+.3*tuck;z=.36
   thigh=(.93+.45*s)*tuck;shin=-1.37*tuck;foot=-.54*tuck;dy=-.1*r
  elif kind in ('fall','recover'):
   prog=u if kind=='fall' else 1-u
   v=min(1,max(0,(prog-.07)/.72));v=v*v*(3-2*v)
   hip[0]=-1.51*v;dy=.21*v
   a=1.42*v;z=.12+.6*v;b=.3+.9*sin(pi*v)-.17*v
   thigh=.45*sin(pi*v);shin=-.87*sin(pi*v)-.3*v;neck[0]=.39*v
  elif kind in ('guard','spar'):
   jab=max(0,sin(f))**4 if kind=='spar' else 0
   a=.37+.98*jab;b=2.14-1.93*jab;z=.1;tw=.41*s
   thigh=.24+s*.19;shin=-.51;dy=-.095+.015*c;outward=.25
   chest=[-.17,.32*w,.08*c]
  elif kind in ('eat','smoke','phone'):
   if not i:
    m=min(1,r*1.9);a=-.14+.64*m;b=.4+1.81*m;tw=.2+.47*m if kind!='phone' else .02
    neck=[-.18*m,.14*m,.08*m]
  elif kind=='swim':
   hip=[-1.5,0,.14*w];neck=[.49,.36*w,0];dy=.079
   a=f;b=.72*max(0,sin(f));z=.27+.4*max(0,-sin(f))
   thigh=.27*sin(2*t+i*pi);shin=-.32
  elif kind=='wave' and i:a=.47;b=1.06;z=2.45+.34*sin(t*2)
  elif kind=='crouch':
   m=min(r*1.6,1);thigh=1.12*m;shin=-1.94*m;foot=.82*m;dy=-.412*m;a=.4*m;b=.49;chest[0]=-.48*m
  elif kind=='shield':a=1.8+.21*w;z=.54;b=.91;dy=-.15;thigh=.54;shin=-1.16;chest[0]=-.41
  elif kind=='dance':
   a=1.41+1.27*sin(f);z=.89+.46*cos(2*f);b=1.14+.62*w
   thigh=.39+.7*max(0,sin(f));shin=-.77+.37*cos(2*t);outward=.28+.21*w
   dy=-.105+.065*sin(2*t);hip=[-.05,.31*w,.13*w];chest=[.12*sin(2*t),.25*w,-.24*w]
  elif kind=='seat':thigh=1.44;shin=-1.27;a=1.02;b=.56;dy=-.21
  elif kind=='hang':thigh=.46+s*.32;shin=-1.;a=2.98;b=.18;z=.21;hip[0]=.17
  elif kind=='cheer':a=2.34+.28*w;b=.5;z=.62+.11*c;dy=.09*r
  elif kind=='point' and not i:a=1.57+.09*c;b=.1;tw=.23*w
  elif kind=='serve':a=.23+.47*r;b=1.07-.38*r;tw=.36*s;chest[0]=-.29*r
  elif kind=='bow':chest[0]=-.68*r;b=1.11;tw=.54*s;neck[0]=-.2*r
  elif kind=='stretch':a=.23;z=1.47+.14*c;b=.12;chest[1]=.49*w
  arms.extend([[a,tw,s*z],[b,0,0],[.075*sin(f),0,.06*s]])
  legs.extend([[thigh,0,s*outward],[shin,0,0],[foot,0,0]])
 return [round(dy,5)]+[[round(a,5) for a in v] for v in [hip,chest,neck,[.026*cos(2*t),0,0],[.055*c,0,-.08*w]]+arms+legs]
def rot(a):
 x,y,z=a;X,Y,Z=map(cos,a);u,v,w=map(sin,a)
 return np.array([[Y,0,v],[0,1,0],[-v,0,Y]])@np.array([[1,0,0],[0,X,-u],[0,u,X]])@np.array([[Z,-w,0],[w,Z,0],[0,0,1]])
def render(row):
 k,j,vals=row
 im=Image.new('RGB',(768,432),'#0c1721');d=ImageDraw.Draw(im)
 d.text((30,17),'MITHI    /    MOTION STUDIES     +     '+k.upper(),fill='#ffb465',font=font)
 d.text((620,17),f'{actions.index(k)+1:02}   /   {len(actions)}',font=font)
 m=[rot(q) for q in vals[1:]]
 base=np.array([0.,vals[0],0.]);hip=base+m[0]@[0,.966,0];C=m[0]@m[1];shoulder=hip+C@[0,.452,0]
 for offset,side in [(192,False),(576,True)]:
  def proj(p):return (int(offset+(-p[2] if side else -p[0])*145),int(382-p[1]*145))
  def stick(a,b,r,color='#a8c6c9'):
   d.line([proj(a),proj(b)],color,2*r)
   for x,y in map(proj,(a,b)):d.ellipse((x-r,y-r,x+r,y+r),color)
  for y in range(92,385,29):d.line((offset-170,y,offset+170,y),fill='#1b3041')
  d.text((offset-50,392),'PROFILE' if side else 'FRONT',font=font,fill='#89abb5')
  stick(hip,shoulder,22);stick(shoulder,shoulder+C@m[2]@[0,.24,-.025],14,'#f5e9cb')
  for i,s in enumerate([-1,1]):
   for arm in [True,False]:
    index=(5 if arm else 11)+3*i;b=C if arm else m[0]
    p=(shoulder if arm else hip)+b@[s*(.18 if arm else .081),0,0]
    for h,delta in enumerate([(.061*s,-.301,0),(.006*s,-.231,0),(0,-.13,0)] if arm else [(.037*s,-.415,0),(.026*s,-.415,0),(0,-.08,-.151)]):
     b=b@m[index+h];q=p+b@delta;stick(p,q,(8 if arm else 11)-2*h,'#ec9848' if i else '#67c9ba');p=q
 return im.tobytes()
font=ImageFont.truetype("DejaVuSans-Bold.ttf",16)
track=out.with_suffix('.srt')
frames=[]
def stamp(n):
 ms=round(1000*n/24);return '00:00:%02d,%03d'%(ms//1000,ms%1000)
with track.open('w') as f:
 for k in actions:
  for j in range(48):
   i=len(frames);row=[k,j,pose(k,j/47)];frames.append(row)
   f.write(f'{i+1}\n{stamp(i)} --> {stamp(i+1)}\n'+json.dumps(row,separators=(',',':'))+'\n\n')
proc=subprocess.Popen(['ffmpeg','-v','error','-y','-f','rawvideo','-s','768x432','-pix_fmt','rgb24','-r','24','-i','-','-i',str(track),'-c:v','libx264','-threads','3','-pix_fmt','yuv420p','-crf','17','-c:s','mov_text','-disposition:s:0','0',str(out)],stdin=subprocess.PIPE)
for row in frames:proc.stdin.write(render(row))
proc.stdin.close();assert not proc.wait()
track.unlink()
print('MP4 ready',len(frames))
