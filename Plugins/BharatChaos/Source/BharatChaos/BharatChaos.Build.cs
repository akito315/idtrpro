using UnrealBuildTool;
public class BharatChaos : ModuleRules
{
    public BharatChaos(ReadOnlyTargetRules Target) : base(Target)
    {
        PCHUsage = PCHUsageMode.UseExplicitOrSharedPCHs;
        PublicDependencyModuleNames.AddRange(new[] {
            "Core","CoreUObject","Engine","InputCore","AIModule","PhysicsCore","UMG",
            "MassEntity","MassCommon","MassSpawner","ZoneGraph","ChaosVehicles",
            "GeometryCollectionEngine","Niagara","MotionWarping"
        });
        PrivateDependencyModuleNames.AddRange(new[] { "Chaos","FieldSystemEngine","RenderCore" });
    }
}
