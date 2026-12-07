-- Headless assertion suite. Run via: lovec . --selftest
local results = { passed = 0, failed = 0 }

local function check(name, cond)
    if cond then
        results.passed = results.passed + 1
        print("  ok   - " .. name)
    else
        results.failed = results.failed + 1
        print("  FAIL - " .. name)
    end
end

-- MetaProgression explainer flags
local Meta = require("src.core.MetaProgression")
-- Use a throwaway save so the suite never rewrites the player's real profile.
local TEST_FILE = "selftest_progression.lua"
Meta.setFile(TEST_FILE)
Meta.load()  -- fresh/loaded profile
Meta.clearExplainers()  -- setup: ensure clean state regardless of on-disk data
check("explainer unseen by default", Meta.hasSeenExplainer("chroma_earned") == false)
Meta.markExplainerSeen("chroma_earned")
check("explainer seen after mark", Meta.hasSeenExplainer("chroma_earned") == true)
check("unrelated id still unseen", Meta.hasSeenExplainer("artifact:PRISM") == false)

-- FirstEncounter service
local FE = require("src.gameplay.FirstEncounter")
check("cardFor known artifact", (FE.cardFor("artifact:PRISM") or {}).title ~= nil)
check("cardFor unknown artifact is nil", FE.cardFor("artifact:NOPE") == nil)
check("cardFor chroma_earned", (FE.cardFor("chroma_earned") or {}).title ~= nil)

Meta.load()  -- reset profile view
Meta.clearExplainers()  -- keep state clean after mid-suite load
check("toast empty initially", FE.hasToast() == false)
FE.onArtifact("halo")        -- lowercase on purpose
check("toast queued after first pickup", FE.hasToast() == true)
FE.onArtifact("halo")        -- second time: already seen
FE.dismissToast()
check("toast empties after dismiss", FE.hasToast() == false)
FE.onArtifact("halo")
check("repeat pickup does not re-teach", FE.hasToast() == false)

-- FirstEncounterCard renderer (load-only; visual confirmation deferred to human play-test)
require("src.ui.FirstEncounterCard")
check("card renderer loads", true)

-- clearExplainers regression guard
Meta.markExplainerSeen("chroma_spend")
Meta.clearExplainers()
check("clearExplainers wipes flags", Meta.hasSeenExplainer("chroma_spend") == false)

-- teardown: drop the throwaway save and point back at the real one
for _, suffix in ipairs({"", ".tmp", ".bak", ".corrupt"}) do
    love.filesystem.remove(TEST_FILE .. suffix)
end
Meta.setFile("progression.lua")
print(string.format("SELFTEST: %s (%d passed, %d failed)",
    results.failed == 0 and "PASS" or "FAIL", results.passed, results.failed))
return results
