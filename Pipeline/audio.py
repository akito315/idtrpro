"""Original loopable 120 bpm rhythm study, radio motifs and sound effects."""
import numpy as np, wave
from pathlib import Path
out=Path(__file__).resolve().parents[1]/'Godot'/'art'
rng=np.random.default_rng(452)
sr=22050
def init(sec):
 global buf
 buf=np.zeros(round(sr*sec))
def strike(at,hz,vol,decay,sweep=0,dirt=0):
 i=round(at*sr);n=min(len(buf)-i,int(5*decay*sr))
 t=np.arange(n)/sr
 phase=np.pi*2*(hz*t+sweep*(1-np.exp(-t*25))/25)
 buf[i:i+n]+=vol*(np.sin(phase)+.38*np.sin(2.01*phase)+.18*np.sin(4*phase)+rng.normal(0,dirt,n))*np.exp(-t/decay)*np.minimum(1,600*t)
def save(key):
 with wave.open(str(out/(key+'.wav')),'w') as f:
  f.setparams((1,2,sr,len(buf),'NONE',''))
  f.writeframes((np.tanh(buf*1.12)*27500).astype('<i2').tobytes())
for k,name in enumerate(['dance','monsoon','gully']):
 init(8)
 for j in range(16):
  t=j*.5
  strike(t,76 if k!=1 else 103,.76 if j%4==0 else .49,.107,128,.063)
  strike(t+.25,256,.215,.053,95,.24)
  if j%2:strike(t+.375,342,.21,.05,9,.05)
  for i in range(2):
   degree=[[0,3,7,8,12,7,5,3,1,5,8,7,5,1,0,-5],[0,2,4,7,9,11,14,7],[0,1,7,5,0,12,3,1]][k][(j*2+i)%(16 if k==0 else 8)]
   strike(t+i*.25,([294,196,147][k])*2**(degree/12),.109 if i else .163,.16,39)
  if j%4==3:strike(t+.25,126,.115,.05,0,2.34)
 save(name)
for name,f,v in [('horn',359,.55),('beep',518,.18),('alert',742,.64),('chime',657,.31),('clap',211,.16),('crash',72,.43),('step',73,.15)]:
 init(v)
 strike(0,f,.45,v*.56,32,1.46 if name in ['clap','crash','step'] else .01)
 if name in ['alert','chime']:strike(v*.36,f*1.5,.44,.115)
 if name=='horn':strike(0,433,.4,.35)
 save(name)
init(1)
t=np.arange(sr)/sr
buf=sum(.2/i*np.sin(np.pi*2*43*i*t) for i in range(1,8))+.023*rng.normal(size=sr)
save("engine")

# Filtered water noise, rail joints and a looping field of rain.
init(.62)
t=np.arange(len(buf))/sr
buf[:]=np.convolve(rng.normal(0,.53,len(buf)),np.ones(6)/6,'same')*np.sin(t*np.pi/.62)**2*np.exp(-2*t)
save('wash')
init(.37)
for at in [.013,.114]:
 strike(at,99,.35,.07,37,.59)
 strike(at,1148,.08,.031,-240,.38)
save('clatter')
init(6.)
buf[:]=np.convolve(rng.normal(0,.34,len(buf)),np.ones(5)/5,'same')
for i in range(895):strike(rng.random()*5.94,1700+rng.random()*600,.035,.008,70,.21)
save('rainfall')

# Two ambient beds are crossfaded near water. Integer harmonics and periodic modulation
# keep the low engines and the current continuous over the twelve-second loop.
for site in ['passage','current']:
 init(12)
 n=len(buf)
 t=np.arange(n)/sr
 hiss=rng.standard_normal(n)
 def lowpass(size):
  return np.convolve(np.pad(hiss,size//2,mode='wrap'),np.ones(size)/size,'valid')
 if site=='passage':
  buf[:]=.31*lowpass(81)
  for j in range(3):
   u=t*np.pi*2/12+2.1*j
   phase=(48+j*11)*t*2*np.pi+41*np.cos(u)
   buf+=np.maximum(0.,np.sin(u))**2*(.074*np.sin(phase)+.055*np.sin(phase*2)+.043*lowpass(11))
  for at in [1.5,5.15,5.36,9.31]:
   for f in [335,434]:strike(at,f,.062,.115,21,.05)
 else:
  buf[:]=(.43+.22*np.sin(t*np.pi*.5)+.096*np.sin(t*np.pi*2/3))*lowpass(21)
  for j in range(34):strike(rng.uniform(.1,11.45),rng.uniform(280,730),.028,.053,110,.82)
 save(site)
init(.88)
for k in range(11):
 strike(k*.061,369+k*21,.092,.051,126,.61)
save('skid')
