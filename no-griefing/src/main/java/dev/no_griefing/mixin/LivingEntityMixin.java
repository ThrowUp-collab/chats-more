package dev.no_griefing.mixin;

import dev.no_griefing.NoGriefing;
import net.minecraft.core.BlockPos;
import net.minecraft.world.entity.LivingEntity;
import net.minecraft.world.level.Level;
import net.minecraft.world.level.block.state.BlockState;
import org.spongepowered.asm.mixin.Mixin;
import org.spongepowered.asm.mixin.injection.At;
import org.spongepowered.asm.mixin.injection.Redirect;

/** Keeps a Wither from planting a rose while preserving its death-item drop. */
@Mixin(LivingEntity.class)
public abstract class LivingEntityMixin {
    @Redirect(
        method = "createWitherRose(Lnet/minecraft/world/entity/LivingEntity;)V",
        at = @At(value = "INVOKE", target = "Lnet/minecraft/world/level/Level;setBlockAndUpdate(Lnet/minecraft/core/BlockPos;Lnet/minecraft/world/level/block/state/BlockState;)Z")
    )
    private boolean noGriefing$preventWitherRose(Level level, BlockPos pos, BlockState state, LivingEntity killer) {
        if (NoGriefing.isHostile(killer)) {
            return false;
        }
        return level.setBlockAndUpdate(pos, state);
    }
}
