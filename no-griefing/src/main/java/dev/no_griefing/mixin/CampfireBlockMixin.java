package dev.no_griefing.mixin;

import dev.no_griefing.NoGriefing;
import net.minecraft.world.entity.projectile.Projectile;
import net.minecraft.world.level.Level;
import net.minecraft.world.level.block.CampfireBlock;
import net.minecraft.world.level.block.state.BlockState;
import net.minecraft.world.phys.BlockHitResult;
import org.spongepowered.asm.mixin.Mixin;
import org.spongepowered.asm.mixin.injection.At;
import org.spongepowered.asm.mixin.injection.Inject;
import org.spongepowered.asm.mixin.injection.callback.CallbackInfo;

/** Prevents hostile fire projectiles from lighting a campfire; player fire charges are unchanged. */
@Mixin(CampfireBlock.class)
public abstract class CampfireBlockMixin {
    @Inject(method = "onProjectileHit", at = @At("HEAD"), cancellable = true)
    private void noGriefing$preventHostileCampfireFire(Level level, BlockState state, BlockHitResult hit, Projectile projectile, CallbackInfo ci) {
        if (NoGriefing.isHostile(projectile)) {
            ci.cancel();
        }
    }
}
