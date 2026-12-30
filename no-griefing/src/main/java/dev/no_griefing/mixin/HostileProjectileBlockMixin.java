package dev.no_griefing.mixin;

import dev.no_griefing.NoGriefing;
import net.minecraft.world.entity.projectile.Projectile;
import net.minecraft.world.level.Level;
import net.minecraft.world.level.block.state.BlockState;
import net.minecraft.world.phys.BlockHitResult;
import org.spongepowered.asm.mixin.Mixin;
import org.spongepowered.asm.mixin.injection.At;
import org.spongepowered.asm.mixin.injection.Inject;
import org.spongepowered.asm.mixin.injection.callback.CallbackInfo;

/** Prevents hostile-owned projectiles from triggering block-changing projectile interactions. */
@Mixin(targets = {
    "net.minecraft.world.level.block.TntBlock",
    "net.minecraft.world.level.block.DecoratedPotBlock",
    "net.minecraft.world.level.block.ChorusFlowerBlock",
    "net.minecraft.world.level.block.SpeleothemBlock"
})
public abstract class HostileProjectileBlockMixin {
    @Inject(method = "onProjectileHit", at = @At("HEAD"), cancellable = true)
    private void noGriefing$preventHostileProjectileBlockChange(Level level, BlockState state, BlockHitResult hit, Projectile projectile, CallbackInfo ci) {
        if (NoGriefing.isHostile(projectile)) {
            ci.cancel();
        }
    }
}
