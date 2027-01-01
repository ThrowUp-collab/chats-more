package dev.no_griefing.mixin;

import net.minecraft.core.BlockPos;
import net.minecraft.world.entity.Entity;
import net.minecraft.world.entity.LivingEntity;
import net.minecraft.world.level.Level;
import net.minecraft.world.level.block.FarmlandBlock;
import net.minecraft.world.level.block.state.BlockState;
import org.spongepowered.asm.mixin.Mixin;
import org.spongepowered.asm.mixin.injection.At;
import org.spongepowered.asm.mixin.injection.Inject;
import org.spongepowered.asm.mixin.injection.callback.CallbackInfo;

/**
 * Farmland is no longer trampled by anything - animals, mobs and the player
 * included (asked for by the mod owner: "I don't want anything trampling my
 * farmland; if I want it gone I'll dig it up").
 *
 * <p>Verified bytecode (MC 26.4.1): {@code FarmlandBlock.turnToBaseBlock(Entity, ...)}
 * is called from three places:
 * <ul>
 *   <li>{@code fallOn(...)} - an entity landed on the block: the trampling we block;</li>
 *   <li>{@code randomTick(...)} - drying out without water, called with
 *       {@code entity == null};</li>
 *   <li>{@code tick(...)} - maintenance, also with {@code null} in the decompiled
 *       path.</li>
 * </ul>
 * So the guard is simply "there is a living entity" - that keeps natural drying
 * (and any other null-entity path) exactly as vanilla, and only removes
 * trampling. Vanilla {@code fallOn} already ignores {@code mob_griefing} for
 * players, so previously a player could still trample; now nobody can.</p>
 */
@Mixin(FarmlandBlock.class)
public abstract class FarmlandBlockMixin {
    @Inject(method = "turnToBaseBlock", at = @At("HEAD"), cancellable = true)
    private void noGriefing$preventTrampling(Entity entity, BlockState state, Level level, BlockPos pos, CallbackInfo ci) {
        if (entity instanceof LivingEntity) {
            ci.cancel();
        }
    }
}
