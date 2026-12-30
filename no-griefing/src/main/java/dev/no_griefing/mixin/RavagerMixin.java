package dev.no_griefing.mixin;

import dev.no_griefing.NoGriefing;
import net.minecraft.core.BlockPos;
import net.minecraft.server.level.ServerLevel;
import net.minecraft.world.entity.Entity;
import net.minecraft.world.entity.monster.Ravager;
import org.spongepowered.asm.mixin.Mixin;
import org.spongepowered.asm.mixin.injection.At;
import org.spongepowered.asm.mixin.injection.Redirect;

/** Prevents Ravager leaf destruction without disabling its attacks or movement. */
@Mixin(Ravager.class)
public abstract class RavagerMixin {
    @Redirect(
        method = "aiStep",
        at = @At(value = "INVOKE", target = "Lnet/minecraft/server/level/ServerLevel;destroyBlock(Lnet/minecraft/core/BlockPos;ZLnet/minecraft/world/entity/Entity;)Z")
    )
    private boolean noGriefing$disableLeafDestruction(ServerLevel level, BlockPos pos, boolean dropResources, Entity entity) {
        if (NoGriefing.isHostile(entity)) {
            return false;
        }
        return level.destroyBlock(pos, dropResources, entity);
    }
}
