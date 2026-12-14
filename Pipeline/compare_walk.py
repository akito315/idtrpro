"""Summarise two Godot walk passes and CC0 references. Run from any directory."""
import csv
import json
import math
from pathlib import Path
from statistics import median

root = Path(__file__).resolve().parents[1]
report = root / 'Docs' / 'Walk-0.11'
library = json.loads((root / 'Pipeline/data/ual.json').read_text())
def angle(row, side):
    a,b,c = [row[name+'.'+side] for name in ('thigh','shin','foot')]
    u = [y-x for x,y in zip(a,b)]
    v = [y-x for x,y in zip(b,c)]
    dot = sum(x*y for x,y in zip(u,v)) / math.hypot(*u) / math.hypot(*v)
    return math.degrees(math.acos(max(-1, min(1, dot))))

for clip in ['Walk_Loop_Rig','Walk_Formal_Loop_Rig']:
    data = library[clip]
    rows = data['rows']
    flex = [angle(r, side) for r in rows for side in 'LR']
    print(clip,'seconds',round(data['seconds'],3),'knee range',round(min(flex),2), round(max(flex),2))
    print('wrist travel relative to hips (m)')
    for side in 'LR':
        z = [r['hand.'+side][2]-r['hips'][2] for r in rows]
        print(side,round(max(z)-min(z),3))

for file in ['before','after']:
    with (report/(file+'.csv')).open() as source:
        frames = [{k:float(v) for k,v in r.items()} for r in csv.DictReader(source)]
    assert [(r['frame'],r['side']) for r in frames] == [(i,s) for i in range(48) for s in range(2)]
    heights = [min(x['heel_mm'], x['toe_mm']) for x in frames]
    low = [min(a,b) for a,b in zip(heights[::2],heights[1::2])]
    flex = [r['knee_angle'] for r in frames]
    print(file,'knee range', round(min(flex),2),round(max(flex),2),'angle delta',round(max(r['delta_angle'] for r in frames),2))
    print('lower sole height range (mm)',round(min(low),3),round(max(low),3),'peak frame',low.index(max(low)))
    for side in range(2):
        leg = frames[side::2]
        distances = [1000*math.hypot(a['ankle_x']-b['ankle_x'],a['ankle_z']-b['ankle_z'])
                     for a,b in zip(leg,leg[1:]) if min(a['support'],b['support'])>.8]
        wrist = [r['hand_z'] for r in leg]
        print('side',side,'pairs',len(distances),'drift median / max (mm)',round(median(distances),4),round(max(distances),4),
              'wrist travel relative to root (m)',round(max(wrist)-min(wrist),3))
