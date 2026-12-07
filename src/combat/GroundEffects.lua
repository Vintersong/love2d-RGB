-- GroundEffects.lua
-- Persistent battlefield zones created by artifacts, synergies and color effects.
-- Owns the gameplay side (slow, pull, damage over time); VFXLibrary only draws them.

local HealthSystem = require("src.combat.HealthSystem")

local GroundEffects = {}

-- Active zones. Read-only outside this module (VFXLibrary.drawGroundEffects draws them).
GroundEffects.active = {}

function GroundEffects.clear()
    GroundEffects.active = {}
end

function GroundEffects.getActive()
    return GroundEffects.active
end

-- ============================================================================
-- PERSISTENT GROUND / ENEMY FIELD EFFECTS (gameplay: slow, pull, damage over time)
-- ============================================================================

local GroundEffectDefs = {
    fire = {
        color = {1, 0.32, 0.08},
        radius = 48,
        duration = 1.6,
        dps = 0,
        shape = "flame",
    },
    frost = {
        color = {0.28, 0.92, 1},
        radius = 56,
        duration = 2.2,
        slow = 0.4,
        shape = "frost",
    },
    lightning = {
        color = {1, 0.92, 0.18},
        radius = 78,
        duration = 1.6,
        dps = 0,
        shape = "lightning",
    },
    poison = {
        color = {0.28, 1, 0.55},
        radius = 64,
        duration = 2.4,
        dps = 0,
        shape = "poison",
    },
    gravity = {
        color = {0.92, 0.45, 1},
        radius = 96,
        duration = 1.5,
        slow = 0.25,
        shape = "gravity",
    },
    temporal = {
        color = {1, 0.26, 1},
        radius = 82,
        duration = 1.2,
        slow = 0.25,
        shape = "temporal",
    },
    harvest = {
        color = {0.26, 1, 0.42},
        radius = 54,
        duration = 0.9,
        shape = "harvest",
    },
}

function GroundEffects.spawn(kind, x, y, options)
    local def = GroundEffectDefs[kind] or GroundEffectDefs.temporal
    options = options or {}

    if #GroundEffects.active > 120 then
        table.remove(GroundEffects.active, 1)
    end

    local color = options.color or def.color or {1, 1, 1}
    local duration = options.duration or def.duration or 1.5
    table.insert(GroundEffects.active, {
        kind = kind,
        x = x,
        y = y,
        radius = options.radius or def.radius or 60,
        duration = duration,
        maxDuration = duration,
        color = {color[1], color[2], color[3]},
        dps = options.dps or options.damagePerSecond or def.dps or 0,
        slow = options.slow or def.slow or 0,
        pull = options.pull or def.pull or 0,
        pulse = math.random() * math.pi * 2,
        shape = options.shape or def.shape or kind,
    })
end

function GroundEffects.update(dt, enemies, player, onKillCallback)

    for i = #GroundEffects.active, 1, -1 do
        local effect = GroundEffects.active[i]
        effect.duration = effect.duration - dt
        effect.pulse = (effect.pulse or 0) + dt * 5.5

        if effect.duration <= 0 then
            table.remove(GroundEffects.active, i)
        else
            local radiusSq = effect.radius * effect.radius
            for _, enemy in ipairs(enemies or {}) do
                if not enemy.dead and not enemy.inactive then
                    local ex = enemy.x + enemy.width / 2
                    local ey = enemy.y + enemy.height / 2
                    local dx = ex - effect.x
                    local dy = ey - effect.y
                    local distSq = dx * dx + dy * dy

                    if distSq <= radiusSq then
                        if effect.slow and effect.slow > 0 then
                            enemy.speedMultiplier = math.min(enemy.speedMultiplier or 1, math.max(0.12, 1 - effect.slow))
                            enemy.slowedUntil = math.max(enemy.slowedUntil or 0, love.timer.getTime() + 0.18)
                        end

                        if effect.pull and effect.pull > 0 and distSq > 16 then
                            local dist = math.sqrt(distSq)
                            enemy.x = enemy.x - (dx / dist) * effect.pull * dt
                            enemy.y = enemy.y - (dy / dist) * effect.pull * dt
                        end

                        if effect.dps and effect.dps > 0 then
                            local died = HealthSystem.takeDamage(enemy, effect.dps * dt)
                            if died and onKillCallback then
                                onKillCallback(enemy)
                            end
                        end
                    end
                end
            end
        end
    end
end

return GroundEffects
