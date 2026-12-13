#include "TukTukChaosVehicle.h"
#include "GTAPlayerCharacter.h"
#include "BharatTraffic.h"
#include "WantedSubsystem.h"
#include "ChaosWheeledVehicleMovementComponent.h"
#include "Components/SkeletalMeshComponent.h"
#include "Components/StaticMeshComponent.h"
#include "Components/AudioComponent.h"
#include "Sound/SoundBase.h"
#include "GameFramework/Character.h"
#include "Camera/PlayerCameraManager.h"
#include "NiagaraFunctionLibrary.h"
#include "NiagaraSystem.h"
#include "Kismet/GameplayStatics.h"
#include "Perception/AISense_Hearing.h"
#include "GeometryCollection/GeometryCollectionComponent.h"
#include "Field/FieldSystemObjects.h"
#include "EngineUtils.h"

UBharatFrontWheel::UBharatFrontWheel()
{
    AxleType=EAxleType::Front;WheelRadius=24;WheelWidth=11;WheelMass=9;
    bAffectedBySteering=true;bAffectedByEngine=false;bAffectedByHandbrake=false;
    MaxSteerAngle=33;FrictionForceMultiplier=1.85f;
    SuspensionMaxRaise=8;SuspensionMaxDrop=12;
    SpringRate=205;SuspensionDampingRatio=.55f;MaxBrakeTorque=620;
}
UBharatRearWheel::UBharatRearWheel()
{
    AxleType=EAxleType::Rear;WheelRadius=24;WheelWidth=12;WheelMass=10;
    bAffectedByEngine=true;bAffectedBySteering=false;bAffectedByHandbrake=true;
    FrictionForceMultiplier=1.92f;SuspensionMaxRaise=8;SuspensionMaxDrop=13;
    SpringRate=230;SuspensionDampingRatio=.56f;MaxBrakeTorque=475;
    MaxHandBrakeTorque=770;RollbarScaling=.12f;
}
ATukTukChaosVehicle::ATukTukChaosVehicle()
{
    PrimaryActorTick.bCanEverTick=true;
    auto* Move=CastChecked<UChaosWheeledVehicleMovementComponent>(GetVehicleMovementComponent());
    Move->Mass=455;
    Move->WheelSetups.SetNum(3);
    Move->WheelSetups[0].WheelClass=UBharatFrontWheel::StaticClass();
    Move->WheelSetups[0].BoneName=TEXT("wheel_f");
    Move->WheelSetups[1].WheelClass=UBharatRearWheel::StaticClass();
    Move->WheelSetups[1].BoneName=TEXT("wheel_rl");
    Move->WheelSetups[2].WheelClass=UBharatRearWheel::StaticClass();
    Move->WheelSetups[2].BoneName=TEXT("wheel_rr");
    Move->DifferentialSetup.DifferentialType=EVehicleDifferential::RearWheelDrive;
    Move->EngineSetup.MaxTorque=38;Move->EngineSetup.MaxRPM=6200;
}
void ATukTukChaosVehicle::BeginPlay()
{
    Super::BeginPlay();
    if(GetMesh()->GetSkeletalMeshAsset()==nullptr){UE_LOG(LogTemp,Warning,TEXT("TukTuk requires a skeletal mesh"));return;}
    GetMesh()->SetCenterOfMass(FVector(0,0,RaiseCOM));
    GetMesh()->SetNotifyRigidBodyCollision(true);
    GetMesh()->OnComponentHit.AddDynamic(this,&ATukTukChaosVehicle::Impact);
}
void ATukTukChaosVehicle::Drive(float Throttle,float Steer,float Brake,bool Handbrake)
{
    auto* M=GetVehicleMovementComponent();
    M->SetThrottleInput(FMath::Clamp(Throttle,0.f,1.f));
    M->SetSteeringInput(FMath::Clamp(Steer,-1.f,1.f));
    M->SetBrakeInput(FMath::Clamp(Brake,0.f,1.f)); M->SetHandbrakeInput(Handbrake);
}
void ATukTukChaosVehicle::Tick(float Dt)
{
    Super::Tick(Dt);Cooldown-=Dt;
    if(auto* Move=Cast<UChaosWheeledVehicleMovementComponent>(GetVehicleMovementComponent())){
        if(Move->Wheels.Num()==3){
            const bool L=Move->GetWheelState(1).bInContact,R=Move->GetWheelState(2).bInContact;
            RearLift=L!=R;
        }
    }
    RollDegrees=GetActorRotation().Roll;
    if(Voice.IsValid()&&Voice->IsPlaying()){
        if(auto* Listener=UGameplayStatics::GetPlayerCameraManager(this,0)){
            const FVector Ray=(Listener->GetCameraLocation()-GetActorLocation()).GetSafeNormal();
            const FVector Ear=UGameplayStatics::GetPlayerPawn(this,0)?UGameplayStatics::GetPlayerPawn(this,0)->GetVelocity():FVector::ZeroVector;
            const double Closing=FVector::DotProduct(GetVelocity()-Ear,Ray);
            const float Ratio=FMath::Clamp(34300./FMath::Max(1.,34300.-Closing),.72,1.36);
            Voice->SetFloatParameter(TEXT("DopplerRatio"),Ratio);
        }
    }
}
FTransform ATukTukChaosVehicle::SeatPoint(FName Socket) const
{
    return GetMesh()->GetSocketTransform(Socket,RTS_World);
}
void ATukTukChaosVehicle::Leave(){if(IsValid(Rider.Get()))Rider->RequestExit();}
void ATukTukChaosVehicle::Honk()
{
    if(Cooldown>0)return;
    Cooldown=.85f;
    FVector At=GetActorLocation()+GetActorForwardVector()*124;
    if(HornFX)UNiagaraFunctionLibrary::SpawnSystemAtLocation(this,HornFX,At,GetActorRotation());
    if(HornSound)Voice=UGameplayStatics::SpawnSoundAttached(HornSound,GetMesh(),TEXT("horn"));
    UAISense_Hearing::ReportNoiseEvent(this,At,1.f,this,HornRange,TEXT("Horn"));
    for(TActorIterator<ABharatRoadNetwork> It(GetWorld());It;++It)It->Pulse(At,GetActorForwardVector(),HornRange);
}
static void Fracture(AActor* Actor,FVector At,float Power)
{
    TInlineComponentArray<UGeometryCollectionComponent*> Collections(Actor);
    for(auto* GC:Collections){
        auto* Falloff=NewObject<URadialFalloff>(GC);
        Falloff->SetRadialFalloff(Power,0.f,1.f,0.f,130.f,At,EFieldFalloffType::Field_FallOff_Linear);
        GC->ApplyPhysicsField(true,EGeometryCollectionPhysicsTypeEnum::Chaos_ExternalClusterStrain,nullptr,Falloff);
    }
}
void ATukTukChaosVehicle::Impact(UPrimitiveComponent*,AActor* Other,UPrimitiveComponent*,
    FVector Impulse,const FHitResult& Hit)
{
    if(!IsValid(Other)||Other==this||Hit.ImpactNormal.Z>.78)return;
    const float Now=GetWorld()->GetTimeSeconds(),J=Impulse.Size();
    if(J<90000||Now-LastCrash<.32f)return;
    LastCrash=Now;
    float Severity=FMath::Clamp((J-90000.f)/450000.f,0.f,1.f);
    Dent=FMath::Clamp(Dent+.46f*Severity,0.f,1.f);
    GetMesh()->SetMorphTarget(TEXT("Dent"),Dent);
    const bool Vendor=Other->ActorHasTag(TEXT("Vendor"));
    if(J>PanelImpulse){
        Fracture(this,Hit.ImpactPoint,Severity*12000);
        if(Vendor)Fracture(Other,Hit.ImpactPoint,Severity*16000);
        TInlineComponentArray<UStaticMeshComponent*> Panels(this);
        for(auto* Panel:Panels){
            if(!Panel->ComponentHasTag(TEXT("LoosePanel"))||Panel->IsSimulatingPhysics()||
                FVector::DistSquared(Panel->GetComponentLocation(),Hit.ImpactPoint)>22500)continue;
            Panel->DetachFromComponent(FDetachmentTransformRules::KeepWorldTransform);
            Panel->SetCollisionEnabled(ECollisionEnabled::QueryAndPhysics);
            Panel->SetSimulatePhysics(true); Panel->AddImpulse(Hit.ImpactNormal*200+FVector::UpVector*105,NAME_None,true);
            break;
        }
    }
    if(IsPlayerControlled()){
        if(auto* Wanted=GetWorld()->GetSubsystem<UWantedSubsystem>())
            Wanted->ReportImpact(J,Vendor&&J>PanelImpulse?670.f:110.f*Severity);
    }
    OnCrash(Hit.ImpactPoint,Severity);
}
