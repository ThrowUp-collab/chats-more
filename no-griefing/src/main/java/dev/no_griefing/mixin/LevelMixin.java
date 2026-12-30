package dev.no_griefing.mixin;

import dev.no_griefing.NoGriefing;
import net.minecraft.core.BlockPos;
import net.minecraft.world.entity.Entity;
import net.minecraft.world.level.Level;
import org.spongepowered.asm.mixin.Mixin;
import org.spongepowered.asm.mixin.injection.At;
import org.spongepowered.asm.mixin.injection.Inject;
import org.spongepowered.asm.mixin.injection.callback.CallbackInfoReturnable;

/** Guards direct destruction when the breaker is a hostile entity. */
@Mixin(Level.class)
public abstract class LevelMixin {
    @Inject(
        method = "destroyBlock(Lnet/minecraft/core/BlockPos;ZLnet/minecraft/world/entity/Entity;I)Z",
        at = @At("HEAD"),
        cancellable = true
    )
    private void noGriefing$preserveHostileBlocks(BlockPos pos, boolean dropResources, Entity breaker, int updateLimit, CallbackInfoReturnable<Boolean> cir) {
        if (NoGriefing.isHostile(breaker)) {
            cir.setReturnValue(false);
        }
    }
}
