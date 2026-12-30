# Design Document: Wildlands: Ember Valley

Version 1.1.0

## 1. High concept

A third-person 3D exploration-adventure. You are a Wayfinder who wakes at Camp
Aurora in a wild mountain valley. The Gloom has put out the five valley
beacons and sealed the Ember Caldera. Light the beacons in order, grow strong,
and defeat the Hollow Warden inside the caldera to bring dawn back.

- Platform: Android (arm64, Vulkan, Android 7.0+ in practice) and desktop
  (same project runs on Windows/Linux/macOS in Godot).
- Engine: Godot 4.4.1, Mobile renderer.
- Play time: about 30-45 minutes for the main story; 1-2 hours to 100%.
- Everything is original and procedural: meshes, textures, terrain, sound.

## 2. Design pillars

1. **See it, go there.** Beacons show as tall beams of light. Landmarks are
   visible from far away.
2. **A valley that lives.** Day/night cycle (12 minutes per day), weather,
   wild animals, fireflies at dusk, stars at night, two random events.
3. **Simple to hold, fun to master.** Move, jump, sprint, roll, slash combo,
   dodge, Ember Bolt, Nova burst, tonic heal, climb ledges with vines.
4. **Reward curiosity.** 12 Aether Crystals, 10 chests, 9 signposts with lore,
   an old watchtower, a sunken shrine, a crystal hollow and a boss arena.

## 3. World

The valley is 480 m x 480 m (heightmap 1024 x 1024, max height 95 m, water
level 6 m). A river runs north-south through the middle and feeds Mirror Lake
in the south-east. A river carve and region flattening leave clear paths
between regions.

| Region | Position (x, z) | Theme | Role |
|---|---|---|---|
| Camp Aurora | (-30, 132) | Hearth, tents, Brann | Hub: rest, shop, dummy, start |
| Whisperwood Glade | (-118, 34) | Old pines | Beacon 1, gloomlings |
| Riven Bridge | (22, 40) | River crossing | Beacon 2, the bridge, Gloom Wolves |
| Ashen Ruins | (-112, 84) | Broken columns and dais | Beacon 3, Stone Sentinel |
| Frostpeak | (-148, -118) | Snow, wind, high slope | Beacon 4, sentinel + wraiths |
| Mirror Lake / Sunken Shrine | (64, 108) | Lake island | Beacon 5, wraiths |
| Ember Caldera | (128, -108) | Standing stones, embers, sealed gate | Boss arena: Hollow Warden |
| Old Watchtower | (-72, -28) | Ruined tower with vines | Climb for the cache (Sigil 1) |
| Crystal Hollow | (150, 44) | Giant crystal spires | Wolves, chest with Sigil 2, crystals |

Beacon order and unlock condition: each beacon has a `step` in the main quest.
A beacon can be lit only when (a) the main quest asks for it and (b) all its
guards are dead. Beacons are fast-travel points after they are lit.

## 4. Player

- Third-person camera: orbit with the right stick / drag, zoom with wheel or
  pinch-free buttons, soft collision with terrain.
- Health 100 (+20 per Vitality), Stamina 100 (+15 per Endurance, +8 per
  crystal), Focus 100 (+15 per Spirit). Sword damage 14 (+4 per Might, +6 with
  the Ember Charm).
- **Move**: walk / run 6.1 m/s, sprint 9.8 m/s (uses stamina), swim 3.1 m/s.
- **Jump**: 7.7 m/s; small ledge step-up. **Roll**: 0.42 s, costs 20 stamina,
  short invulnerability window.
- **Slash**: three-hit combo (1.0x, 1.05x, 1.45x with heavy stagger), soft aim.
- **Ember Bolt** (Q): ranged, 15 focus, splash damage.
- **Nova** (R): area burst around the player, 35 focus.
- **Ember Tonic** (F): heals 55% of max health, refill at campfires.
- **Climb**: at the Old Watchtower vines the player climbs a path of points.
- **Death**: respawn at the last campfire / beacon without losing items.

## 5. Enemies

| Enemy | HP | Role | Notes |
|---|---|---|---|
| Gloomling | 34 | Basic melee | Fast, weak; groups |
| Gloom Wolf | 58 | Melee, fast | Pack of 3 guards the bridge |
| Gloom Wraith | 46 | Ranged | Floats, fires Gloom Bolts |
| Stone Sentinel | 150 | Heavy melee | Slam with splash radius, staggers after heavy blows |
| The Hollow Warden | 950 | Boss | 3 phases: slams, ground shockwave, summons adds at low health |

Enemies have a poise/stagger system: heavy hits build stagger and staggered
enemies take extra damage. Kill rewards: coins, Gloom Essence, and quest
progress. At night enemies have more health.

## 6. Progression and economy

- **Coins** (from kills, chests, quests): buy upgrades and tonics.
- **Starstone** (from quests, chests, Starfall event): advanced upgrade cost.
- **Gloom Essence** (from kills): Might upgrades.
- **Upgrades** (5 levels each): Vitality, Endurance, Spirit, Might;
  Tonic Pouch (2 levels). Sold by Brann at camp.
- **Side quests** (unlock with main story steps):
  1. Wolves at the Fold - kill 6 Gloom Wolves.
  2. Lights in the Dark - gather 6 Aether Crystals (reward: Warden's Charm,
     +10 max stamina; crystals also give +8 stamina each).
  3. The Old Watchtower - reach the top via the vines and open the cache.
  4. Lost Offerings - find 3 Warden Sigils (watchtower, Frostpeak chest,
     Crystal Hollow chest). Reward: Ember Charm, +6 sword damage.

## 7. Main quest (8 steps)

1. Speak with Wayfinder Brann.
2. Strike the training dummy 3 times.
3. Light the Whisperwood Beacon.
4. Light the Riven Bridge Beacon.
5. Light the Ashen Ruins Beacon.
6. Climb Frostpeak and light its Beacon.
7. Cross Mirror Lake and light the Sunken Shrine Beacon.
8. Enter the Ember Caldera and defeat the Hollow Warden.

After step 8 the ending screen appears and the player can keep exploring.

## 8. World systems

- **Day/night**: 720 s per day. The sun and moon move; sky colours, fog, sun
  energy, water tint, fireflies and the player's lantern follow the time.
  Night enemies get +22% health.
- **Weather**: clear, cloudy, rain, storm, mist. Random every 80-150 s. Storm
  adds lightning flashes and thunder. Rain wets the terrain, ripples the water
  and starts rain particles and ambience.
- **Random events**:
  - *Gloom Surge* (night): a hunting pack of wolves, wraiths and gloomlings
    spawns 17-26 m around the player, away from camp and the boss arena.
  - *Starfall* (night, rare): three glowing starstones land nearby. Collect
    them for +2 Starstone each before they fade (95 s).
- **Wildlife**: deer herds, rabbits, birds. They flee from the player and from
  fighting.
- **Audio**: music switches by context (title, day, night, battle, boss);
  ambience layers (wind, rain, night insects, water, fire) mix by distance.

## 9. Look and feel

- Palette: deep green forest, warm amber fire and beacons, cold blue frost,
  violet Gloom, teal water, gold sunsets.
- All materials are StandardMaterial3D with generated albedo/normal maps, or
  shaders for terrain, water, foliage, grass, beams and trails.
- Sky, fog and water are tuned together in `scripts/sky_env.gd`.
- UI is drawn with code (`scripts/ui.gd`): hand-drawn panels, compass and
  minimap overlays, custom touch joystick and action buttons.

## 10. Controls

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

## 11. Technical architecture

| File | Role |
|---|---|
| `scripts/game.gd` (autoload `Game`) | Persistent state, quests, shop, save/load |
| `scripts/main.gd` | Builds the scene, game loop, combat, weather, events, sets, shots, self-test |
| `scripts/world.gd` | Heightmap, terrain, water, grass, trees, rocks, platforms, colliders |
| `scripts/sky_env.gd` | Sun, moon, sky, fog, glow, weather, quality |
| `scripts/player.gd` | Player rig and controller |
| `scripts/enemy.gd` | All enemy kinds and the boss |
| `scripts/objects.gd` | Campfire, beacon, chest, crystal, sign, Brann, dummy, tower, gate, spires |
| `scripts/ui.gd` | HUD, touch controls, title, all menus |
| `scripts/fx.gd` | Particles, explosions, floating text, rain |
| `scripts/audio.gd` | Music, SFX and ambience manager |
| `scripts/wildlife.gd` | Deer, rabbits, birds |
| `scripts/kit.gd` | Low-poly mesh and material helpers |
| `shaders/*.gdshader` | Sky, terrain, water, foliage, grass, beam, trail |
| `tools/gen_assets.py` | Generates every texture, WAV, heightmap and POI file |
| `tools/gen_extra_textures.py` | Generates detail normal/roughness, contact shadow and flower textures |

Save data is JSON in `user://wildlands_save.json` and is written on quest
steps, campfire rest, travel and when quitting to title.

## 12. Quality settings

- **Low**: 0.72 3D resolution, 2,500 grass tufts, 300 pebbles, 260 flowers,
  2 shadow cascades, 46 m shadow distance, 1024 shadow atlas, no glow.
- **Medium**: 0.88 3D resolution, 6,500 grass tufts, 620 pebbles, 560 flowers,
  4 shadow cascades, 70 m shadow distance, 2048 shadow atlas, glow.
- **High**: 1.0 3D resolution, 14,000 grass tufts, 1,100 pebbles, 1,000 flowers,
  4 shadow cascades, 100 m shadow distance, 4096 shadow atlas, glow.

## 13. Visual quality (v1.1.0)

- Every procedural solid material (`Kit.mat`) gets a triplanar micro-detail
  normal map and a roughness breakup map, so flat-colour parts read as wood,
  stone, cloth or scratched metal instead of plastic.
- Image textures (`Kit.pbr_mat`) add a roughness map and a light AO map.
- Terrain shader: rock strata bands, cavity AO, grain, a second micro-normal
  layer, snow that is smoother (catches light) and rain puddles that go nearly
  mirror-smooth.
- Water: three scrolling normal layers, stronger Fresnel, sky colour that
  follows the time of day, rain rings and shore foam.
- Sky and lighting: warmer horizon band plus a cool anti-solar haze, ACES
  tonemapping, glow threshold lowered for more highlight bloom, aerial
  perspective on fog, softer sun shadows (`light_angular_distance` 1.35,
  blur 1.7), ACES saturation and contrast grade, debanding enabled.
- Characters: soft round contact shadow decal under the player and enemies.
- Ground clutter: wildflowers and pebbles in two extra multimeshes.
- Foliage and grass: colour drift across canopies, leaf sheen, base AO on
  grass and a `tint_mix` so flower cards keep their own petal colours.

These changes improve material read and lighting, but the geometry is still
procedural low-poly and the characters are still jointed primitive rigs.
