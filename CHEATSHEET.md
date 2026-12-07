# CHROMATIC — Where does X live?

One-page map from "I want to change X" to the file that owns it. For depth see `README.md` (systems/states/controls) and `DESIGN_DOC.md` (mechanics).

## First stops

| I want to… | Go to |
|---|---|
| Tweak any number (balance, sizes, timings, prices) | `src/Config.lua` — every tunable lives here |
| Add / rename a system | `main.lua` `registerSystem` / `initializeSystem` block (boot fails hard otherwise) |
| Add / register a game state | `main.lua` via `src/core/StateManager.lua` |
| Toggle debug (console, F-keys, DebugMenu) | `Config.debug.enabled` → `src/core/GameConfig.lua`; menu in `src/debug/DebugMenu.lua` |
| Branch web vs desktop | `src/core/Runtime.lua` (`Runtime.isWeb()`) |

## A run, frame by frame

| Piece | File |
|---|---|
| Run setup / teardown (`enter`, `startNewRun`) | `src/states/gameplay/PlayingState.lua` |
| Per-frame update order | `src/states/gameplay/playing/PlayingUpdateLoop.lua` |
| Enemy update, contact damage, defeat | `src/states/gameplay/playing/PlayingEnemyFlow.lua` (`endRunDefeat`) |
| Draw order / layers | `src/states/gameplay/playing/PlayingRenderLayers.lua` |
| In-run key/mouse handling | `src/states/gameplay/playing/PlayingInputHandlers.lua` |
| Level-up choice screen | `src/states/gameplay/LevelUpState.lua` |

## Player

| Piece | File |
|---|---|
| Stats, XP, leveling, damage taken | `src/entities/Player.lua` |
| Shooting, projectile trails | `src/entities/PlayerCombat.lua` + `src/Weapon.lua` |
| Movement / input | `src/entities/PlayerInput.lua` |
| Look | `src/entities/PlayerRender.lua` |
| Dash / Blink / Shield | `src/combat/AbilitySystem.lua` + data in `src/data/AbilityLibrary.lua` |
| On-beat dash bonus | `src/gameplay/RhythmDash.lua`, visuals `src/effects/RhythmCrescents.lua` |

## Colors

| Piece | File |
|---|---|
| 2-primary commitment, secondaries, dominant color, projectile stats | `src/gameplay/ColorSystem.lua` (the only live color logic) |
| XP routing by enemy color affinity | `src/gameplay/ColorEconomy.lua` |
| Color effects on hit (root, explode, DoT, …) | `src/combat/AttackSystem.lua` |

## Artifacts & synergies

| Piece | File |
|---|---|
| Collection, levels, level effects, reactive Supernova burst | `src/gameplay/ArtifactManager.lua` |
| Per-artifact behavior | `src/artifacts/<Name>Artifact.lua` (Prism, Halo, Mirror, Lens, Diffraction, Refraction, Aurora, Supernova = visual only) |
| Artifact + color combos | `src/gameplay/SynergySystem.lua` |
| Drops on the ground / pickup | `src/entities/Powerup.lua`, `src/gameplay/PickupSystem.lua` |

## Combat

| Piece | File |
|---|---|
| **All damage to enemies** | `src/combat/HealthSystem.lua` (`takeDamage`) — never touch `hp`/`dead` directly |
| What a kill pays (XP, drops, boss meter, color economy) | `src/spawning/SpawnController.lua` (`onEnemyKilled`), wired from `src/entities/Enemy.lua` `onDeath` |
| Projectile vs enemy hits | `src/combat/ProjectileCollisionSystem.lua` |
| Collision world (bump) | `src/combat/CollisionSystem.lua` |
| Ground zones (slow / pull / DoT fields) | `src/combat/GroundEffects.lua` (logic); `src/effects/VFXLibrary.lua` only draws |
| Lasers | `src/combat/LaserBeam.lua` |

## Enemies & spawning

| Piece | File |
|---|---|
| Spawn pipeline entry | `src/spawning/SpawnController.lua` → `src/spawning/EnemySpawner.lua` |
| Formations | `src/spawning/FormationCatalog.lua` |
| Music-driven spawn rates | `src/spawning/SpawnPolicyMusic.lua` |
| Pooling | `src/spawning/EnemyPool.lua` |
| Enemy entity / AI | `src/entities/Enemy.lua`, `src/data/EnemyBehaviors.lua` |

## Bosses

| Piece | File |
|---|---|
| Production boss (the real one) | `src/boss/BossSystem.lua` (`BossSystem.activeBoss`) |
| Boss trigger / per-frame coordination | `src/boss/BossCoordinator.lua` |
| Boss AI | `src/data/BossBehaviors.lua`; filtering/cooldowns in `src/combat/BehaviorSelector.lua` |
| Boss order / scaling | `src/data/BossProgression.lua` |
| Bullet patterns | `src/data/BulletPatterns.lua`; pure generators in `src/patterns/BulletPatternLibrary.lua` (tested in `tools/patterns/`), turned into projectiles by `src/combat/PatternSpawner.lua` |
| Ring final boss | `src/patterns/RingBoss.lua` (behind `Config.boss.ringBoss.*` flags) |
| Debug-only 9999 HP boss | `src/entities/Boss.lua` — not the real boss |

## Music & audio

| Piece | File |
|---|---|
| Track pick + structure | `src/audio/SongLibrary.lua` |
| BPM, beat, band energy | `src/audio/MusicReactor.lua` (+ `AudioAnalyzer.lua`; desktop only) |
| Sound effects | `src/audio/SFXLibrary.lua` |

## Visuals & UI

| Piece | File |
|---|---|
| Background shader + bloom | `src/render/BackgroundShader.lua` |
| Beat grid accents | `src/gameplay/SimpleGrid.lua` |
| Particles / impact / artifact VFX | `src/effects/VFXLibrary.lua`, `XPParticleSystem.lua`, `FloatingTextSystem.lua` |
| HUD | `src/ui/UISystem.lua` → panels in `src/ui/` (Hud, Artifact, Boss, BossMeter) |
| Colors / fonts / style | `src/render/Theme.lua`, `src/ui/ShellStyle.lua` |
| Window scaling / letterboxing of the 1920×1080 canvas | `src/render/Viewport.lua` |

## Meta, menus, onboarding

| Piece | File |
|---|---|
| Chroma currency, permanent artifact upgrades, save file | `src/core/MetaProgression.lua` |
| Player options (persisted) | `src/core/Settings.lua` |
| End-of-run stats | `src/core/RunSummary.lua`, screen `src/states/outcome/RunSummaryState.lua` |
| Menus | `src/states/menu/` (Menu, Options, Progression shop, Atlas, Tutorial) |
| Tutorial / first-run guidance | `src/gameplay/TutorialSystem.lua`, `OnboardingSequence.lua`, `FirstEncounter.lua` |

## Run, test, ship

| Task | Command |
|---|---|
| Play | `love .` |
| Save-system tests | `luajit tests/meta_progression_test.lua` |
| Pattern tests | `luajit tools/patterns/tests.lua` |
| In-engine self test | `lovec . --selftest` |
| Web build | `powershell -ExecutionPolicy Bypass -File .\scripts\package-web.ps1 -GenerateWebAudio` |
| Deploy | merge to `main` (GitHub Pages) |
| Desktop release | set `Config.debug.enabled = false` first |

Ignore `dist/` (stale build copy) and treat `libs/` as third-party.
