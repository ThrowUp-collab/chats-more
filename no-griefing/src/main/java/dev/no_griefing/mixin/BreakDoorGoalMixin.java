package dev.no_griefing.mixin;

import dev.no_griefing.NoGriefing;
import net.minecraft.world.entity.Mob;
import net.minecraft.world.entity.ai.goal.BreakDoorGoal;
import net.minecraft.world.entity.ai.goal.DoorInteractGoal;
import org.spongepowered.asm.mixin.Mixin;
import org.spongepowered.asm.mixin.Shadow;
import org.spongepowered.asm.mixin.injection.At;
import org.spongepowered.asm.mixin.injection.Inject;
import org.spongepowered.asm.mixin.injection.callback.CallbackInfoReturnable;

/** Stops hostile mobs from breaking doors, without disabling door opening or attacks. */
@Mixin(DoorInteractGoal.class)
public abstract class BreakDoorGoalMixin {
    @Shadow
    protected Mob mob;

    @Inject(method = "canUse", at = @At("HEAD"), cancellable = true)
    private void noGriefing$disableHostileDoorBreaking(CallbackInfoReturnable<Boolean> cir) {
        // BreakDoorGoal calls this superclass method before its own gamerule
        // check. Only BreakDoorGoal is affected; OpenDoorGoal is not.
        if ((Object) this instanceof BreakDoorGoal && NoGriefing.isHostile(this.mob)) {
            cir.setReturnValue(false);
        }
    }
}
