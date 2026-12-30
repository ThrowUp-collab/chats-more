package dev.no_griefing.mixin;

import dev.no_griefing.NoGriefing;
import java.util.List;
import net.minecraft.core.BlockPos;
import net.minecraft.world.entity.Entity;
import net.minecraft.world.level.ServerExplosion;
import org.spongepowered.asm.mixin.Final;
import org.spongepowered.asm.mixin.Mixin;
import org.spongepowered.asm.mixin.Shadow;
import org.spongepowered.asm.mixin.injection.At;
import org.spongepowered.asm.mixin.injection.Inject;
import org.spongepowered.asm.mixin.injection.callback.CallbackInfo;

/** Keeps explosion damage while suppressing only hostile block/fire changes. */
@Mixin(ServerExplosion.class)
public abstract class ServerExplosionMixin {
    @Shadow @Final private Entity source;

    @Inject(method = "interactWithBlocks", at = @At("HEAD"), cancellable = true)
    private void noGriefing$cancelBlockInteraction(List<BlockPos> targetBlocks, CallbackInfo ci) {
        // A fireball is the direct explosion source; its owner determines
        // whether it is hostile. Ownerless and player/peaceful-owned projectiles
        // must retain vanilla block interaction.
        if (NoGriefing.isHostile(source)) {
            ci.cancel();
        }
    }

    @Inject(method = "createFire", at = @At("HEAD"), cancellable = true)
    private void noGriefing$cancelFire(List<BlockPos> targetBlocks, CallbackInfo ci) {
        // Keep vanilla fire for ownerless, player, and peaceful-owned explosions.
        // Entity damage has already been handled before these block phases.
        if (NoGriefing.isHostile(source)) {
            ci.cancel();
        }
    }
}
