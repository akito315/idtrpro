#include "GTAPlayerCharacter.h"
#include "TukTukChaosVehicle.h"
#include "WantedSubsystem.h"
#include "MotionWarpingComponent.h"
#include "Animation/AnimMontage.h"
#include "Components/CapsuleComponent.h"
#include "Components/SkeletalMeshComponent.h"
#include "GameFramework/CharacterMovementComponent.h"
#include "GameFramework/Controller.h"
#include "Engine/World.h"

AGTAPlayerCharacter::AGTAPlayerCharacter()
{
    PrimaryActorTick.bCanEverTick=true;
    Warp=CreateDefaultSubobject<UMotionWarpingComponent>(TEXT("DoorWarp"));
    bUseControllerRotationYaw=false;
    auto* Move=GetCharacterMovement();
    Move->bOrientRotationToMovement=true; Move->RotationRate=FRotator(0,525,0);
    Move->MaxWalkSpeed=450;Move->MaxAcceleration=1450;Move->BrakingDecelerationWalking=1280;
}
void AGTAPlayerCharacter::Walk(FVector2D Axes)
{
    if(State!=EBharatRideState::Walking||!Controller)return;
    FVector Forward=FRotator(0,Controller->GetControlRotation().Yaw,0).Vector();
    AddMovementInput(Forward,Axes.Y);
    AddMovementInput(FVector::CrossProduct(FVector::UpVector,Forward),Axes.X);
}
void AGTAPlayerCharacter::Transition(EBharatRideState Next,UAnimMontage* Clip)
{
    State=Next; Remaining=Next==EBharatRideState::Approach?5.f:.25f;
    if(Clip){
        const float Duration=PlayAnimMontage(Clip);
        if(Duration>0)Remaining=Duration+.3f;
    }
    OnRideChanged(State);
}
bool AGTAPlayerCharacter::RequestEntry(ATukTukChaosVehicle* Candidate)
{
    if(State!=EBharatRideState::Walking||!IsValid(Candidate)||!Controller||
       Candidate->Reservation.IsValid()||Candidate->Rider||Candidate->IsPlayerControlled()||
       Candidate->GetVelocity().Size()>85||FVector::Dist(GetActorLocation(),Candidate->GetActorLocation())>525)return false;
    for(FName Socket:{FName("door"),FName("seat"),FName("exit_l"),FName("exit_r")})
        if(!Candidate->GetMesh()->DoesSocketExist(Socket))return false;
    Car=Candidate; Car->Reservation=this; Pilot=Controller; Backup=GetActorLocation();
    Transition(EBharatRideState::Approach);return true;
}
bool AGTAPlayerCharacter::FindLanding(FVector& Out) const
{
    if(!IsValid(Car))return false;
    float Radius,Half;
    GetCapsuleComponent()->GetScaledCapsuleSize(Radius,Half);
    FCollisionQueryParams Trace;Trace.AddIgnoredActor(this);
    for(FName Name:{FName("exit_l"),FName("exit_r")}){
        const FVector Test=Car->SeatPoint(Name).GetLocation();
        FHitResult Floor;
        if(!GetWorld()->LineTraceSingleByChannel(Floor,Test+FVector::UpVector*80,Test-FVector::UpVector*210,ECC_Visibility,Trace))continue;
        if(Floor.ImpactNormal.Z<.67||Floor.GetActor()==Car.Get())continue;
        const FVector Destination=Floor.ImpactPoint+FVector::UpVector*(Half+3);
        if(!GetWorld()->OverlapBlockingTestByChannel(Destination,FQuat::Identity,ECC_Pawn,
           FCollisionShape::MakeCapsule(Radius,Half),Trace)){
            Out=Destination;return true;
        }
    }
    return false;
}
void AGTAPlayerCharacter::Tick(float Dt)
{
    Super::Tick(Dt);
    if(State==EBharatRideState::Walking)return;
    if(!IsValid(Car)||!Pilot.IsValid()){
        RestoreFeet(Backup);return;
    }
    if(State==EBharatRideState::Driving){
        FVector Safe;
        if(Car->GetVelocity().Size()<80&&FindLanding(Safe))Backup=Safe;
        return;
    }
    Remaining-=Dt;
    if(State!=EBharatRideState::Exit && (Car->GetVelocity().Size()>135 || Car->Reservation.Get()!=this)){
        CancelEntry();return;
    }
    if(State==EBharatRideState::Approach){
        const FTransform Door=Car->SeatPoint(TEXT("door"));
        const FVector Delta=Door.GetLocation()-GetActorLocation();
        if(Remaining<=0){CancelEntry();return;}
        if(Delta.Size2D()>52){AddMovementInput(Delta.GetSafeNormal2D(),1);return;}
        GetCharacterMovement()->StopMovementImmediately();
        SetActorRotation(FRotator(0,Door.Rotator().Yaw,0));
        Warp->AddOrUpdateWarpTargetFromTransform(TEXT("Door"),Door);
        Warp->AddOrUpdateWarpTargetFromTransform(TEXT("Seat"),Car->SeatPoint(TEXT("seat")));
        if(IsValid(Car->DriverNPC)){
            if(!FindLanding(StepOut)){CancelEntry();return;}
            PlayPartnerMotion(Car->DriverNPC);
            Transition(EBharatRideState::PullDriver,PullClip);
        }else Transition(EBharatRideState::Enter,EnterClip);
    }else if(Remaining<=0){
        AnimationGate(State); // Fallback for missing assets or skipped notifies.
    }
}
void AGTAPlayerCharacter::AnimationGate(EBharatRideState Expected)
{
    if(State!=Expected||!IsValid(Car)||!Pilot.IsValid())return;
    if(State==EBharatRideState::PullDriver){
        if(!FindLanding(StepOut)){CancelEntry();return;}
        if(ACharacter* NPC=Car->DriverNPC;IsValid(NPC)){
            NPC->DetachFromActor(FDetachmentTransformRules::KeepWorldTransform);
            NPC->SetActorLocation(StepOut,false,nullptr,ETeleportType::TeleportPhysics);
            NPC->SetActorEnableCollision(true);
            NPC->GetCharacterMovement()->SetMovementMode(MOVE_Walking);
            Car->DriverNPC=nullptr;
            if(auto* Wanted=GetWorld()->GetSubsystem<UWantedSubsystem>())Wanted->ChangeHeat(36);
        }
        Transition(EBharatRideState::Enter,EnterClip);
    }else if(State==EBharatRideState::Enter){
        if(Car->IsPlayerControlled()||Car->Reservation.Get()!=this){CancelEntry();return;}
        GetCharacterMovement()->DisableMovement();SetActorEnableCollision(false);
        AttachToComponent(Car->GetMesh(),FAttachmentTransformRules::SnapToTargetNotIncludingScale,TEXT("seat"));
        Car->Rider=this;
        Pilot->Possess(Car);
        if(Pilot->GetPawn()!=Car.Get()){RestoreFeet(Backup);return;}
        Transition(EBharatRideState::Driving);
    }else if(State==EBharatRideState::Exit){
        if(!FindLanding(StepOut)){
            AttachToComponent(Car->GetMesh(),FAttachmentTransformRules::SnapToTargetNotIncludingScale,TEXT("seat"));
            Transition(EBharatRideState::Driving);return;
        }
        RestoreFeet(StepOut);
    }
}
bool AGTAPlayerCharacter::RequestExit()
{
    if(State!=EBharatRideState::Driving||!IsValid(Car)||Car->GetVelocity().Size()>80||!FindLanding(StepOut))return false;
    Car->Drive(0,0,1,true);
    DetachFromActor(FDetachmentTransformRules::KeepWorldTransform);
    Warp->AddOrUpdateWarpTargetFromTransform(TEXT("Exit"),FTransform(GetActorRotation(),StepOut));
    Transition(EBharatRideState::Exit,ExitClip);return true;
}
void AGTAPlayerCharacter::RestoreFeet(FVector Where)
{
    StopAnimMontage();
    if(IsValid(Car)){
        if(Car->Rider==this)Car->Rider=nullptr;
        if(Car->Reservation.Get()==this)Car->Reservation.Reset();
    }
    DetachFromActor(FDetachmentTransformRules::KeepWorldTransform);
    SetActorLocationAndRotation(Where,FRotator(0,GetActorRotation().Yaw,0),false,nullptr,ETeleportType::TeleportPhysics);
    SetActorEnableCollision(true);
    if(Pilot.IsValid()&&Pilot->GetPawn()!=this)Pilot->Possess(this);
    GetCharacterMovement()->SetMovementMode(MOVE_Walking);
    Car=nullptr;Pilot.Reset();Transition(EBharatRideState::Walking);
}
void AGTAPlayerCharacter::CancelEntry()
{
    if(State==EBharatRideState::Approach||State==EBharatRideState::Enter||State==EBharatRideState::PullDriver)
        RestoreFeet(State==EBharatRideState::Approach?GetActorLocation():Backup);
}
