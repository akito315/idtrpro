#pragma once
#include "CoreMinimal.h"
#include "GameFramework/Character.h"
#include "GTAPlayerCharacter.generated.h"

class ATukTukChaosVehicle;
class UMotionWarpingComponent;
class UAnimMontage;

UENUM(BlueprintType)
enum class EBharatRideState : uint8 { Walking, Approach, PullDriver, Enter, Driving, Exit };

UCLASS()
class BHARATCHAOS_API AGTAPlayerCharacter : public ACharacter
{
    GENERATED_BODY()
public:
    AGTAPlayerCharacter();
    virtual void Tick(float Dt) override;
    UPROPERTY(VisibleAnywhere,BlueprintReadOnly,Category="Motion") TObjectPtr<UMotionWarpingComponent> Warp;
    UPROPERTY(EditAnywhere,Category="Motion") TObjectPtr<UAnimMontage> PullClip;
    UPROPERTY(EditAnywhere,Category="Motion") TObjectPtr<UAnimMontage> EnterClip;
    UPROPERTY(EditAnywhere,Category="Motion") TObjectPtr<UAnimMontage> ExitClip;
    UPROPERTY(BlueprintReadOnly,Category="Ride") EBharatRideState State=EBharatRideState::Walking;
    UPROPERTY(BlueprintReadOnly,Category="Ride") TObjectPtr<ATukTukChaosVehicle> Car;
    UFUNCTION(BlueprintCallable,Category="Ride") void Walk(FVector2D Axes);
    UFUNCTION(BlueprintCallable,Category="Ride") bool RequestEntry(ATukTukChaosVehicle* Candidate);
    UFUNCTION(BlueprintCallable,Category="Ride") bool RequestExit();
    UFUNCTION(BlueprintCallable,Category="Ride") void AnimationGate(EBharatRideState Expected);
    UFUNCTION(BlueprintCallable,Category="Ride") void CancelEntry();
    UFUNCTION(BlueprintImplementableEvent,Category="Ride") void OnRideChanged(EBharatRideState NewState);
    UFUNCTION(BlueprintImplementableEvent,Category="Motion") void PlayPartnerMotion(ACharacter* OtherDriver);
private:
    float Remaining=0;
    TWeakObjectPtr<AController> Pilot;
    FVector Backup=FVector::ZeroVector;
    FVector StepOut=FVector::ZeroVector;
    void Transition(EBharatRideState Next,UAnimMontage* Clip=nullptr);
    bool FindLanding(FVector& Out) const;
    void RestoreFeet(FVector Where);
};
