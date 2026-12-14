"""Authored head proportions for the 27 NPC cuts. MakeHuman hm08 target units."""
from pathlib import Path
from functools import lru_cache
import numpy as np

# Skull / jaw / cheek / bridge / nostril / lip / canthus / age. Signed tenths.
PORTRAITS=[
 ('rectangular',4,3,4,2,-2,3,1), ('round',-2,3,-1,-1,4,-2,5),
 ('diamond',-4,-2,1,-2,5,5,0), ('triangular',6,-3,5,5,-3,-1,3),
 ('square',7,3,1,6,2,1,2), ('oval',-3,-7,7,2,-4,-4,8),
 ('invertedtriangular',-4,-1,-2,2,1,4,1),('diamond',2,-4,1,4,4,-1,1),
 ('round',3,6,3,4,2,-4,4),('rectangular',1,-2,6,-2,1,0,3),
 ('oval',-3,-1,2,-3,3,2,2),('square',2,5,-3,5,3,-2,3),
 ('round',-3,5,-4,1,2,3,1),('triangular',4,-6,2,3,-1,-3,4),
 ('oval',-4,3,3,-1,4,-1,2),('rectangular',2,-4,5,6,-1,2,5),
 ('diamond',-1,3,-3,2,2,4,2),('invertedtriangular',1,-2,6,-3,-3,1,3),
 ('triangular',-2,4,3,-2,-2,1,2),('round',4,7,-2,4,1,2,2),
 ('square',-3,1,-3,-1,3,-2,2),('diamond',-2,-4,4,2,-4,-4,8),
 ('square',5,1,3,3,-2,1,3),('round',-2,2,-4,-1,3,1,0),
 ('oval',-5,1,2,2,4,3,1),('rectangular',4,-3,4,-2,1,2,2),
 ('invertedtriangular',-3,3,2,1,2,1,2)]
@lru_cache(None)
def target(name):
    return np.loadtxt(Path(__file__).parent/'data'/'sculpts'/(name+'.target'))
def portrait(role,points):
    kind,jaw,fat,bridge,nose,lip,eye,age=PORTRAITS[role-1]
    p=np.array(points)
    def add(name,w):
        data=target(name)
        np.add.at(p,data[:,0].astype(int),data[:,1:]*abs(w))
    def pair(name,w,a='incr',b='decr'):
        add(name+'-'+(a if w>0 else b),w)
    add('head-'+kind,.52)
    add('head-age-incr',age*.077)
    add('mouth-laugh-lines-in',age*.06)
    pair('head-fat',fat*.038)
    pair('chin-width',jaw*.092)
    pair('nose-curve',bridge*.085,'convex','concave')
    pair('nose-point',-bridge*.052,'up','down')
    pair('nose-width2',nose*.094)
    pair('mouth-upperlip-volume',lip*.074)
    pair('mouth-lowerlip-volume',lip*.093)
    pair('mouth-angles',eye*.04,'up','down')
    for i,side in enumerate(['l-','r-']):
        add(side+'eye-bag-incr',age*.048)
        add(side+'cheek-bones-incr',.27-.024*fat)
        pair(side+'cheek-volume',fat*.078)
        pair(side+'eye-corner2',eye*.056+i*.02,'up','down')
    return p
