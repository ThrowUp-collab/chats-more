package dev.no_griefing.mixin;

import dev.no_griefing.NoGriefing;
import net.minecraft.world.entity.boss.enderdragon.EnderDragon;
import net.minecraft.world.level.gamerules.GameRule;
import net.minecraft.world.level.gamerules.GameRules;
import org.spongepowered.asm.mixin.Mixin;
import org.spongepowered.asm.mixin.injection.At;
import org.spongepowered.asm.mixin.injection.Redirect;

/**
 * Makes the dragon treat solid blocks as walls instead of destroying them,
 * keeping vanilla flight/collision logic intact.
 *
 * Vanilla {@code EnderDragon.checkWalls} (MC 26.4.1, decompiled):
 *
 * <pre>
 * if (state.isAir() || state.is(BlockTags.DRAGON_TRANSPARENT)) continue;
 * if (!level.getGameRules().get(GameRules.MOB_GRIEFING) || state.is(BlockTags.DRAGON_IMMUNE)) {
 *     hitWall = true;
 *     continue;
 * }
 * destroyedBlock = level.removeBlock(blockPos, false) || destroyedBlock;
 * </pre>
 *
 * The old 1.0.1 mixin redirected {@code ServerLevel.removeBlock} and returned
 * {@code false}. Blocks were preserved, but {@code hitWall} stayed false, so
 * the dragon behaved as if it flew through solid walls: no collision damage
 * and no wall-avoidance in its pathing. Forcing only the MOB_GRIEFING read to
 * false takes the vanilla "solid block" branch instead: nothing is removed
 * AND {@code hitWall} is set, restoring vanilla collision behaviour
 * (identical to vanilla {@code mob_griefing=false}).
 */
@Mixin(EnderDragon.class)
public abstract class EnderDragonMixin {
    @Redirect(
        method = "checkWalls",
        at = @At(
            value = "INVOKE",
            target = "Lnet/minecraft/world/level/gamerules/GameRules;get(Lnet/minecraft/world/level/gamerules/GameRule;)Ljava/lang/Object;"
        )
    )
    private Object noGriefing$preserveDragonWalls(GameRules rules, GameRule<?> rule) {
        if (rule == GameRules.MOB_GRIEFING && NoGriefing.isHostile((EnderDragon) (Object) this)) {
            return Boolean.FALSE;
        }
        return rules.get(rule);
    }
}
