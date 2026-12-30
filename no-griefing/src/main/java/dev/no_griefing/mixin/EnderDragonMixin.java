package dev.no_griefing.mixin;

import dev.no_griefing.NoGriefing;
import net.minecraft.core.BlockPos;
import net.minecraft.server.level.ServerLevel;
import net.minecraft.world.entity.boss.enderdragon.EnderDragon;
import org.spongepowered.asm.mixin.Mixin;
import org.spongepowered.asm.mixin.injection.At;
import org.spongepowered.asm.mixin.injection.Redirect;

/** Prevents the dragon from removing wall blocks without changing its other flight logic. */
@Mixin(EnderDragon.class)
public abstract class EnderDragonMixin {
    @Redirect(
        method = "checkWalls",
        at = @At(value = "INVOKE", target = "Lnet/minecraft/server/level/ServerLevel;removeBlock(Lnet/minecraft/core/BlockPos;Z)Z")
    )
    private boolean noGriefing$preserveDragonWalls(ServerLevel level, BlockPos pos, boolean dropResources) {
        if (NoGriefing.isHostile((EnderDragon) (Object) this)) {
            return false;
        }
        return level.removeBlock(pos, dropResources);
    }
}
