#include "BharatTraffic.h"
#include "TrafficKernel.h"
#include "MassCommonFragments.h"
#include "MassEntityTemplateRegistry.h"
#include "MassExecutionContext.h"
#include "MassEntityManager.h"
#include "ZoneGraphSubsystem.h"
#include "EngineUtils.h"
#include "Components/SceneComponent.h"
#include "Kismet/GameplayStatics.h"
#include "GameFramework/Pawn.h"

void UBharatTrafficTrait::BuildTemplate(FMassEntityTemplateBuildContext& Build,const UWorld&) const
{
    Build.AddFragment<FTransformFragment>();
    auto& Agent = Build.AddFragment_GetRef<FBharatTrafficFragment>();
    Agent.Kind=Kind; Agent.Cruise=Cruise;
}
ABharatRoadNetwork::ABharatRoadNetwork()
{
    PrimaryActorTick.bCanEverTick=true;
    SetRootComponent(CreateDefaultSubobject<USceneComponent>(TEXT("RoadOrigin")));
}
void ABharatRoadNetwork::BeginPlay(){ Super::BeginPlay(); SnapNodes(); }
void ABharatRoadNetwork::SnapNodes()
{
    auto* Graph=GetWorld()->GetSubsystem<UZoneGraphSubsystem>();
    for(auto& Node:Nodes){
        Node.P=GetActorTransform().TransformPosition(Node.Local);
        FZoneGraphLaneLocation Hit; float DistSq=0;
        const FBox Bounds=FBox::BuildAABB(Node.P,FVector(420,420,250));
        if(Graph && Graph->FindNearestLane(Bounds,Node.Footpath?PedestrianFilter:VehicleFilter,Hit,DistSq)){
            Node.P=Hit.Position; Node.Lane=Hit.LaneHandle;
        }else {
            Node.Lane=FZoneGraphLaneHandle();
            UE_LOG(LogTemp,Warning,TEXT("Unsnapped Bharat junction at %s"),*Node.P.ToString());
        }
    }
}
int32 ABharatRoadNetwork::Nearest(FVector At,bool Walker) const
{
    double Best=MAX_dbl; int32 Index=INDEX_NONE;
    for(int32 i=0;i<Nodes.Num();i++){
        const double D=FVector::DistSquared(Nodes[i].P,At);
        if(Nodes[i].Footpath==Walker && !Nodes[i].Block.IsValid() && D<Best){Best=D;Index=i;}
    }
    return Index;
}
int32 ABharatRoadNetwork::Next(int32 Here,int32 Previous) const
{
    if(!Nodes.IsValidIndex(Here))return INDEX_NONE;
    double Best=MAX_dbl; int32 Index=INDEX_NONE;
    const auto& A=Nodes[Here];
    for(int32 i:A.Exits){
        if(!Nodes.IsValidIndex(i)||i==Here)continue;
        const auto& B=Nodes[i];
        if(B.Footpath!=A.Footpath || B.Block.IsValid())continue;
        double Cost=FVector::Distance(A.P,B.P)+B.Pressure*4600+FMath::FRandRange(0.f,160.f)+(i==Previous?8500:0);
        if(Cost<Best){Best=Cost;Index=i;}
    }
    return Index;
}
void ABharatRoadNetwork::Pulse(FVector At,FVector Forward,float Radius)
{
    if(Waves.Num()<32)Waves.Add(FWave{At,Forward.GetSafeNormal2D(),Radius});
}
void ABharatRoadNetwork::Tick(float Dt)
{
    Super::Tick(Dt);
    ToSample-=Dt; ToClosure-=Dt;
    if(ToSample<=0){
        ToSample=.5f; ++Sample;
        TArray<float> Values;
        for(const auto& N:Nodes){
            float Best=1;
            for(int32 i:N.Exits)if(Nodes.IsValidIndex(i))
                Best=FMath::Min(Best,Nodes[i].Block.IsValid()?1.f:Nodes[i].Pressure);
            Values.Add(Bharat::Pressure(N.Pressure,N.Queue,N.Exits.IsEmpty()?0.f:Best,N.Block.IsValid()));
        }
        for(int32 i=0;i<Nodes.Num();i++){ Nodes[i].Pressure=Values[i];Nodes[i].Queue=0; }
    }
    if(ToClosure<=0 && !Closures.IsEmpty() && !Nodes.IsEmpty()){
        ToClosure=FMath::FRandRange(13.f,23.f);
        auto& N=Nodes[FMath::RandHelper(Nodes.Num())];
        const auto Class=Closures[FMath::RandHelper(Closures.Num())];
        if(!Class || !N.AllowClosure || N.Footpath || N.Block.IsValid())return;
        FActorSpawnParameters Params;
        Params.SpawnCollisionHandlingOverride=ESpawnActorCollisionHandlingMethod::DontSpawnIfColliding;
        if(AActor* Obstacle=GetWorld()->SpawnActor<AActor>(Class,N.P,GetActorRotation(),Params)){
            N.Block=Obstacle; Obstacle->SetLifeSpan(FMath::FRandRange(8.f,17.f));
        }
    }
}

UBharatTrafficProcessor::UBharatTrafficProcessor()
{
    bAutoRegisterWithProcessingPhases=true;
    bRequiresGameThreadExecution=true;
    ExecutionFlags=(int32)EProcessorExecutionFlags::All;
    ProcessingPhase=EMassProcessingPhase::PrePhysics;
}
void UBharatTrafficProcessor::ConfigureQueries()
{
    Query.AddRequirement<FTransformFragment>(EMassFragmentAccess::ReadWrite);
    Query.AddRequirement<FBharatTrafficFragment>(EMassFragmentAccess::ReadWrite);
    Query.RegisterWithProcessor(*this);
}
namespace {
struct FBody { FVector P,V; float L,W; FMassEntityHandle ID; };
FVector2f SizeOfMode(EBharatMode K){
    switch(K){
        case EBharatMode::Bike:return {94,36};
        case EBharatMode::Auto:return {133,71};
        case EBharatMode::Taxi:return {219,89};
        case EBharatMode::Lorry:return {344,122};
        default:return {27,27};
    }
}
FIntPoint Bucket(FVector P){return {FMath::FloorToInt(P.X/1100.),FMath::FloorToInt(P.Y/1100.)};}
}
void UBharatTrafficProcessor::Execute(FMassEntityManager& Manager,FMassExecutionContext& Context)
{
    UWorld* World=Manager.GetWorld();
    if(!World)return;
    if(!Network.IsValid()){
        for(TActorIterator<ABharatRoadNetwork> It(World);It;++It){Network=*It;break;}
    }
    ABharatRoadNetwork* Roads=Network.Get();
    if(!Roads || Roads->Nodes.IsEmpty())return;
    const APawn* Hero=UGameplayStatics::GetPlayerPawn(World,0);
    const FVector Origin=Hero?Hero->GetActorLocation():FVector::ZeroVector;
    const float Dt=FMath::Min(Context.GetDeltaTimeSeconds(),.1f);
    TMap<FIntPoint,TArray<FBody>> Grid;
    auto Put=[&](const FBody& Body){Grid.FindOrAdd(Bucket(Body.P)).Add(Body);};
    if(Hero)Put({Origin,Hero->GetVelocity(),132,73,FMassEntityHandle()});
    for(const auto& N:Roads->Nodes)if(N.Block.IsValid())Put({N.P,FVector::ZeroVector,148,132,FMassEntityHandle()});
    Query.ForEachEntityChunk(Manager,Context,[&](FMassExecutionContext& C){
        const auto TR=C.GetFragmentView<FTransformFragment>();
        const auto A=C.GetFragmentView<FBharatTrafficFragment>();
        for(int32 i=0;i<C.GetNumEntities();i++){
            const auto& T=TR[i].GetTransform();
            const FVector2f S=SizeOfMode(A[i].Kind);
            Put({T.GetLocation(),T.GetRotation().GetForwardVector()*A[i].Speed,S.X,S.Y,C.GetEntity(i)});
        }
    });
    std::vector<Bharat::Relative> Near;
    Near.reserve(64);
    TArray<FVector> Horns;
    Query.ForEachEntityChunk(Manager,Context,[&](FMassExecutionContext& C){
        auto TR=C.GetMutableFragmentView<FTransformFragment>();
        auto Agents=C.GetMutableFragmentView<FBharatTrafficFragment>();
        for(int32 i=0;i<C.GetNumEntities();i++){
            auto& A=Agents[i];
            FTransform& T=TR[i].GetMutableTransform();
            const FVector P=T.GetLocation();
            const bool Walk=A.Kind==EBharatMode::Walker;
            const bool Narrow=Walk||A.Kind==EBharatMode::Bike||A.Kind==EBharatMode::Auto;
            if(Narrow)for(const auto& Wave:Roads->Waves){
                FVector D=P-Wave.Origin;
                if(D.SizeSquared()<FMath::Square(Wave.Radius)&&FVector::DotProduct(D.GetSafeNormal2D(),Wave.Direction)>.75){
                    A.YieldTime=1.1f;
                    A.YieldSide=FVector::CrossProduct(Wave.Direction,D).Z>=0?1.f:-1.f;
                    A.UntilUpdate=0;
                }
            }
            A.Think+=Dt; A.UntilUpdate-=Dt;
            if(A.UntilUpdate>0)continue;
            const float Step=FMath::Min(A.Think,.24f);
            A.Think=0; A.HornWait-=Step; A.YieldTime-=Step;
            const double D2=FVector::DistSquared2D(P,Origin);
            A.UntilUpdate=D2>144000000?.2f:D2>25000000?.066f:0.f;
            if(!Roads->Nodes.IsValidIndex(A.Goal))A.Goal=Roads->Nearest(P,Walk);
            if(A.Goal==INDEX_NONE)continue;
            auto& Old=Roads->Nodes[A.Goal];
            if(Old.Block.IsValid()&&Roads->Nodes.IsValidIndex(A.Previous)){
                const int32 Alt=Roads->Next(A.Previous,A.Goal);
                if(Alt!=INDEX_NONE)A.Goal=Alt;
            }
            const FVector GoalPos=Roads->Nodes[A.Goal].P;
            const bool Crossed=Roads->Nodes.IsValidIndex(A.Previous) &&
                FVector::DotProduct(GoalPos-P,(GoalPos-Roads->Nodes[A.Previous].P).GetSafeNormal2D())<72;
            if(Crossed||FVector::DistSquared2D(P,GoalPos)<FMath::Square(165.f)){
                const int32 Exit=Roads->Next(A.Goal,A.Previous);
                if(Exit!=INDEX_NONE){A.Previous=A.Goal;A.Goal=Exit;}
                else {A.Speed=0;continue;}
            }
            auto& Goal=Roads->Nodes[A.Goal];
            const FVector Start=Roads->Nodes.IsValidIndex(A.Previous)?Roads->Nodes[A.Previous].P:P;
            const FVector Line=(Goal.P-Start).GetSafeNormal2D();
            if(Line.IsNearlyZero())continue;
            const FVector Right=FVector::CrossProduct(FVector::UpVector,Line);
            const float Offset=FVector::DotProduct(P-Start,Right);
            const FVector2f Size=SizeOfMode(A.Kind);
            Near.clear();
            const FIntPoint Cell=Bucket(P);
            const int32 Range=Walk?1:3;
            for(int x=-Range;x<=Range;x++)for(int y=-Range;y<=Range;y++){
                const auto* BucketData=Grid.Find(Cell+FIntPoint(x,y));
                if(!BucketData)continue;
                for(const auto& B:*BucketData){
                    if(B.ID==C.GetEntity(i)||FMath::Abs(B.P.Z-P.Z)>230)continue;
                    const FVector D=B.P-P;
                    if(D.SizeSquared2D()>(Walk?640000.:10890000.))continue;
                    Near.push_back({float(D|Line),float(D|Right),B.L,B.W,float(B.V|Line),float(B.V|Right)});
                }
            }
            const auto Choice=Bharat::Choose({Size.X,Size.Y,A.Speed,A.Cruise,Offset,Goal.HalfWidth,Narrow},Near);
            const float Limit=FMath::Max(0.f,Goal.HalfWidth-Size.Y-15);
            float Side=Choice.Lateral;
            if(A.YieldTime>0&&Narrow&&!Choice.Brake){
                const float Wanted=(Walk?120.f:215.f)*A.YieldSide;
                bool Free=true;
                for(const auto& B:Near)if(FMath::Abs(B.Forward)<B.HalfLength+Size.X+80 && B.Right*Wanted>0 &&
                    FMath::Abs(B.Right)<Size.Y+B.HalfWidth+FMath::Abs(Wanted))Free=false;
                if(Free)Side=Wanted;
            }
            const float Target=Goal.Block.IsValid()?0:Choice.Speed;
            A.Speed=FMath::FInterpConstantTo(A.Speed,Target,Step,Choice.Brake?1030.f:Target<A.Speed?540.f:Walk?190.f:290.f);
            if(A.Speed<80 && !Walk && A.CountedSample!=Roads->Sample){++Goal.Queue;A.CountedSample=Roads->Sample;}
            if(!Walk&&Choice.Brake&&A.HornWait<=0){
                A.HornWait=FMath::FRandRange(2.f,6.f);
                if(Horns.Num()<3&&FMath::FRand()<.31f&&D2<16000000)Horns.Add(P);
            }
            float Shift=FMath::Clamp(Offset+Side,-Limit,Limit)-Offset;
            const float MaxShift=Step*(Walk?170.f:Narrow?320.f:140.f);
            Shift=FMath::Clamp(Shift,-MaxShift,MaxShift);
            const double Remaining=FMath::Max(0.,(Goal.P-P)|Line);
            FVector Travel=Line*FMath::Min(Remaining,double(A.Speed*Step))+Right*Shift;
            Travel.Z=(Goal.P.Z-P.Z)*FMath::Min(1.,A.Speed*Step/FMath::Max(1.,Remaining));
            T.AddToTranslation(Travel);
            if(!Travel.IsNearlyZero()){
                const FRotator Facing=FMath::RInterpTo(T.Rotator(),Travel.Rotation(),Step,6);
                T.SetRotation(Facing.Quaternion());
            }
        }
    });
    Roads->Waves.Reset();
    for(const FVector& At:Horns)Roads->OnTrafficHorn(At);
}
