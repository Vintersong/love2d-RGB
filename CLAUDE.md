# CHROMATIC — LÖVE2D Bullet Heaven

Vampire-Survivors-style bullet heaven in Lua / LÖVE **11.5**, fixed **1920×1080**, developed on Windows.

## Read first
- `CHEATSHEET.md` — one-page "where does X live" lookup.
- `README.md` — authoritative map of systems, states, controls (kept in sync with `src/`).
- `DESIGN_DOC.md` — mechanics depth (color tree §4, artifact synergies §5).
- `PITCH_DECK.md` — stakeholder framing.

Prefer these over re-deriving behavior from code.

## Run & verify
- **Desktop:** `love .` from the repo root. There is no build step for desktop.
  `love` may not be on PATH — invoke the installed `love.exe` directly if `love .` fails.
- **Console output:** gated by `Config.debug.enabled` (currently `true`). F-key debug hotkeys are listed in `README.md`.
- **Web build:** `powershell -ExecutionPolicy Bypass -File .\scripts\package-web.ps1 -GenerateWebAudio` → outputs `dist/chromatic.love` and `dist/web/`.
- After editing Lua, sanity-check it loads (run `love .`).
- Tests: `luajit tests/meta_progression_test.lua` and `luajit tools/patterns/tests.lua` (plain Lua, no LÖVE); `lovec . --selftest` (needs LÖVE, uses a throwaway save).

## Architecture rules
- **Config:** every tunable lives in `src/Config.lua` (required as `"src.Config"`). Don't hardcode balance numbers — add/edit a field there.
- **Boot gate:** systems initialize through `src/core/BootLoader.lua`, registered and method-validated in `main.lua`. Adding a system, or changing a system's public method names, requires updating the `registerSystem` / `initializeSystem` block in `main.lua` — otherwise boot fails hard.
- **States:** registered in `main.lua` via `StateManager` + `hump.gamestate`.
- **Enemy damage:** always go through `HealthSystem.takeDamage`. A kill fires `enemy.onDeath` → `SpawnController.onEnemyKilled` (XP, drops, boss meter, color economy); never set `enemy.dead = true` or subtract `hp` directly, or the kill pays nothing. Run defeat goes through `PlayingEnemyFlow.endRunDefeat(state)`.
- **Ground zones** (slow/pull/DoT fields) live in `src/combat/GroundEffects.lua`; `VFXLibrary` only draws them.
- **Web vs desktop:** behavior branches on `Runtime.isWeb()` (web skips BPM analysis, uses `static` sources and `assets/music_web/*.ogg` instead of WAV). Keep both paths working.

## Do NOT touch or wire in (legacy / non-runtime)
- Live color logic is `src/gameplay/ColorSystem.lua`; canonical boss AI is `src/data/BossBehaviors.lua`.
- Two boss entities exist: `BossSystem.activeBoss` is the production cinematic boss; `src/entities/Boss.lua` (9999 HP) is debug-only.
- `dist/**` is a gitignored build artifact containing **stale duplicate copies** of `src/` and `libs/` (old paths like `src/systems/`). Ignore it in searches and never edit it.

## Conventions
- Modules return a table; PascalCase module names; `Module.method(...)` call style; `local X = require("...")` grouped at the top of the file.
- Vendored libraries live in `libs/*-master/` (hump, flux, bump, moonshine). Treat as third-party — don't edit.
- `Config.debug.enabled` toggles the console window and (via `GameConfig.isDebugMode()`) the F-key debug hotkeys + DebugMenu. Debug mode is always off in the web build. Set it to `false` for desktop release builds.

## Git
- Day-to-day work happens on `devBranch`; PRs target `main`.
- Only pushes to `main` trigger the GitHub Pages deploy (`.github/workflows/pages.yml`; it can also be run manually). Pushing to `devBranch` deploys nothing.
