package dev.no_griefing.mixin;

import dev.no_griefing.NoGriefing;
import net.minecraft.world.entity.Mob;
import net.minecraft.world.entity.ai.goal.RemoveBlockGoal;
import org.spongepowered.asm.mixin.Final;
import org.spongepowered.asm.mixin.Mixin;
import org.spongepowered.asm.mixin.Shadow;
import org.spongepowered.asm.mixin.injection.At;
import org.spongepowered.asm.mixin.injection.Inject;
import org.spongepowered.asm.mixin.injection.callback.CallbackInfoReturnable;

/** Stops hostile users of RemoveBlockGoal (vanilla: zombie turtle-egg breaking). */
@Mixin(RemoveBlockGoal.class)
public abstract class RemoveBlockGoalMixin {
    @Shadow @Final private Mob removerMob;

    @Inject(method = "canUse", at = @At("HEAD"), cancellable = true)
    private void noGriefing$disableHostileBlockRemoval(CallbackInfoReturnable<Boolean> cir) {
        if (NoGriefing.isHostile(this.removerMob)) {
            cir.setReturnValue(false);
        }
    }
}
