"""Fit CC0 MakeHuman edge loops to the cast. Only the head and neck are used."""
from pathlib import Path
from math import sin,exp,atan2
from random import Random
from portraits import portrait
from mathutils.bvhtree import BVHTree
import numpy as np
points=[];faces=[]
for line in (Path(__file__).parent/'data'/'human.obj').open():
    if line.startswith('v '):points.append(tuple(map(float,line.split()[1:])))
    if line.startswith('g ') and 'body' not in line:break
    if line.startswith('f '):
        poly=[int(k.split('/')[0])-1 for k in line.split()[1:]]
        if min(points[k][1] for k in poly)<5.93:continue
        for j in range(2,len(poly)):faces.append((poly[0],poly[j-1],poly[j]))
used=sorted({i for f in faces for i in f})
indices={i:j for j,i in enumerate(used)}
tris=[tuple(indices[i] for i in f) for f in faces]
def sculpt(part,role,fem,pigment,hair,tint):
    p,f,c=part
    begin=len(p)
    r=Random(13879*role)
    jaw,cheek,nose,lips,ear,brow,temple=[r.uniform(-1,1) for _ in range(7)]
    older=role in (2,6,22)
    beard=role in (1,4,5,6,8,9,10,12,14,18,23,26)
    shape=portrait(role,points)
    for k in used:
        vx,vy,vz=shape[k]
        x=-vx*.099
        y=(vy-6.14)*.086+.048
        z=(.463-vz)*.105
        def g(xx,yy,w,h):
            return exp(-((abs(x)-xx)/w)**2-((y-yy)/h)**2)
        front=max(0,min(1,(-z-.017)*20))
        x*=1+(.13*jaw-(.045 if fem else -.025))*g(.045,.084,.037,.027)+.093*cheek*g(.052,.126,.026,.022)+.075*ear*g(.081,.143,.015,.03)+.12*nose*g(.012,.123,.01,.012)
        y+=.005*jaw*g(.009,.061,.045,.028)+.003*temple*g(.048,.158,.015,.02)
        z-=front*(.009*nose*g(0,.12,.015,.024)+.004*lips*g(.005,.093,.025,.011)+.005*cheek*g(.039,.132,.021,.02)+.0045*brow*g(.032,.173,.025,.011))
        y+=.0011*sin(210*x+role)*g(.014,.096,.023,.012)
        colour=pigment.copy()
        if front>.01:
            lip=g(.01,.094+.0018*sin(abs(x)*90),.016,.006)
            colour*=1-.38*g(.033,.157,.018,.014)-.44*g(.009,.113,.006,.003)-.19*g(.015,.087,.02,.003)
            colour*=1+np.array([.08,-.32,-.18])*lip
            if older:colour*=1-.18*g(.03,.146,.021,.003)-.14*g(.019,.185,.043,.001)
            if beard:
                stubble=min(1,g(.038,.072,.03,.022)+g(.013,.105,.016,.005)+g(.057,.11,.015,.026))
                colour=colour*(1-.77*stubble)+hair*stubble*.74
            band=.171+.006*brow+.004*sin(81*abs(x)-1)
            line=g(.033,band,.02,.0032)
            colour=colour*(1-.94*line)+hair*line
            if role in (1,2,3,4,6,22,23,24,25,26,27):
                colour=colour*.53+.47*tint(x,y,z,atan2(x,z),pigment)[3]
        p.append((x,y,z));c.append(colour*r.uniform(.97,1.03))
    f.extend(tuple(begin+i for i in face) for face in tris)
    tree=BVHTree.FromPolygons(p[begin:],tris,all_triangles=True)
    def depth(x,y):
        loc=tree.ray_cast((x,y,-.2),(0,0,1))[0]
        return min(-.096,loc.z) if loc else -.102
    return depth
