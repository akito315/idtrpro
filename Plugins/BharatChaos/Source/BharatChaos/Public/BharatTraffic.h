#pragma once
#include "CoreMinimal.h"
#include "GameFramework/Actor.h"
#include "MassProcessor.h"
#include "MassEntityQuery.h"
#include "MassEntityTraitBase.h"
#include "MassEntityTypes.h"
#include "ZoneGraphTypes.h"
#include "BharatTraffic.generated.h"

UENUM(BlueprintType)
enum class EBharatMode : uint8 { Bike, Auto, Taxi, Lorry, Walker };

USTRUCT()
struct BHARATCHAOS_API FBharatTrafficFragment : public FMassFragment
{
    GENERATED_BODY()
    EBharatMode Kind = EBharatMode::Auto;
    int32 Goal = INDEX_NONE, Previous = INDEX_NONE;
    uint32 CountedSample = 0;
    float Speed = 0, Cruise = 950, HornWait = 0, YieldTime = 0, YieldSide = 0;
    float UntilUpdate = 0, Think = 0;
};

UCLASS(meta=(DisplayName="Bharat street traffic"))
class BHARATCHAOS_API UBharatTrafficTrait : public UMassEntityTraitBase
{
    GENERATED_BODY()
public:
    UPROPERTY(EditAnywhere, Category="Traffic") EBharatMode Kind = EBharatMode::Auto;
    UPROPERTY(EditAnywhere, Category="Traffic",meta=(ClampMin="1")) float Cruise = 950;
    virtual void BuildTemplate(FMassEntityTemplateBuildContext& BuildContext,const UWorld& World) const override;
};

USTRUCT(BlueprintType)
struct BHARATCHAOS_API FBharatJunction
{
    GENERATED_BODY()
    UPROPERTY(EditAnywhere,BlueprintReadWrite,Category="Road",meta=(MakeEditWidget="true")) FVector Local = FVector::ZeroVector;
    UPROPERTY(EditAnywhere,BlueprintReadWrite,Category="Road") TArray<int32> Exits;
    UPROPERTY(EditAnywhere,BlueprintReadWrite,Category="Road") float HalfWidth = 390;
    UPROPERTY(EditAnywhere,BlueprintReadWrite,Category="Road") bool Footpath = false;
    UPROPERTY(EditAnywhere,BlueprintReadWrite,Category="Road") bool AllowClosure = false;
    UPROPERTY(VisibleAnywhere,BlueprintReadOnly,Category="Road") FVector P = FVector::ZeroVector;
    FZoneGraphLaneHandle Lane;
    float Pressure = 0;
    int32 Queue = 0;
    TWeakObjectPtr<AActor> Block;
};

UCLASS()
class BHARATCHAOS_API ABharatRoadNetwork : public AActor
{
    GENERATED_BODY()
public:
    ABharatRoadNetwork();
    UPROPERTY(EditAnywhere,BlueprintReadOnly,Category="Road") TArray<FBharatJunction> Nodes;
    UPROPERTY(EditAnywhere,Category="Road") FZoneGraphTagFilter VehicleFilter;
    UPROPERTY(EditAnywhere,Category="Road") FZoneGraphTagFilter PedestrianFilter;
    UPROPERTY(EditAnywhere,Category="Road") TArray<TSubclassOf<AActor>> Closures;
    UFUNCTION(BlueprintCallable,Category="Road") void SnapNodes();
    UFUNCTION(BlueprintCallable,Category="Road") void Pulse(FVector At,FVector Forward,float Radius);
    UFUNCTION(BlueprintImplementableEvent,Category="Road") void OnTrafficHorn(FVector At);
    int32 Nearest(FVector At,bool Walker) const;
    int32 Next(int32 Here,int32 Previous) const;
    struct FWave { FVector Origin, Direction; float Radius; };
    TArray<FWave> Waves;
    uint32 Sample=1;
    virtual void BeginPlay() override;
    virtual void Tick(float DeltaSeconds) override;
private:
    float ToSample = 0, ToClosure = 6;
};

UCLASS()
class BHARATCHAOS_API UBharatTrafficProcessor : public UMassProcessor
{
    GENERATED_BODY()
public:
    UBharatTrafficProcessor();
protected:
    virtual void ConfigureQueries() override;
    virtual void Execute(FMassEntityManager& Manager, FMassExecutionContext& Context) override;
private:
    TWeakObjectPtr<ABharatRoadNetwork> Network;
    FMassEntityQuery Query;
};
