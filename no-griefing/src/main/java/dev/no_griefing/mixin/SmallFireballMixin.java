package dev.no_griefing.mixin;

import dev.no_griefing.NoGriefing;
import net.minecraft.core.BlockPos;
import net.minecraft.world.entity.projectile.hurtingprojectile.SmallFireball;
import net.minecraft.world.level.Level;
import net.minecraft.world.level.block.state.BlockState;
import org.spongepowered.asm.mixin.Mixin;
import org.spongepowered.asm.mixin.injection.At;
import org.spongepowered.asm.mixin.injection.Redirect;

/** Prevents hostile-owned fireballs from placing fire; player fire charges are unchanged. */
@Mixin(SmallFireball.class)
public abstract class SmallFireballMixin {
    @Redirect(
        method = "onHitBlock",
        at = @At(value = "INVOKE", target = "Lnet/minecraft/world/level/Level;setBlockAndUpdate(Lnet/minecraft/core/BlockPos;Lnet/minecraft/world/level/block/state/BlockState;)Z")
    )
    private boolean noGriefing$disableHostileFirePlacement(Level level, BlockPos pos, BlockState state) {
        SmallFireball self = (SmallFireball) (Object) this;
        if (NoGriefing.isHostile(self)) {
            return false;
        }
        return level.setBlockAndUpdate(pos, state);
    }
}
