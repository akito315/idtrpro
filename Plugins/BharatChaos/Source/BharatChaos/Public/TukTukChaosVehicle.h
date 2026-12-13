#pragma once
#include "CoreMinimal.h"
#include "WheeledVehiclePawn.h"
#include "ChaosVehicleWheel.h"
#include "TukTukChaosVehicle.generated.h"

class UNiagaraSystem;
class USoundBase;
class UAudioComponent;
class AGTAPlayerCharacter;
class ACharacter;

UCLASS()
class BHARATCHAOS_API UBharatFrontWheel : public UChaosVehicleWheel
{
    GENERATED_BODY()
public:
    UBharatFrontWheel();
};
UCLASS()
class BHARATCHAOS_API UBharatRearWheel : public UChaosVehicleWheel
{
    GENERATED_BODY()
public:
    UBharatRearWheel();
};

UCLASS()
class BHARATCHAOS_API ATukTukChaosVehicle : public AWheeledVehiclePawn
{
    GENERATED_BODY()
public:
    ATukTukChaosVehicle();
    virtual void BeginPlay() override;
    virtual void Tick(float Dt) override;
    UPROPERTY(EditAnywhere,BlueprintReadWrite,Category="Seat") TObjectPtr<ACharacter> DriverNPC;
    UPROPERTY(BlueprintReadOnly,Category="Seat") TObjectPtr<AGTAPlayerCharacter> Rider;
    TWeakObjectPtr<AGTAPlayerCharacter> Reservation;
    UPROPERTY(EditAnywhere,Category="Sound") TObjectPtr<UNiagaraSystem> HornFX;
    UPROPERTY(EditAnywhere,Category="Sound") TObjectPtr<USoundBase> HornSound;
    UPROPERTY(EditAnywhere,Category="Sound") float HornRange=1900;
    UPROPERTY(EditAnywhere,Category="Physics") float RaiseCOM=19;
    UPROPERTY(EditAnywhere,Category="Damage") float PanelImpulse=255000;
    UPROPERTY(BlueprintReadOnly,Category="Damage") float Dent=0;
    UPROPERTY(BlueprintReadOnly,Category="Physics") bool RearLift=false;
    UPROPERTY(BlueprintReadOnly,Category="Physics") float RollDegrees=0;
    UFUNCTION(BlueprintCallable,Category="Actions") void Honk();
    UFUNCTION(BlueprintCallable,Category="Actions") void Leave();
    UFUNCTION(BlueprintCallable,Category="Actions") void Drive(float Throttle,float Steer,float Brake,bool Handbrake);
    UFUNCTION(BlueprintPure,Category="Seat") FTransform SeatPoint(FName Socket) const;
    UFUNCTION(BlueprintImplementableEvent,Category="Damage") void OnCrash(FVector Where,float Severity);
private:
    float Cooldown=0,LastCrash=-1;
    TWeakObjectPtr<UAudioComponent> Voice;
    UFUNCTION() void Impact(UPrimitiveComponent* Component,AActor* Other,UPrimitiveComponent* OtherComp,
        FVector Impulse,const FHitResult& Hit);
};
