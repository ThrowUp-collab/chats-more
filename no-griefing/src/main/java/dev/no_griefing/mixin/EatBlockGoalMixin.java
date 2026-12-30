package dev.no_griefing.mixin;

import dev.no_griefing.NoGriefing;
import net.minecraft.core.BlockPos;
import net.minecraft.world.entity.Mob;
import net.minecraft.world.entity.ai.goal.EatBlockGoal;
import net.minecraft.world.level.Level;
import net.minecraft.world.level.block.state.BlockState;
import org.spongepowered.asm.mixin.Final;
import org.spongepowered.asm.mixin.Mixin;
import org.spongepowered.asm.mixin.Shadow;
import org.spongepowered.asm.mixin.injection.At;
import org.spongepowered.asm.mixin.injection.Redirect;

/** Guards block mutations made by EatBlockGoal when a hostile mob uses it. */
@Mixin(EatBlockGoal.class)
public abstract class EatBlockGoalMixin {
    @Shadow @Final private Mob mob;

    @Redirect(
        method = "tick",
        at = @At(value = "INVOKE", target = "Lnet/minecraft/world/level/Level;destroyBlock(Lnet/minecraft/core/BlockPos;Z)Z")
    )
    private boolean noGriefing$keepHostileEdibleBlock(Level level, BlockPos pos, boolean dropResources) {
        if (NoGriefing.isHostile(this.mob)) {
            return false;
        }
        return level.destroyBlock(pos, dropResources);
    }

    @Redirect(
        method = "tick",
        at = @At(value = "INVOKE", target = "Lnet/minecraft/world/level/Level;setBlock(Lnet/minecraft/core/BlockPos;Lnet/minecraft/world/level/block/state/BlockState;I)Z")
    )
    private boolean noGriefing$keepHostileGrass(Level level, BlockPos pos, BlockState state, int flags) {
        if (NoGriefing.isHostile(this.mob)) {
            return false;
        }
        return level.setBlock(pos, state, flags);
    }
}
