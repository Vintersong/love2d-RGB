-- Plain-Lua tests for src/core/MetaProgression.lua (Chroma math + save/recovery).
--
-- No LOVE needed: love.filesystem is replaced by an in-memory stub, so this never
-- touches a real save. Run from the repo root:
--     luajit tests/meta_progression_test.lua      (or)   lua tests/meta_progression_test.lua
-- Prints "OK (n passed)" and exits 0 on success; prints the failure and exits 1 otherwise.

local here = arg and arg[0] or "tests/meta_progression_test.lua"
local root = here:gsub("[/\\]tests[/\\]meta_progression_test%.lua$", "")
if root == here then root = "." end
package.path = root .. "/?.lua;" .. package.path

-- In-memory love.filesystem with LOVE 11 semantics: load returns nil + error on bad syntax,
-- write returns true on success.
local files = {}
local compile = loadstring or load
love = {
    filesystem = {
        getInfo = function(path) return files[path] and { type = "file" } or nil end,
        read = function(path) return files[path] end,
        write = function(path, data) files[path] = data; return true end,
        remove = function(path) files[path] = nil; return true end,
        load = function(path)
            if not files[path] then return nil, "missing" end
            return compile(files[path], "=" .. path)
        end,
    },
}

local Meta = require("src.core.MetaProgression")

local passed = 0
local function ok(cond, msg)
    if not cond then
        io.stderr:write("FAIL: " .. tostring(msg) .. "\n")
        os.exit(1)
    end
    passed = passed + 1
end
local function eq(actual, expected, msg)
    ok(actual == expected, string.format("%s (expected %s, got %s)", msg, tostring(expected), tostring(actual)))
end

local function fresh()
    for k in pairs(files) do files[k] = nil end
    Meta.setFile("test_progression.lua")
    Meta.load()
end

-- Chroma award / spend ------------------------------------------------------------------
fresh()
eq(Meta.getChroma(), 0, "fresh profile has 0 chroma")
eq(Meta.awardChroma(10.9), 10, "award floors fractional amounts")
eq(Meta.awardChroma(-5), 0, "negative award is ignored")
eq(Meta.getChroma(), 10, "balance after awards")
local spent, reason = Meta.spendChroma(11)
ok(spent == false and reason == "insufficient_chroma", "overspend is refused")
eq(Meta.getChroma(), 10, "refused spend leaves balance alone")
ok(Meta.spendChroma(4) == true, "affordable spend succeeds")
eq(Meta.getChroma(), 6, "balance after spend")

-- Artifact purchase pricing ---------------------------------------------------------------
fresh()
Meta.awardChroma(1000)
eq(Meta.getNextArtifactCost("PRISM", 10), 10, "first purchase costs base")
local bought, err, level, cost1 = Meta.purchaseArtifactLevel("prism", 10, 2)  -- lowercase on purpose
ok(bought and err == nil, "first purchase succeeds")
eq(level, 1, "first purchase gives level 1")
eq(cost1, 10, "first purchase charged base")
eq(Meta.getArtifactLevel("PRISM"), 1, "level stored under upper-case key")
eq(Meta.getArtifactPurchaseCount(), 1, "purchase counter increments")
-- level 1, 1 global purchase: 10 * 2 * (1 + 0.25 + 0.03) = 25.6 -> 26
eq(Meta.getNextArtifactCost("PRISM", 10), 26, "second purchase scales by level and global count")
local _, _, _, cost2 = Meta.purchaseArtifactLevel("PRISM", 10, 2)
eq(cost2, 26, "second purchase charged scaled cost")
eq(Meta.getChroma(), 1000 - 36, "balance reflects both purchases")
local capped, capReason = Meta.purchaseArtifactLevel("PRISM", 10, 2)
ok(capped == false and capReason == "max_level", "purchase past max level is refused")
eq(Meta.getChroma(), 964, "refused purchase charges nothing")
local invalid, invalidReason = Meta.purchaseArtifactLevel(nil, 10, 1)
ok(invalid == false and invalidReason == "invalid_artifact", "nil artifact is refused")

-- Refund preview + reset ------------------------------------------------------------------
local preview = Meta.getArtifactRefundPreview(nil, 0.25)
eq(preview.invested, 36, "investment ledger sums purchase costs")
eq(preview.penalty, 9, "penalty is floor(invested * rate)")
eq(preview.refund, 27, "refund is invested - penalty")
eq(Meta.getArtifactRefundPreview(nil, 5).penalty, 36, "penalty rate clamps to 1")
Meta.reset({ refundArtifacts = true, penaltyRate = 0.25 })
eq(Meta.getChroma(), 964 + 27, "reset with refund carries balance + refund")
eq(Meta.getArtifactLevel("PRISM"), 0, "reset clears owned artifacts")
Meta.reset({})
eq(Meta.getChroma(), 0, "reset without refund zeroes chroma")

-- Persistence: round trip, backup, corruption recovery --------------------------------------
fresh()
Meta.awardChroma(50)
Meta.load()
eq(Meta.getChroma(), 50, "saved profile round-trips through load")
ok(files["test_progression.lua.tmp"] == nil, "temp file removed after a clean save")
Meta.awardChroma(25)  -- second save backs up the first
ok(files["test_progression.lua.bak"] ~= nil, "second save writes a backup of the previous file")

files["test_progression.lua"] = "return { chroma = 7"  -- truncated mid-write
Meta.load()
eq(Meta.getChroma(), 50, "truncated main file recovers from backup")
eq(files["test_progression.lua.corrupt"], "return { chroma = 7", "corrupt bytes are preserved")

files["test_progression.lua"] = "return { chroma = 7"
files["test_progression.lua.tmp"] = "return { chroma = 99 }"  -- crash between temp and main write
Meta.load()
eq(Meta.getChroma(), 99, "interrupted save recovers from temp file first")

if setfenv then  -- Lua 5.1 / LuaJIT (what LOVE runs); 5.2+ has no setfenv
    files["test_progression.lua"] = "os.exit(3) return { chroma = 1 }"
    Meta.load()
    ok(Meta.getChroma() ~= 1, "save file cannot call globals (runs in an empty environment)")
end

for k in pairs(files) do files[k] = nil end
files["test_progression.lua"] = "garbage"
Meta.load()
eq(Meta.getChroma(), 0, "unrecoverable profile starts fresh")
ok(files["test_progression.lua.corrupt"] == "garbage", "unrecoverable bytes are still preserved")

print(string.format("OK (%d passed)", passed))
