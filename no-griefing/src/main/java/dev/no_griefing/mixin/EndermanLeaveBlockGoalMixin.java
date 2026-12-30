package dev.no_griefing.mixin;

import org.spongepowered.asm.mixin.Mixin;
import org.spongepowered.asm.mixin.injection.At;
import org.spongepowered.asm.mixin.injection.Inject;
import org.spongepowered.asm.mixin.injection.callback.CallbackInfoReturnable;

/** Stops all Endermen from placing carried blocks (including calm ones). */
@Mixin(targets = "net.minecraft.world.entity.monster.Enderman$EndermanLeaveBlockGoal")
public abstract class EndermanLeaveBlockGoalMixin {
    @Inject(method = "canUse", at = @At("HEAD"), cancellable = true)
    private void noGriefing$disableLeaveBlock(CallbackInfoReturnable<Boolean> cir) {
        cir.setReturnValue(false);
    }
}
