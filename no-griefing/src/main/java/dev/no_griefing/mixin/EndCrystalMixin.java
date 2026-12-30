package dev.no_griefing.mixin;

import dev.no_griefing.NoGriefing;
import net.minecraft.core.BlockPos;
import net.minecraft.server.level.ServerLevel;
import net.minecraft.world.entity.boss.enderdragon.EndCrystal;
import net.minecraft.world.level.block.state.BlockState;
import org.spongepowered.asm.mixin.Mixin;
import org.spongepowered.asm.mixin.injection.At;
import org.spongepowered.asm.mixin.injection.Redirect;

/** Prevents End crystals from placing their ambient fire block. */
@Mixin(EndCrystal.class)
public abstract class EndCrystalMixin {
    @Redirect(
        method = "tick",
        at = @At(value = "INVOKE", target = "Lnet/minecraft/server/level/ServerLevel;setBlockAndUpdate(Lnet/minecraft/core/BlockPos;Lnet/minecraft/world/level/block/state/BlockState;)Z")
    )
    private boolean noGriefing$preventCrystalFire(ServerLevel level, BlockPos pos, BlockState state) {
        if (NoGriefing.isHostile((EndCrystal) (Object) this)) {
            return false;
        }
        return level.setBlockAndUpdate(pos, state);
    }
}
