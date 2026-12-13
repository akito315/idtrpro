#include "WantedSubsystem.h"
#include "TrafficKernel.h"
#include "EngineUtils.h"
#include "Engine/LocalPlayer.h"
#include "Engine/GameViewportClient.h"
#include "Engine/PostProcessVolume.h"
#include "Materials/MaterialInstanceDynamic.h"
#include "Components/SceneComponent.h"
#include "SceneView.h"
#include "ConvexVolume.h"
#include "GameFramework/PlayerController.h"
#include "GameFramework/Pawn.h"

ABharatDispatchPoint::ABharatDispatchPoint()
{
    SetRootComponent(CreateDefaultSubobject<USceneComponent>(TEXT("Point")));
}
TStatId UWantedSubsystem::GetStatId() const
{
    RETURN_QUICK_DECLARE_CYCLE_STAT(UWantedSubsystem,STATGROUP_Tickables);
}
void UWantedSubsystem::ReportImpact(float Impulse,float DamageValue)
{
    ChangeHeat(Bharat::Heat(Impulse,DamageValue));
}
void UWantedSubsystem::ChangeHeat(float Amount)
{
    if(!FMath::IsFinite(Amount)||Amount==0)return;
    if(Amount>0)Quiet=12;
    Heat=FMath::Clamp(Heat+Amount,0.f,100.f);
    Dirty=true;
    const int32 NewPlates=Bharat::Plates(Heat);
    if(NewPlates!=Plates){Plates=NewPlates; Publish=0;NextSpawn=FMath::Min(NextSpawn,1.f);}
}
void UWantedSubsystem::SetScreenFX(APostProcessVolume* Volume,UMaterialInterface* Parent)
{
    if(FXVolume.IsValid()&&Overlay){
        FXVolume->Settings.WeightedBlendables.Array.RemoveAll([this](const FWeightedBlendable& Entry){
            return Entry.Object.Get()==Overlay.Get();
        });
    }
    FXVolume=Volume;Overlay=nullptr;
    if(IsValid(Volume)&&IsValid(Parent)){
        Overlay=UMaterialInstanceDynamic::Create(Parent,this);
        Volume->Settings.WeightedBlendables.Array.Add(FWeightedBlendable(1.f,Overlay.Get()));
        Dirty=true;
    }
}
void UWantedSubsystem::Deinitialize()
{
    SetScreenFX(nullptr,nullptr);
    Active.Reset();
    Super::Deinitialize();
}
void UWantedSubsystem::Tick(float Dt)
{
    if(!GetWorld()->IsGameWorld())return;
    Quiet-=Dt;Publish-=Dt;NextSpawn-=Dt;
    if(Quiet<=0&&Heat>0)ChangeHeat(-1.6f*Dt);
    if(Dirty && Publish<=0){
        Dirty=false;Publish=.1f;
        if(Overlay)Overlay->SetScalarParameterValue(TEXT("Heat01"),Heat*.01f);
        OnWantedChanged.Broadcast(Plates,Heat*.01f);
    }
    Active.RemoveAll([](const auto& P){return !P.IsValid()||!P->Occupant.IsValid();});
    if(!Plates){
        for(auto& P:Active)if(P->Occupant.IsValid())P->Occupant->SetLifeSpan(3.f);
        Active.Reset();
    }else if(NextSpawn<=0 && Active.Num()<Plates+1){
        NextSpawn=FMath::Max(3.f,9.f-Plates); SpawnResponse();
    }
}
void UWantedSubsystem::SpawnResponse()
{
    auto* PC=GetWorld()->GetFirstPlayerController();
    auto* LP=PC?PC->GetLocalPlayer():nullptr;
    if(!LP || !LP->ViewportClient || !LP->ViewportClient->Viewport || !PC->GetPawn())return;
    FSceneViewProjectionData Projection;
    if(!LP->GetProjectionData(LP->ViewportClient->Viewport,Projection))return;
    FConvexVolume Frustum;
    GetViewFrustumBounds(Frustum,Projection.ComputeViewProjectionMatrix(),true);
    const FVector Origin=PC->GetPawn()->GetActorLocation();
    const FVector Along=PC->GetPawn()->GetActorForwardVector();
    const bool WantBarrier=Plates>=3 && Active.Num()%3==1;
    ABharatDispatchPoint* Pick=nullptr;
    double Best=MAX_dbl;
    for(TActorIterator<ABharatDispatchPoint> It(GetWorld());It;++It){
        auto& Point=**It;
        if(!Point.Unit||Point.RequiredPlates>Plates||Point.Occupant.IsValid()||(Point.Roadblock&&Plates<3))continue;
        const FVector Q=Point.GetActorLocation(),Delta=Q-Origin;
        const double Dist=Delta.Size();
        if(Dist<3200||Dist>14000||Frustum.IntersectSphere(Q,FMath::Max(150.f,Point.BoundsRadius)))continue;
        double Score=FMath::Abs(Dist-7400.)+(WantBarrier!=Point.Roadblock?6000.:0.);
        Score+=Point.Roadblock?-(Delta|Along)*.25:(Delta|Along)*.11;
        for(const auto& Used:Active)if(Used.IsValid()&&FVector::DistSquared(Q,Used->GetActorLocation())<9000000)Score+=9000;
        if(Score<Best){Best=Score;Pick=&Point;}
    }
    if(!Pick)return;
    FActorSpawnParameters Params;
    Params.SpawnCollisionHandlingOverride=ESpawnActorCollisionHandlingMethod::DontSpawnIfColliding;
    if(auto* Unit=GetWorld()->SpawnActor<AActor>(Pick->Unit,Pick->GetActorLocation(),Pick->GetActorRotation(),Params)){
        Pick->Occupant=Unit; Unit->SetLifeSpan(55); Active.Add(Pick);
    }
}
FVector UWantedSubsystem::MapSpace(FVector Location,float RangeCm) const
{
    const auto* PC=GetWorld()->GetFirstPlayerController();
    if(!PC||!PC->GetPawn())return FVector::ZeroVector;
    const FRotator Frame(0,PC->GetControlRotation().Yaw,0);
    const FVector D=Frame.UnrotateVector(Location-PC->GetPawn()->GetActorLocation());
    return FVector(D.Y,-D.X,D.Z)/FMath::Max(1.f,RangeCm);
}
TArray<FBharatBlip> UWantedSubsystem::ReadBlips(float RangeCm) const
{
    TArray<FBharatBlip> Result;
    const auto* PC=GetWorld()->GetFirstPlayerController();
    if(!PC||!PC->GetPawn())return Result;
    for(const auto& Point:Active){
        if(!Point.IsValid()||!Point->Occupant.IsValid())continue;
        const auto* Actor=Point->Occupant.Get();
        FBharatBlip Mark;Mark.Roadblock=Point->Roadblock;
        Mark.Local=MapSpace(Actor->GetActorLocation(),RangeCm);
        Mark.Yaw=FRotator::NormalizeAxis(Actor->GetActorRotation().Yaw-PC->GetControlRotation().Yaw);
        if(Mark.Local.SizeSquared2D()<=1)Result.Add(Mark);
    }
    return Result;
}
