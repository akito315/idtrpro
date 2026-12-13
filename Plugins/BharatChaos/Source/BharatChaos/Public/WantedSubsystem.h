#pragma once
#include "CoreMinimal.h"
#include "Subsystems/WorldSubsystem.h"
#include "GameFramework/Actor.h"
#include "WantedSubsystem.generated.h"

class APostProcessVolume;
class UMaterialInstanceDynamic;
class UMaterialInterface;
UCLASS()
class BHARATCHAOS_API ABharatDispatchPoint : public AActor
{
    GENERATED_BODY()
public:
    ABharatDispatchPoint();
    UPROPERTY(EditAnywhere,BlueprintReadOnly,Category="Dispatch") TSubclassOf<AActor> Unit;
    UPROPERTY(EditAnywhere,Category="Dispatch",meta=(ClampMin="1",ClampMax="3")) int32 RequiredPlates=2;
    UPROPERTY(EditAnywhere,Category="Dispatch") bool Roadblock=false;
    UPROPERTY(EditAnywhere,Category="Dispatch") float BoundsRadius=600;
    TWeakObjectPtr<AActor> Occupant;
};

USTRUCT(BlueprintType)
struct BHARATCHAOS_API FBharatBlip
{
    GENERATED_BODY()
    UPROPERTY(BlueprintReadOnly,Category="Map") FVector Local=FVector::ZeroVector;
    UPROPERTY(BlueprintReadOnly,Category="Map") float Yaw=0;
    UPROPERTY(BlueprintReadOnly,Category="Map") bool Roadblock=false;
};
DECLARE_DYNAMIC_MULTICAST_DELEGATE_TwoParams(FBharatWantedChanged,int32,Plates,float,Heat01);

UCLASS()
class BHARATCHAOS_API UWantedSubsystem : public UTickableWorldSubsystem
{
    GENERATED_BODY()
public:
    virtual TStatId GetStatId() const override;
    virtual void Tick(float Dt) override;
    virtual void Deinitialize() override;
    UPROPERTY(BlueprintAssignable,Category="Heat") FBharatWantedChanged OnWantedChanged;
    UPROPERTY(BlueprintReadOnly,Category="Heat") int32 Plates=0;
    UFUNCTION(BlueprintCallable,Category="Heat") void ReportImpact(float Impulse,float DamageValue);
    UFUNCTION(BlueprintCallable,Category="Heat") void ChangeHeat(float Amount);
    UFUNCTION(BlueprintCallable,Category="Heat") void SetScreenFX(APostProcessVolume* Volume,UMaterialInterface* Parent);
    UFUNCTION(BlueprintPure,Category="Map") FVector MapSpace(FVector Location,float RangeCm) const;
    UFUNCTION(BlueprintCallable,Category="Map") TArray<FBharatBlip> ReadBlips(float RangeCm) const;
private:
    void SpawnResponse();
    float Heat=0,Quiet=0,NextSpawn=0,Publish=0;
    bool Dirty=false;
    UPROPERTY(Transient) TObjectPtr<UMaterialInstanceDynamic> Overlay;
    TWeakObjectPtr<APostProcessVolume> FXVolume;
    TArray<TWeakObjectPtr<ABharatDispatchPoint>> Active;
};
