package dev.no_griefing.mixin;

import org.spongepowered.asm.mixin.Mixin;
import org.spongepowered.asm.mixin.injection.At;
import org.spongepowered.asm.mixin.injection.Inject;
import org.spongepowered.asm.mixin.injection.callback.CallbackInfoReturnable;

/**
 * Stops all Endermen from taking blocks.
 *
 * Vanilla EndermanTakeBlockGoal.canUse() has no anger check: calm Endermen are
 * the ones that actually steal blocks, so gating this on NoGriefing.isHostile
 * (which excludes calm NeutralMob) would leave the main requirement unmet.
 */
@Mixin(targets = "net.minecraft.world.entity.monster.Enderman$EndermanTakeBlockGoal")
public abstract class EndermanTakeBlockGoalMixin {
    @Inject(method = "canUse", at = @At("HEAD"), cancellable = true)
    private void noGriefing$disableTakeBlock(CallbackInfoReturnable<Boolean> cir) {
        cir.setReturnValue(false);
    }
}
