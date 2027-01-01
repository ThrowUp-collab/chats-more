package dev.no_griefing.mixin;

import net.minecraft.core.BlockPos;
import net.minecraft.server.level.ServerLevel;
import net.minecraft.util.RandomSource;
import net.minecraft.world.level.Level;
import net.minecraft.world.level.block.FireBlock;
import net.minecraft.world.level.block.state.BlockState;
import org.spongepowered.asm.mixin.Mixin;
import org.spongepowered.asm.mixin.injection.At;
import org.spongepowered.asm.mixin.injection.Inject;
import org.spongepowered.asm.mixin.injection.Redirect;
import org.spongepowered.asm.mixin.injection.callback.CallbackInfo;

/**
 * Fire keeps its look and its ageing, but it no longer damages the world:
 * it never spreads to a neighbour, never burns a flammable block and never
 * primes TNT. It still burns out on its own, so a fire you light by hand does
 * not stay forever.
 *
 * <p>Vanilla {@code FireBlock.checkBurnOut} is the method that spreads fire,
 * consumes fuel and primes TNT, and it also contains the "age 15 → sometimes
 * extinguish" roll. Cancelling it wholesale (1.0.2) made fires immortal, which
 * was observed live: a single fire block stayed alive for 100 s at age 15 with
 * the planks around it untouched. So now only the writing calls are blocked and
 * the burn-out is re-implemented here.</p>
 */
@Mixin(FireBlock.class)
public abstract class FireBlockMixin {
    /** No fire spread, no fuel consumption, no TNT priming. */
    @Inject(method = "checkBurnOut", at = @At("HEAD"), cancellable = true)
    private void noGriefing$preventFireBurnout(Level level, BlockPos pos, int chance, RandomSource random, int age, CallbackInfo ci) {
        ci.cancel();
    }

    /** Fire never places another fire block (ageing and self-removal are separate paths). */
    @Redirect(
        method = "tick",
        at = @At(value = "INVOKE", target = "Lnet/minecraft/server/level/ServerLevel;setBlockAndUpdate(Lnet/minecraft/core/BlockPos;Lnet/minecraft/world/level/block/state/BlockState;)Z")
    )
    private boolean noGriefing$preventFireSpread(ServerLevel level, BlockPos pos, BlockState state) {
        return false;
    }

    /**
     * Burn-out, re-implemented because {@code checkBurnOut} is cancelled:
     * an old fire (age 15) goes out with the vanilla 1-in-4 chance per tick.
     */
    @Inject(method = "tick", at = @At("HEAD"))
    private void noGriefing$fireStillBurnsOut(BlockState state, ServerLevel level, BlockPos pos, RandomSource random, CallbackInfo ci) {
        if (state.getValue(FireBlock.AGE) == 15 && random.nextInt(4) == 0) {
            level.removeBlock(pos, false);
        }
    }
}
