package dev.no_griefing.mixin;

import net.minecraft.world.level.gamerules.GameRule;
import net.minecraft.world.level.gamerules.GameRules;
import org.spongepowered.asm.mixin.Mixin;
import org.spongepowered.asm.mixin.injection.At;
import org.spongepowered.asm.mixin.injection.Redirect;

/**
 * Prevents Silverfish from turning nearby stone into infested blocks to hide in.
 *
 * Only the mob_griefing read is forced to false; other gamerule reads (if any)
 * still return their real value, so the inherited RandomStrollGoal fallback in
 * canUse() keeps working instead of freezing the mob.
 */
@Mixin(targets = "net.minecraft.world.entity.monster.Silverfish$SilverfishMergeWithStoneGoal")
public abstract class SilverfishMergeWithStoneGoalMixin {
    @Redirect(
        method = "canUse",
        at = @At(value = "INVOKE", target = "Lnet/minecraft/world/level/gamerules/GameRules;get(Lnet/minecraft/world/level/gamerules/GameRule;)Ljava/lang/Object;")
    )
    private Object noGriefing$disableSilverfishMerge(GameRules rules, GameRule<?> rule) {
        if (rule == GameRules.MOB_GRIEFING) {
            return Boolean.FALSE;
        }
        return rules.get(rule);
    }
}
