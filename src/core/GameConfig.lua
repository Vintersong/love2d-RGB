-- GameConfig.lua
-- Central configuration for game-wide settings and shared instances
-- Replaces global variable usage for better encapsulation

local GameConfig = {}
local Config = require("src.Config")

-- Screen dimensions (constant for this game)
GameConfig.screenWidth = 1920
GameConfig.screenHeight = 1080

-- Music reactor instance (set during initialization)
GameConfig.musicReactor = nil

-- Debug mode (F-key hotkeys + DebugMenu) follows Config.debug.enabled.
-- setDebugMode() can still override it at runtime.
GameConfig.debugMode = Config.debug.enabled == true

-- Whether a run is currently in progress (used to show Continue on the main menu).
GameConfig.activeRun = false

-- Boss system color (used for visual effects)
GameConfig.currentShipColor = nil

-- Initialize config with game systems
function GameConfig.init(musicReactor, screenWidth, screenHeight)
    GameConfig.musicReactor = musicReactor
    GameConfig.screenWidth = screenWidth or 1920
    GameConfig.screenHeight = screenHeight or 1080
    
    print(string.format("[GameConfig] Initialized: %dx%d, music: %s",
        GameConfig.screenWidth,
        GameConfig.screenHeight,
        musicReactor and "enabled" or "disabled"
    ))
end

-- Get music reactor instance
function GameConfig.getMusicReactor()
    return GameConfig.musicReactor
end

-- Get screen dimensions
function GameConfig.getScreenSize()
    return GameConfig.screenWidth, GameConfig.screenHeight
end

-- Check if debug mode is enabled
function GameConfig.isDebugMode()
    -- Never in the web build: it deploys publicly and no packaging step flips the flag.
    if Config.runtime and Config.runtime.web then
        return false
    end
    return GameConfig.debugMode
end

-- Set debug mode (useful for build configurations)
function GameConfig.setDebugMode(enabled)
    GameConfig.debugMode = enabled
    print(string.format("[GameConfig] Debug mode: %s", enabled and "enabled" or "disabled"))
end

function GameConfig.setActiveRun(value)
    GameConfig.activeRun = value
end

function GameConfig.hasActiveRun()
    return GameConfig.activeRun
end

return GameConfig
