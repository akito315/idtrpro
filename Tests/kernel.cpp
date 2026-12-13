#include "TrafficKernel.h"
#include <cassert>
#include <iostream>
using namespace Bharat;
int main() {
    Kinematics bike {90,34,780,920,0,400,true};
    Relative truck{1000,0,282,118,270,0};
    auto open=Choose(bike,{});
    assert(open.Speed==920 && !open.Brake && open.Lateral==0);
    auto left=Choose(bike,{truck,{0,175,210,104,600,0}});
    assert(left.Lateral < -155 && !left.Brake);
    auto gap=Choose(bike,{{700,-180,195,108,150,0},{700,180,195,108,150,0}});
    assert(gap.Speed==920);
    auto stop=Choose({212,101,780,920,0,400,false},{{510,-180,195,108,150,0},{510,180,195,108,150,0}});
    assert(stop.Brake && stop.Speed==0);
    assert(Pressure(0,0,1,false)>0 && Pressure(.4f,0,0,false)<.4f);
    assert(Plates(0)==0 && Plates(20)==1 && Plates(35)==1 && Plates(36)==2 && Plates(70)==2 && Plates(71)==3 && Plates(100)==3);
    assert(Heat(99000,0)==0 && Heat(500000,1500)>40);
    std::cout << "Traffic kernel passed\n";
}
