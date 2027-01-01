# Wildlands: Ember Valley

An original 3D third-person exploration-adventure game for Android, built with
Godot 4.4.1 (Mobile renderer, Vulkan). One valley. Five dark beacons. A force
called the Gloom. Light the beacons, grow strong, and face the Hollow Warden
in the Ember Caldera.

Everything in the game is original and procedural: terrain, meshes, textures,
sound effects and music. No third-party art or audio assets are used.

## Screenshots

These images are rendered by the CI workflow from the real game and committed
to `screenshots/`.

| | |
|---|---|
| ![Camp Aurora](screenshots/02_camp_aurora.png) | ![Whisperwood Glade](screenshots/04_whisperwood.png) |
| ![Mirror Lake](screenshots/07_mirror_lake.png) | ![Crystal Hollow at sunset](screenshots/08_crystal_hollow_sunset.png) |
| ![Combat](screenshots/12_combat.png) | ![Camp at night](screenshots/10_camp_night.png) |
| ![Riven Bridge in rain](screenshots/11_valley_rain.png) | ![World map](screenshots/14_world_map.png) |
| ![Character close-up](screenshots/16_character.png) | ![Shop](screenshots/15_shop.png) |

## Features

- Visual quality pass in v1.1.0: micro-detail normal and roughness maps on all
  solid surfaces, terrain strata and rain puddles, wildflowers and pebbles,
  soft contact shadows under characters, stronger sky colour grading, water
  that reflects the current sky, soft sun shadows and debanding.

- Third-person action: move, sprint, jump, roll, 3-hit slash combo, Ember Bolt,
  Nova burst, Ember Tonic heal, ledge climbing at the Old Watchtower.
- A 480 m x 480 m mountain valley with 9 regions: Camp Aurora, Whisperwood
  Glade, Riven Bridge, Ashen Ruins, Frostpeak, Mirror Lake and the Sunken
  Shrine, Ember Caldera, Old Watchtower and Crystal Hollow.
- 5 enemy types (Gloomling, Gloom Wolf, Gloom Wraith, Stone Sentinel) plus a
  3-phase boss, the Hollow Warden. Stagger system, night bonus for enemies.
- 8-step main quest and 4 side quests, with HUD tracker, compass and world map.
- 3 currencies (Coins, Starstone, Gloom Essence) and a shop with 6 upgrades.
- Collectibles: 12 Aether Crystals, 10 chests, 3 Warden Sigils, 9 lore signs.
- Living world: 12-minute day/night cycle, weather (clear, cloudy, rain, storm,
  mist), random night events (Gloom Surge, Starfall), deer, rabbits, birds,
  fireflies, stars and lightning.
- Lighting without ray tracing: sun and moon shadows, sky ambient, ACES
  tonemapping, glow, fog, wet terrain in rain, normal-mapped materials.
- Synthesised music (title, day, night, battle, boss) and ambience layers.
- Quality settings: Low / Medium / High. Save and load. Desktop + touch input.

## Install the APK

1. Open the [Releases page](https://github.com/dhruvbharti6060/wildlands/releases)
   and download `wildlands.apk` from release `v1.2.2`.
2. On the Android phone, allow install from unknown sources for the browser or
   file manager.
3. Open the APK and install. The package is `com.dhruvbharti.wildlands`,
   arm64-v8a, Android 7.0 or newer in practice.

The APK is built and signed by the GitHub Actions workflow in
`.github/workflows/android-release.yml`. It needs `KEYSTORE_B64`,
`KEYSTORE_USER` and `KEYSTORE_PASS` repository secrets. The same workflow
renders the screenshots and commits them to `main`.

## Controls

| Action | Keyboard / mouse | Touch |
|---|---|---|
| Move | W A S D / arrows | Left joystick |
| Camera | Right mouse drag | Drag on right half |
| Sprint | Shift | Sprint button |
| Jump | Space | Jump button |
| Roll | C / Ctrl | Roll button |
| Slash | J / Enter / left click | Attack button |
| Ember Bolt | Q | Bolt button |
| Nova | R | Nova button |
| Tonic | F / 1 | Heal button |
| Interact | E | Interact button |
| Map / Quests / Pause | M or Tab / K / Esc | HUD buttons |

## Build from source

Requirements: Python 3 with `numpy` and `pillow`, Godot 4.4.1 with the Android
export templates, JDK 17, Android SDK (platform 34, build-tools 34.0.0).

1. Generate the assets (textures, WAV files, heightmap, minimap, POI data):

       python3 tools/gen_assets.py
       python3 tools/gen_extra_textures.py

2. Import the project once:

       godot --headless --path . --import

3. Run on desktop:

       godot --path .

4. Export the APK (set your own keystore in `export_presets.cfg` or the
   `GODOT_ANDROID_KEYSTORE_*` environment variables):

       godot --headless --path . --export-release "Android" build/wildlands.apk

Dev helpers:

- `godot --headless --path . -- --test` runs the in-game self-test and exits.
- `godot --path . -- --shots <dir>` renders 16 reference screenshots.

The generated assets and the APK are not committed. Run `gen_assets.py` and
`gen_extra_textures.py` (or the CI workflow) to create them. The CI workflow
runs the shot mode with software Vulkan and Xvfb and commits the PNGs to
`screenshots/`. Screenshots do not go into the APK.

## Project layout

| Path | Role |
|---|---|
| `project.godot`, `main.tscn`, `export_presets.cfg` | Godot project and Android export preset |
| `scripts/game.gd` | Autoload `Game`: state, quests, shop, save/load |
| `scripts/main_base.gd`, `scripts/main.gd` | Main scene, game loop, combat, events, dev tools |
| `scripts/world.gd` | Terrain, water, trees, rocks, platforms |
| `scripts/sky_env.gd` | Sun, moon, sky, fog, glow, weather, quality |
| `scripts/player.gd` | Player rig and controller |
| `scripts/enemy.gd` | Enemies and the boss |
| `scripts/objects.gd` | Campfire, beacons, chests, crystals, signs, Brann, gate |
| `scripts/ui_core.gd`, `scripts/ui_panels.gd`, `scripts/ui.gd` | HUD, touch controls, title, menus |
| `scripts/fx.gd`, `scripts/audio.gd`, `scripts/wildlife.gd`, `scripts/kit.gd` | Effects, audio, animals, mesh helpers |
| `shaders/*.gdshader` | Sky, terrain, water, foliage, grass, beam, trail |
| `tools/gen_assets.py` | Generates all textures, audio and world data |
| `tools/gen_extra_textures.py` | Generates detail, contact shadow and flower textures |
| `docs/` | Design, roadmap, research and QA notes |
| `.github/workflows/android-release.yml` | CI build and release upload |

## Documentation

- [Design document](docs/DESIGN.md)
- [Roadmap](docs/ROADMAP.md)
- [Research notes](docs/RESEARCH.md)
- [QA and known issues](docs/QA.md)

## Known limits

- The game has not been installed or played on a real Android phone yet. Frame
  rate is not measured. Test Low / Medium / High on the target phone.
- Touch controls exist but were not exercised on a touch screen in the build
  environment (keyboard path was tested).
- Art is still stylised low-poly, not photoreal. v1.1.0 adds material detail,
  lighting and ground clutter, but meshes (trees, rocks, characters) keep their
  simple shapes. No SSAO or global illumination in the Mobile renderer.
- Characters, enemies and animals are now skinned rigs with skeletal
  locomotion, but animation is still procedural rather than authored clips;
  no facial animation beyond head/neck motion.
- Debris such as pebbles, flowers, grass and foliage can cost frame time on
  weak phones. Lower the quality setting if the frame rate drops.
- Climbing works only at the watchtower vines.
- Audio is synthesised, so it sounds retro.
- Enemies use simple steering; they can be kited around water and rocks.
