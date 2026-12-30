package dev.no_griefing;

import net.fabricmc.api.ModInitializer;
import net.minecraft.world.entity.Entity;
import net.minecraft.world.entity.NeutralMob;
import net.minecraft.world.entity.boss.enderdragon.EndCrystal;
import net.minecraft.world.entity.boss.enderdragon.EnderDragon;
import net.minecraft.world.entity.boss.wither.WitherBoss;
import net.minecraft.world.entity.monster.Enemy;
import net.minecraft.world.entity.monster.Monster;
import net.minecraft.world.entity.monster.hoglin.Hoglin;
import net.minecraft.world.entity.monster.piglin.AbstractPiglin;
import net.minecraft.world.entity.ai.memory.MemoryModuleType;
import net.minecraft.world.entity.projectile.Projectile;

/** Shared classification for hostile block-griefing sources. */
public final class NoGriefing implements ModInitializer {
    @Override
    public void onInitialize() {
        // Protection is installed by the mixins; no commands or gamerules are used.
    }

    /**
     * Returns true for hostile mobs, hostile bosses, end crystals, and projectiles
     * owned by them. Players and peaceful/neutral mobs are deliberately excluded.
     */
    public static boolean isHostile(Entity entity) {
        if (entity == null) {
            return false;
        }
        if (isHostileMob(entity)) {
            return true;
        }
        if (entity instanceof Projectile projectile) {
            return isHostileMob(projectile.getOwner());
        }
        return false;
    }

    private static boolean isHostileMob(Entity entity) {
        boolean hostileType = entity instanceof Monster
            || entity instanceof Enemy
            || entity instanceof EnderDragon
            || entity instanceof WitherBoss
            || entity instanceof EndCrystal;
        if (!hostileType) {
            return false;
        }
        // Enderman and zombified piglins implement Monster but are neutral
        // while calm. Hoglin and AbstractPiglin (including PiglinBrute) use
        // brain attack targets instead of NeutralMob in this Minecraft version.
        if (entity instanceof NeutralMob neutral && !neutral.isAngry() && neutral.getTarget() == null) {
            return false;
        }
        if (entity instanceof Hoglin hoglin && !isBrainHostile(hoglin, hoglin.getTarget())) {
            return false;
        }
        if (entity instanceof AbstractPiglin piglin && !isBrainHostile(piglin, piglin.getTarget())) {
            return false;
        }
        return true;
    }

    private static boolean isBrainHostile(net.minecraft.world.entity.Mob mob, net.minecraft.world.entity.LivingEntity target) {
        var brain = mob.getBrain();
        if (brain.hasMemoryValue(MemoryModuleType.PACIFIED)) {
            return false;
        }
        return target != null
            || brain.hasMemoryValue(MemoryModuleType.ATTACK_TARGET)
            || brain.hasMemoryValue(MemoryModuleType.ANGRY_AT)
            || brain.hasMemoryValue(MemoryModuleType.UNIVERSAL_ANGER);
    }
}
