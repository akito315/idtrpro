#pragma once
// World units are cm, cm/s and seconds. No engine dependencies.
#include <algorithm>
#include <cmath>
#include <vector>

namespace Bharat {
struct Relative {
    float Forward, Right, HalfLength, HalfWidth, ForwardSpeed, RightSpeed;
};
struct Kinematics {
    float HalfLength, HalfWidth, Speed, Cruise, Offset, RoadHalfWidth;
    bool Narrow;
};
struct Decision {
    float Speed = 0, Lateral = 0;
    bool Brake = false;
};
// Test swept corridors between the current line and each candidate. Penalise
// unnecessary weaving. The snapshot is read-only for the entire simulation step.
inline Decision Choose(const Kinematics& me, const std::vector<Relative>& near) {
    Decision best;
    float bestCost = 1e20f;
    const int count = me.Narrow ? 8 : 2;
    for(int i=-count;i<=count;++i) {
        float dy=40.f*i;
        if(i && std::abs(me.Offset+dy)+me.HalfWidth+12>me.RoadHalfWidth)continue;
        float allowed=me.Cruise;
        bool brake=false, blocked=false;
        const float lateralRate=me.Narrow?320.f:140.f;
        for(const Relative& o:near) {
            const float body=me.HalfLength+o.HalfLength;
            const float gap=o.Forward-body;
            const float margin=me.HalfWidth+o.HalfWidth+15;
            if(o.Forward < -body-180 || gap>2600)continue;
            const float closing=me.Speed-o.ForwardSpeed;
            const float check=std::clamp(gap/std::max(1.f,closing),0.f,1.35f);
            const float progress=std::clamp(dy,-lateralRate*check,lateralRate*check);
            const float projected=o.Right+check*o.RightSpeed-progress;
            const bool side=std::abs(o.Forward)<body+80;
            if(i && side && o.Right*dy>0 && std::abs(o.Right)<margin+std::abs(dy)){
                blocked=true;break;
            }
            if(o.Forward<0)continue;
            // A crossing through zero is also a conflict, even if the end is free.
            if(std::abs(projected)>margin && std::abs(o.Right-dy)>margin &&
               projected*(o.Right-dy)>0)continue;
            if(gap<35 || (closing>0 && gap<closing*.64f)){
                allowed=0; brake=true;
            }else {
                const float follow=std::max(0.f,o.ForwardSpeed+(gap-95-me.Speed*.68f)*.72f);
                allowed=std::min(allowed,follow);
            }
        }
        if(blocked)continue;
        const float cost=me.Cruise-allowed+std::abs(dy)*.23f+std::abs(me.Offset+dy)*.14f+(brake?1200.f:0.f);
        if(cost<bestCost){bestCost=cost;best={allowed,dy,brake};}
    }
    return best;
}
inline float Pressure(float oldValue, int queue, float downstream, bool closed) {
    return closed ? 1.f : .65f*oldValue+.35f*std::min(1.f,queue*.08f+downstream*.62f);
}
inline float Heat(float impulse, float damage) {
    return std::clamp((impulse-110000.f)/17500.f,0.f,32.f)+std::clamp(damage*.025f,0.f,28.f);
}
inline int Plates(float heat) {
    return heat<=0 ? 0 : std::min(3,static_cast<int>(std::ceil(heat/35.f)));
}
}
