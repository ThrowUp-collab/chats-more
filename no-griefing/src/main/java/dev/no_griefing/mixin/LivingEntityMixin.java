package dev.no_griefing.mixin;

import dev.no_griefing.NoGriefing;
import net.minecraft.world.entity.LivingEntity;
import net.minecraft.world.level.gamerules.GameRule;
import net.minecraft.world.level.gamerules.GameRules;
import org.spongepowered.asm.mixin.Mixin;
import org.spongepowered.asm.mixin.injection.At;
import org.spongepowered.asm.mixin.injection.Redirect;

/**
 * Keeps a Wither from planting its rose block while preserving the vanilla
 * item drop.
 *
 * Vanilla {@code LivingEntity.createWitherRose(LivingEntity killer)} (MC 26.4.1,
 * verified in bytecode: javap of the merged jar, see
 * docs/no-griefing-precheck-minecraft-mod-4.md §3.3):
 *
 * <pre>
 * boolean plantedWitherRose = false;
 * if (killer instanceof WitherBoss) {
 *     if (serverLevel.getGameRules().get(GameRules.MOB_GRIEFING)) {
 *         ... if (air &amp;&amp; canSurvive) { level.setBlockAndUpdate(pos, state); plantedWitherRose = true; }
 *     }
 *     if (!plantedWitherRose) {
 *         level.addFreshEntity(new ItemEntity(level, x, y, z, new ItemStack(Items.WITHER_ROSE)));
 *     }
 * }
 * </pre>
 *
 * The old 1.0.1 mixin redirected {@code Level.setBlockAndUpdate} and returned
 * {@code false}, but the vanilla flag is set unconditionally right after that
 * call (its return value is discarded) - so the rose block was never placed
 * AND the item branch never ran: the rose silently vanished.
 *
 * Redirecting the gamerule read instead makes the vanilla branch skip as a
 * whole (exactly the vanilla {@code mob_griefing=false} behaviour): no block
 * is placed and {@code plantedWitherRose} stays false, so the rose drops as
 * an item. The redirect is scoped to {@code createWitherRose} only and only
 * for a hostile killer (in vanilla this branch is only reachable when the
 * killer is a WitherBoss, so players/peaceful killers are unaffected).
 */
@Mixin(LivingEntity.class)
public abstract class LivingEntityMixin {
    @Redirect(
        method = "createWitherRose(Lnet/minecraft/world/entity/LivingEntity;)V",
        at = @At(
            value = "INVOKE",
            target = "Lnet/minecraft/world/level/gamerules/GameRules;get(Lnet/minecraft/world/level/gamerules/GameRule;)Ljava/lang/Object;"
        )
    )
    private Object noGriefing$preventHostileWitherRose(GameRules rules, GameRule<?> rule, LivingEntity killer) {
        if (rule == GameRules.MOB_GRIEFING && NoGriefing.isHostile(killer)) {
            return Boolean.FALSE;
        }
        return rules.get(rule);
    }
}
