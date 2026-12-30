package dev.no_griefing.mixin;

import dev.no_griefing.NoGriefing;
import net.minecraft.core.BlockPos;
import net.minecraft.world.entity.monster.Silverfish;
import net.minecraft.world.level.Level;
import net.minecraft.world.level.block.state.BlockState;
import org.spongepowered.asm.mixin.Final;
import org.spongepowered.asm.mixin.Mixin;
import org.spongepowered.asm.mixin.Shadow;
import org.spongepowered.asm.mixin.injection.At;
import org.spongepowered.asm.mixin.injection.Redirect;

/** Prevents Silverfish from destroying or converting infested blocks. */
@Mixin(targets = "net.minecraft.world.entity.monster.Silverfish$SilverfishWakeUpFriendsGoal")
public abstract class SilverfishWakeUpFriendsGoalMixin {
    @Shadow @Final private Silverfish silverfish;

    @Redirect(
        method = "tick",
        at = @At(value = "INVOKE", target = "Lnet/minecraft/world/level/Level;destroyBlock(Lnet/minecraft/core/BlockPos;ZLnet/minecraft/world/entity/Entity;)Z")
    )
    private boolean noGriefing$keepInfestedBlock(Level level, BlockPos pos, boolean dropResources, net.minecraft.world.entity.Entity entity) {
        if (NoGriefing.isHostile(this.silverfish)) {
            return false;
        }
        return level.destroyBlock(pos, dropResources, entity);
    }

    @Redirect(
        method = "tick",
        at = @At(value = "INVOKE", target = "Lnet/minecraft/world/level/Level;setBlockAndUpdate(Lnet/minecraft/core/BlockPos;Lnet/minecraft/world/level/block/state/BlockState;)Z")
    )
    private boolean noGriefing$keepInfestedBlockState(Level level, BlockPos pos, BlockState state) {
        if (NoGriefing.isHostile(this.silverfish)) {
            return false;
        }
        return level.setBlockAndUpdate(pos, state);
    }
}
