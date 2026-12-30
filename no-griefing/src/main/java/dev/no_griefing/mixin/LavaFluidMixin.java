package dev.no_griefing.mixin;

import net.minecraft.core.BlockPos;
import net.minecraft.server.level.ServerLevel;
import net.minecraft.util.RandomSource;
import net.minecraft.world.level.material.FluidState;
import net.minecraft.world.level.material.LavaFluid;
import org.spongepowered.asm.mixin.Mixin;
import org.spongepowered.asm.mixin.injection.At;
import org.spongepowered.asm.mixin.injection.Inject;
import org.spongepowered.asm.mixin.injection.callback.CallbackInfo;

/** Prevents lava from creating new fire next to flammable blocks. */
@Mixin(LavaFluid.class)
public abstract class LavaFluidMixin {
    @Inject(method = "randomTick", at = @At("HEAD"), cancellable = true)
    private void noGriefing$preventLavaFire(ServerLevel level, BlockPos pos, FluidState fluidState, RandomSource random, CallbackInfo ci) {
        ci.cancel();
    }
}
