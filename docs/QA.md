# QA, Critique and Known Issues

This file is honest about what was checked, how, and what is still weak.

## 1. Build and run checks (done in the build environment)

| Check | Result |
|---|---|
| `godot --headless --import` on a clean project | Pass, no script errors |
| Headless self-test (`godot --headless --path . -- --test`) | Pass, see list below |
| Vulkan Mobile renderer run (software Vulkan, Xvfb, 1280x720) | Pass, 15 screenshots rendered |
| `--export-release "Android" build/wildlands.apk` | Pass, 39.5 MB APK |
| `apksigner verify` | Pass, signed with the release key `CN=Wildlands Ember Valley` |
| `aapt2 dump badging` | `com.dhruvbharti.wildlands`, versionName 1.0.0, versionCode 1, arm64-v8a, minSdk 21, targetSdk 34 |
| Install and play on a real Android phone | **Not done** (no device or emulator in the build environment) |
| Frame rate on a real phone | **Not measured** |

The headless self-test prints and checks:

- world loads, game starts (31 enemies, 52 interactables placed)
- talking to Brann completes quest step 1 and gives 20 coins
- three hits on the training dummy complete step 2
- a beacon cannot be lit while its guards live, and can be lit after they die
- lighting the beacon advances the main quest and unlocks side quests
- buying an upgrade (Vitality) raises max HP to 120
- collecting an Aether Crystal raises max stamina to 108
- save, reset and load keeps coins, step and upgrades
- Ember Bolt damages a target 6 m away and spends 15 focus
- Nova kills a nearby target
- Ember Tonic heals and consumes one tonic
- night flag turns on at 23:00, campfire rest sets dawn and refills tonics
- storm weather reaches rain 1.0
- holding W for 1.5 s moves the player about 9 m

## 2. Bugs found in review and fixed

1. **Terrain was invisible from above.** Triangle winding was reversed, so the
   ground was culled and the water plane showed through. Fixed in
   `scripts/world.gd`.
2. **Sand covered the whole valley.** A leftover line in
   `shaders/terrain.gdshader` forced the sand weight to 1.0. Removed.
3. **Clock was 12 hours off.** `scripts/ui.gd` added 12 to the hour, so noon
   showed as midnight. Now `hours = time_of_day * 24`.
4. **Missing sound `sfx_swing3.wav`.** The third combo swing played a missing
   file. The swing sound now alternates between the two existing files.
5. **Missing glyphs in the HUD.** Some symbol characters (coin, star, essence
   icons) rendered as empty boxes in the default font. Replaced with words.
6. **World map modal was wider than the screen.** Text wrapping width was
   fixed at 790 px. The list now wraps at 430 px.
7. **Boss shared the global enemy stats dictionary.** Editing boss aggro would
   change every enemy of that kind later. `scripts/enemy.gd` now duplicates
   the definition.
8. **SSAO warning on Mobile.** SSAO is a Forward+ only feature. It is turned
   off (it was already ignored by the renderer).
9. **Godot 3 material property names** (`billboard_enabled`) replaced with
   `billboard_mode`.

## 3. Critique against the original request

| Request | Status | Comment |
|---|---|---|
| Realistic 3D lighting without ray tracing | Partly | Sun and moon shadows, sky ambient, ACES tonemap, glow, fog, normal-mapped materials, wetness and lightning are in. Art is stylised low-poly, not photoreal. No SSAO or GI in Mobile. |
| World building | Done | 480 m valley, 9 regions, 4 biomes, river, lake, bridge, ruins, camp, caldera, watchtower. |
| Character design | Done, basic | Player is built from ~30 primitive parts with procedural animation (walk, run, attack, roll, climb, swim, death). Enemies are also primitive rigs. Not skinned models. |
| Missions | Done | 8-step main quest and 4 side quests with HUD tracker and compass markers. |
| Events | Done | Gloom Surge and Starfall at night, weather changes, day roll. |
| Currencies | Done | Coins, Starstone, Gloom Essence. |
| Lots of content | Medium | 12 crystals, 10 chests, 9 signs, 31 enemies, 5 enemy types + boss, ~35-60 min of play. |
| 60 fps on mid-range Android | Unverified | Low/Medium/High presets exist. Measure on the target phone first. |
| Quality settings | Done | Low / Medium / High in the Settings menu. |

## 4. Known limits and next improvements

- **No on-device test yet.** The first thing to do is install the APK on a
  phone: check touch feel, camera sensitivity, and frame rate.
- **Touch controls were not exercised on a touch screen** (only the keyboard
  path was tested). The touch code is in `scripts/ui.gd` (`_handle_touch`,
  `_handle_drag`, `Joystick`).
- **Running in software Vulkan is slow** (about 1-3 s per frame here); that
  says nothing about GPU speed on a phone.
- **Climbing** only works at the watchtower vines, not on any cliff.
- **Audio** is synthesised, so it sounds retro rather than orchestral.
- **Enemies** can be kited around water and rocks; pathing is simple steering
  with collision avoidance.
- **Boss** has three phases (slam, shockwave, adds) but no unique arena
  hazards.
- Exit prints "resources still in use" in headless test. Harmless, comes from
  quitting with tweens alive.

## 5. v1.1.0 visual pass: checks and honest result

| Check | Result |
|---|---|
| `gen_assets.py` and `gen_extra_textures.py` (detail maps, blob shadow, flower) | Pass |
| Headless self-test after the visual pass | Pass, same numbers as v1.0.0 (`TEST DONE step=3`) |
| 15 screenshots rendered with software Vulkan at 1280x720 | Pass, exit 0, no shader errors |
| APK export in CI, arm64-v8a, versionName 1.1.0, versionCode 2 | See the v1.1.0 release page |
| Install and play on a real phone | **Still not done** (no device here) |
| Frame rate on a real phone | **Still not measured** |

What changed visually: every solid material has micro normal and roughness
maps, image materials have roughness and AO maps, the terrain shader has rock
strata, cavity AO, grain, micro normals, snow sheen and rain puddles, water
has a third normal layer and sky-tinted reflection, the sky has a stronger
dawn/dusk band and anti-solar haze, shadows are softer, bloom is stronger,
debanding is on, players and enemies get soft contact shadow decals, and
wildflowers and pebbles are scattered on the grass.

What is still not realistic:

- Geometry is still low-poly: trees are cone/blob crowns, rocks are faceted
  blobs, characters and enemies are jointed boxes, capsules and spheres.
- No skeletal animation or skinned meshes. The rigs animate by rotating parts.
- No SSAO, no screen-space reflections and no global illumination in the
  Mobile renderer. Contact shadows are a blob decal, not true contact shadows.
- Textures are procedural noise at 256 px, not scanned photo textures.
- Character faces, hands and cloth have no real detail.

Frame rate risk: the visual pass adds texture samples (triplanar normal and
roughness on materials, extra terrain/water layers) and two extra multimeshes
(pebbles, flowers). On a mid-range phone the biggest costs are likely the
shadow-casting trees, the triplanar normal maps and the extra ground clutter.
If Medium drops below 60 fps, lower the clutter counts and the grass counts in
`scripts/world.gd`, or switch to Low (2 shadow cascades, 1024 atlas).
