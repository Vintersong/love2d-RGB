local PlayingEnemyFlow = {}
local RunSummary = require("src.core.RunSummary")
local OnboardingSequence = require("src.gameplay.OnboardingSequence")
local StateManager = require("src.core.StateManager")
local HaloArtifact = require("src.artifacts.HaloArtifact")
local EnemySpawner = require("src.spawning.EnemySpawner")

-- Enemy kill rewards are not wired here: every kill through HealthSystem reaches
-- SpawnController.onEnemyKilled via Enemy.onDeath (see SpawnController.bindRun).

-- The one place a run ends in defeat. Pass the PlayingState (or anything shaped like it).
function PlayingEnemyFlow.endRunDefeat(state)
    StateManager.switch("GameOver", {
        player = state.player,
        enemies = state.enemies,
        xpOrbs = state.xpOrbs or {},
        powerups = state.powerups or {},
        explosions = state.explosions or {},
        bossProjectiles = state.bossProjectiles or {},
        supernovaEffects = state.supernovaEffects or {},
        gameTime = state.gameTime or 0,
        enemyKillCount = state.enemyKillCount or 0,
        musicReactor = state.musicReactor,
        summary = RunSummary.build("defeat", state),
    })
end

function PlayingEnemyFlow.updateSupernovaEffects(state, dt, deps)
    for i = #state.supernovaEffects, 1, -1 do
        local effect = state.supernovaEffects[i]
        if effect.field and effect.field.update then
            local stillActive = effect.field:update(dt, state.player, state.enemies)

            if not stillActive then
                table.remove(state.supernovaEffects, i)
            end
        else
            table.remove(state.supernovaEffects, i)
        end
    end
end

function PlayingEnemyFlow.updateEnemies(state, dt, centerX, centerY, deps)
    local CollisionSystem = deps.CollisionSystem
    local AttackSystem = deps.AttackSystem

    CollisionSystem.update(state.player, state.player.x, state.player.y)

    for i = #state.enemies, 1, -1 do
        local enemy = state.enemies[i]
        enemy:update(dt, centerX, centerY, {
            player = state.player,
            musicReactor = state.musicReactor,
            enemyCount = #state.enemies,
            gameTime = state.gameTime,
        })

        if CollisionSystem.world:hasItem(enemy) then
            CollisionSystem.update(enemy, enemy.x, enemy.y)
        end

        if not enemy.dead and not enemy.inactive then
            HaloArtifact.processEffects(enemy, state.player)
        end

        if enemy.dead then
            CollisionSystem.remove(enemy)
            table.remove(state.enemies, i)
            EnemySpawner.returnToPool(enemy)
        end
    end

    local collidingEnemies = CollisionSystem.checkPlayerEnemyCollisions(state.player)
    if not OnboardingSequence.isActive() then
    for _, enemy in ipairs(collidingEnemies) do
        local died = AttackSystem.enemyContactDamage(enemy, state.player, dt, {
            enemies = state.enemies,
        })
        if died then
            PlayingEnemyFlow.endRunDefeat(state)
            return
        end
    end
    end
end

function PlayingEnemyFlow.updateEnemyProjectileCollisions(state, deps)
    local CollisionSystem = deps.CollisionSystem

    for _, enemy in ipairs(state.enemies) do
        if not enemy.dead and enemy.projectiles then
            for i = #enemy.projectiles, 1, -1 do
                local proj = enemy.projectiles[i]
                if CollisionSystem.checkEnemyProjectilePlayerCollision(proj, state.player) then
                    local died = state.player:takeDamage(proj.damage, proj, {
                        enemies = state.enemies,
                    })
                    table.remove(enemy.projectiles, i)
                    if died then
                        PlayingEnemyFlow.endRunDefeat(state)
                        return
                    end
                end
            end
        end
    end
end

function PlayingEnemyFlow.updateExplosions(state, dt, deps)
    local AttackSystem = deps.AttackSystem

    for i = #state.explosions, 1, -1 do
        local explosion = state.explosions[i]
        explosion.lifetime = explosion.lifetime - dt

        if not explosion.processed then
            AttackSystem.processExplosion(explosion, state.enemies)
            explosion.processed = true
        end

        if explosion.lifetime <= 0 then
            table.remove(state.explosions, i)
        end
    end
end

return PlayingEnemyFlow
