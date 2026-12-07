-- HALO Artifact: Shield/Aura
-- Color-specific behaviors for HALO artifact

local HaloArtifact = {}
local GroundEffects = require("src.combat.GroundEffects")

local function drawRotatingHaloRing(centerX, centerY, baseRadius, color, time)
    local breathe = (math.sin(time * 2.2) + 1) * 0.5
    local radius = baseRadius * (0.9 + breathe * 0.22)
    local thickness = 6 - (breathe * 3.5)
    local rotation = time * 1.8
    local accentRadius = radius + 6

    love.graphics.setColor(color[1], color[2], color[3], 0.12)
    love.graphics.circle("fill", centerX, centerY, radius + thickness * 1.4)

    love.graphics.setColor(color[1], color[2], color[3], 0.28)
    love.graphics.setLineWidth(math.max(1.2, thickness + 1.5))
    love.graphics.circle("line", centerX, centerY, radius)

    love.graphics.setColor(color[1], color[2], color[3], 0.85)
    love.graphics.setLineWidth(math.max(1.0, thickness))
    love.graphics.arc("line", "open", centerX, centerY, radius, rotation, rotation + math.pi * 0.62)
    love.graphics.arc("line", "open", centerX, centerY, radius, rotation + math.pi, rotation + math.pi + math.pi * 0.42)

    love.graphics.setColor(1, 1, 1, 0.72)
    love.graphics.setLineWidth(math.max(0.8, thickness * 0.45))
    love.graphics.arc("line", "open", centerX, centerY, radius, rotation + 0.18, rotation + 0.18 + math.pi * 0.18)
    love.graphics.arc("line", "open", centerX, centerY, radius, rotation + math.pi + 0.12, rotation + math.pi + 0.12 + math.pi * 0.14)

    local markerA = rotation + math.pi * 0.18
    local markerB = markerA + math.pi
    love.graphics.setColor(color[1], color[2], color[3], 0.95)
    love.graphics.circle("fill", centerX + math.cos(markerA) * accentRadius, centerY + math.sin(markerA) * accentRadius, math.max(1.5, thickness * 0.42))
    love.graphics.circle("fill", centerX + math.cos(markerB) * accentRadius, centerY + math.sin(markerB) * accentRadius, math.max(1.2, thickness * 0.32))

    love.graphics.setLineWidth(1)
end

-- RED HALO: Pulsing fire ring aura
HaloArtifact.RED = {
    name = "Crimson Halo",
    effect = "fire_pulse_aura",
    
    behavior = function(player, level)
        if not player.redHalo then
            player.redHalo = {
                active = true,
                minRadius = 30,
                maxRadius = 60 + (level * 10),
                pulseSpeed = 1.5,  -- Seconds per cycle
                pulsePhase = 0,
                damage = 10 * level,
                expanding = false
            }
        else
            -- Update existing halo
            player.redHalo.maxRadius = 60 + (level * 10)
            player.redHalo.damage = 10 * level
        end
    end,
    
    update = function(halo, dt, enemies, player)
        if not halo or not halo.active then
            return
        end
        
        -- Breathing animation
        halo.pulsePhase = halo.pulsePhase + dt
        local t = (math.sin(halo.pulsePhase * halo.pulseSpeed) + 1) / 2  -- 0 to 1
        local currentRadius = halo.minRadius + (halo.maxRadius - halo.minRadius) * t
        halo.currentRadius = currentRadius
        
        -- Damage enemies when expanding (t > 0.5)
        if t > 0.5 then
            halo.expanding = true
            for _, enemy in ipairs(enemies) do
                if not enemy.dead then
                    local dx = player.x - enemy.x
                    local dy = player.y - enemy.y
                    local distance = math.sqrt(dx * dx + dy * dy)
                    
                    if distance <= currentRadius then
                        -- Damage handled by collision system
                        enemy.inFireAura = true
                    end
                end
            end
        else
            halo.expanding = false
        end
    end,
    
    visual = "red_pulsing_ring"
}

-- GREEN HALO: Life drain aura
HaloArtifact.GREEN = {
    name = "Verdant Halo",
    effect = "life_drain_aura",
    
    behavior = function(player, level)
        if not player.greenHalo then
            player.greenHalo = {
                active = true,
                radius = 80 + (level * 10),
                drainRate = 5 * level,
                healPercent = 0.5
            }
        else
            player.greenHalo.radius = 80 + (level * 10)
            player.greenHalo.drainRate = 5 * level
        end
    end,
    
    update = function(halo, dt, enemies, player)
        if not halo or not halo.active then
            return
        end
        
        for _, enemy in ipairs(enemies) do
            if not enemy.dead then
                local dx = player.x - enemy.x
                local dy = player.y - enemy.y
                local distance = math.sqrt(dx * dx + dy * dy)
                
                if distance <= halo.radius then
                    -- Drain damage (handled externally)
                    enemy.inDrainAura = true
                    enemy.drainAmount = halo.drainRate * dt
                end
            end
        end
    end,
    
    visual = "green_drain_tendrils"
}

-- BLUE HALO: Slow aura
HaloArtifact.BLUE = {
    name = "Azure Halo",
    effect = "slow_aura",
    
    behavior = function(player, level)
        if not player.blueHalo then
            player.blueHalo = {
                active = true,
                radius = 90 + (level * 10),
                slowPercent = 0.3 + (level * 0.05)
            }
        else
            player.blueHalo.radius = 90 + (level * 10)
            player.blueHalo.slowPercent = 0.3 + (level * 0.05)
        end
    end,
    
    update = function(halo, dt, enemies, player)
        if not halo or not halo.active then
            return
        end
        
        for _, enemy in ipairs(enemies) do
            if not enemy.dead then
                local dx = player.x - enemy.x
                local dy = player.y - enemy.y
                local distance = math.sqrt(dx * dx + dy * dy)
                
                if distance <= halo.radius then
                    enemy.slowMultiplier = 1.0 - halo.slowPercent
                    enemy.inSlowField = true
                else
                    if enemy.inSlowField then
                        enemy.slowMultiplier = 1.0
                        enemy.inSlowField = false
                    end
                end
            end
        end
    end,
    
    visual = "blue_frost_mist"
}

-- YELLOW HALO: Rapid electric pulse (RED pulse + GREEN heal + speed)
HaloArtifact.YELLOW = {
    name = "Electric Halo",
    effect = "electric_pulse_heal",
    
    behavior = function(player, level)
        if not player.yellowHalo then
            player.yellowHalo = {
                active = true,
                radius = 70 + (level * 8),
                pulseRate = 0.3,  -- 3+ pulses per second
                pulseTimer = 0,
                damage = 15 * level,
                healPercent = 0.3
            }
        else
            player.yellowHalo.radius = 70 + (level * 8)
            player.yellowHalo.damage = 15 * level
        end
    end,
    
    update = function(halo, dt, enemies, player)
        if not halo or not halo.active then
            return
        end
        
        halo.pulseTimer = halo.pulseTimer - dt
        if halo.pulseTimer <= 0 then
            halo.pulseTimer = halo.pulseRate
            halo.justPulsed = true
            
            -- Pulse damages all enemies in range
            local totalDamage = 0
            for _, enemy in ipairs(enemies) do
                if not enemy.dead then
                    local dx = player.x - enemy.x
                    local dy = player.y - enemy.y
                    local distance = math.sqrt(dx * dx + dy * dy)
                    
                    if distance <= halo.radius then
                        enemy.electricPulse = true
                        enemy.pulseDamage = halo.damage
                        totalDamage = totalDamage + halo.damage
                    end
                end
            end
            
            -- Heal based on damage dealt
            halo.healAmount = totalDamage * halo.healPercent
        else
            halo.justPulsed = false
        end
    end,
    
    visual = "yellow_electric_ring"
}

-- MAGENTA HALO: Time bubble (RED damage + BLUE slow + time)
HaloArtifact.MAGENTA = {
    name = "Temporal Halo",
    effect = "time_bubble",
    
    behavior = function(player, level)
        if not player.magentaHalo then
            player.magentaHalo = {
                active = true,
                radius = 85 + (level * 10),
                damage = 8 * level,
                slowPercent = 0.6
            }
        else
            player.magentaHalo.radius = 85 + (level * 10)
            player.magentaHalo.damage = 8 * level
        end
    end,
    
    update = function(halo, dt, enemies, player)
        if not halo or not halo.active then
            return
        end
        
        for _, enemy in ipairs(enemies) do
            if not enemy.dead then
                local dx = player.x - enemy.x
                local dy = player.y - enemy.y
                local distance = math.sqrt(dx * dx + dy * dy)
                
                if distance <= halo.radius then
                    -- Damage over time (RED)
                    enemy.inTimeBubble = true
                    enemy.timeBubbleDamage = halo.damage * dt
                    
                    -- Slow (BLUE)
                    enemy.slowMultiplier = 1.0 - halo.slowPercent
                    enemy.temporalDistortion = true
                else
                    enemy.inTimeBubble = false
                    enemy.slowMultiplier = 1.0
                    enemy.temporalDistortion = false
                end
            end
        end
    end,
    
    visual = "magenta_time_bubble"
}

-- CYAN HALO: Frost aura with drain (GREEN drain + BLUE slow + frost)
HaloArtifact.CYAN = {
    name = "Glacial Halo",
    effect = "frost_drain_aura",
    
    behavior = function(player, level)
        if not player.cyanHalo then
            player.cyanHalo = {
                active = true,
                radius = 80 + (level * 10),
                drainRate = 4 * level,
                slowPercent = 0.4,
                healPercent = 0.4
            }
        else
            player.cyanHalo.radius = 80 + (level * 10)
            player.cyanHalo.drainRate = 4 * level
        end
    end,
    
    update = function(halo, dt, enemies, player)
        if not halo or not halo.active then
            return
        end
        
        for _, enemy in ipairs(enemies) do
            if not enemy.dead then
                local dx = player.x - enemy.x
                local dy = player.y - enemy.y
                local distance = math.sqrt(dx * dx + dy * dy)
                
                if distance <= halo.radius then
                    -- Drain HP (GREEN)
                    enemy.inFrostDrain = true
                    enemy.frostDrainAmount = halo.drainRate * dt
                    
                    -- Slow (BLUE + CYAN)
                    enemy.slowMultiplier = 1.0 - halo.slowPercent
                    enemy.frosted = true
                else
                    enemy.inFrostDrain = false
                    enemy.slowMultiplier = 1.0
                    enemy.frosted = false
                end
            end
        end
    end,
    
    visual = "cyan_frost_drain"
}

-- Main behavior function: Initialize halo
function HaloArtifact.apply(player, level, dominantColor)
    if level <= 0 or not dominantColor then
        return
    end
    
    -- Initialize appropriate halo based on color
    if dominantColor == "RED" then
        HaloArtifact.RED.behavior(player, level)
    elseif dominantColor == "GREEN" then
        HaloArtifact.GREEN.behavior(player, level)
    elseif dominantColor == "BLUE" then
        HaloArtifact.BLUE.behavior(player, level)
    elseif dominantColor == "YELLOW" then
        HaloArtifact.YELLOW.behavior(player, level)
    elseif dominantColor == "MAGENTA" then
        HaloArtifact.MAGENTA.behavior(player, level)
    elseif dominantColor == "CYAN" then
        HaloArtifact.CYAN.behavior(player, level)
    end
end

-- Main update function: Update active halos
function HaloArtifact.update(dt, enemies, player, dominantColor)
    if not dominantColor or not player then
        return
    end

    -- Update active halo
    if dominantColor == "RED" and player.redHalo then
        HaloArtifact.RED.update(player.redHalo, dt, enemies, player)
    elseif dominantColor == "GREEN" and player.greenHalo then
        HaloArtifact.GREEN.update(player.greenHalo, dt, enemies, player)
    elseif dominantColor == "BLUE" and player.blueHalo then
        HaloArtifact.BLUE.update(player.blueHalo, dt, enemies, player)
    elseif dominantColor == "YELLOW" and player.yellowHalo then
        HaloArtifact.YELLOW.update(player.yellowHalo, dt, enemies, player)
    elseif dominantColor == "MAGENTA" and player.magentaHalo then
        HaloArtifact.MAGENTA.update(player.magentaHalo, dt, enemies, player)
    elseif dominantColor == "CYAN" and player.cyanHalo then
        HaloArtifact.CYAN.update(player.cyanHalo, dt, enemies, player)
    end
end

-- Main draw function: Render halo aura rings
function HaloArtifact.draw(player, dominantColor)
    if not dominantColor or not player then
        return
    end

    local centerX = player.x + player.width / 2
    local centerY = player.y + player.height / 2
    local radius = player.width / 2

    -- Get color-specific aura radius and color
    local auraRadius = radius + 20
    local auraColor = {1, 1, 0.3}  -- Default gold

    if dominantColor == "RED" and player.redHalo then
        auraRadius = player.redHalo.currentRadius or (radius + 20)
        auraColor = {1, 0.2, 0.2}  -- Red fire
    elseif dominantColor == "GREEN" and player.greenHalo then
        auraRadius = player.greenHalo.radius or (radius + 30)
        auraColor = {0.2, 1, 0.2}  -- Green drain
    elseif dominantColor == "BLUE" and player.blueHalo then
        auraRadius = player.blueHalo.radius or (radius + 30)
        auraColor = {0.2, 0.4, 1}  -- Blue slow
    elseif dominantColor == "YELLOW" and player.yellowHalo then
        auraRadius = player.yellowHalo.radius or (radius + 25)
        auraColor = {1, 1, 0.2}  -- Yellow electric
    elseif dominantColor == "MAGENTA" and player.magentaHalo then
        auraRadius = player.magentaHalo.radius or (radius + 30)
        auraColor = {1, 0.2, 1}  -- Magenta time
    elseif dominantColor == "CYAN" and player.cyanHalo then
        auraRadius = player.cyanHalo.radius or (radius + 30)
        auraColor = {0.2, 1, 1}  -- Cyan frost
    end

    drawRotatingHaloRing(centerX, centerY, auraRadius, auraColor, love.timer.getTime())
end

-- Process halo damage/healing effects on enemies (called from game state)
function HaloArtifact.processEffects(enemy, player, onKillCallback)
    local HealthSystem = require("src.combat.HealthSystem")
    local VFXLibrary = require("src.effects.VFXLibrary")
    local sites = require("src.Config").groundEffects.sites

    local function enemyCenter(target)
        return target.x + target.width / 2, target.y + target.height / 2
    end

    local function applyHaloKillSynergy(target)
        local x, y = enemyCenter(target)

        if player.haloGlacialPatches then
            GroundEffects.spawn("frost", x, y, {
                radius = player.glacialPatchRadius or sites.haloGlacial.radius,
                duration = player.glacialPatchDuration or sites.haloGlacial.duration,
                slow = player.glacialPatchSlow or sites.haloGlacial.slow,
            })
        end

        if player.haloKillExplosion then
            GroundEffects.spawn("fire", x, y, {
                radius = player.haloExplosionRadius or sites.haloExplosion.radius,
                duration = sites.haloExplosion.duration,
                dps = player.haloExplosionDamage or sites.haloExplosion.dps,
            })
        end

        if player.haloStormChain then
            GroundEffects.spawn("lightning", x, y, {
                radius = player.haloChainRange or sites.haloStorm.radius,
                duration = sites.haloStorm.duration,
                dps = player.haloChainDamage or sites.haloStorm.dps,
            })
        end

        if player.haloHarvestOrbs then
            GroundEffects.spawn("harvest", x, y, {
                radius = sites.haloHarvest.radius,
                duration = sites.haloHarvest.duration,
            })
            HealthSystem.heal(player, player.haloHarvestHeal or 8)
        end
    end

    local function rewardHaloKill(target)
        applyHaloKillSynergy(target)
        if onKillCallback then
            onKillCallback(target)
        end
    end

    -- RED HALO: Fire pulse damage
    if enemy.inFireAura and player.redHalo then
        local died = HealthSystem.takeDamage(enemy, player.redHalo.damage * 0.016) -- Approximate dt
        if died then
            rewardHaloKill(enemy)
        end
        enemy.inFireAura = false
    end

    -- GREEN HALO: Life drain (heal player)
    if enemy.inDrainAura and enemy.drainAmount and player.greenHalo then
        local died = HealthSystem.takeDamage(enemy, enemy.drainAmount)
        HealthSystem.heal(player, enemy.drainAmount * (player.greenHalo.healPercent or 0.5))
        if died then
            rewardHaloKill(enemy)
        end
        enemy.inDrainAura = false
        enemy.drainAmount = nil
    end

    -- YELLOW HALO: Electric pulse damage + heal
    if enemy.electricPulse and enemy.pulseDamage then
        local died = HealthSystem.takeDamage(enemy, enemy.pulseDamage)
        if died then
            rewardHaloKill(enemy)
        end
        enemy.electricPulse = false
        enemy.pulseDamage = nil
    end

    -- Heal player from yellow halo pulse
    if player.yellowHalo and player.yellowHalo.healAmount then
        HealthSystem.heal(player, player.yellowHalo.healAmount)
        player.yellowHalo.healAmount = nil
    end

    -- MAGENTA HALO: Time bubble damage
    if enemy.inTimeBubble and enemy.timeBubbleDamage then
        if player.haloTemporalAmp then
            enemy.timeBubbleDamage = enemy.timeBubbleDamage * (1 + (player.temporalDamageBonus or 0.25))
            local now = love.timer.getTime()
            if (enemy._temporalWardVFXAt or 0) <= now then
                enemy._temporalWardVFXAt = now + 0.45
                local x, y = enemyCenter(enemy)
                GroundEffects.spawn("temporal", x, y, {
                    radius = sites.haloTemporal.radius,
                    duration = sites.haloTemporal.duration,
                    slow = sites.haloTemporal.slow,
                })
            end
        end

        local died = HealthSystem.takeDamage(enemy, enemy.timeBubbleDamage)
        if died then
            rewardHaloKill(enemy)
        end
    end

    -- CYAN HALO: Frost drain (heal player)
    if enemy.inFrostDrain and enemy.frostDrainAmount and player.cyanHalo then
        local died = HealthSystem.takeDamage(enemy, enemy.frostDrainAmount)
        HealthSystem.heal(player, enemy.frostDrainAmount * (player.cyanHalo.healPercent or 0.4))
        if died then
            rewardHaloKill(enemy)
        end
        enemy.inFrostDrain = false
        enemy.frostDrainAmount = nil
    end
end

return HaloArtifact
