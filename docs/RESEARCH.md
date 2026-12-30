# Research Notes: Wildlands: Ember Valley

This note records the design research behind the game. It looks at well known
third-person exploration games that run on phones and at the lighting methods
that a mid-range Android phone can afford without ray tracing.

## 1. Comparable games

| Game | What it does well | What we borrow | What we avoid |
|---|---|---|---|
| Genshin Impact (mobile) | Open world with visible landmarks, gliding, elemental skills, daily rhythms | Far landmarks (beacon beams), one-button skills with cooldown, clear region identity | Gacha systems, huge install size, stamina gating of exploration |
| The Legend of Zelda: Breath of the Wild | "See it, go there" world design, weather, day-night, climbing | Beacon beams as guidance, climbing a tower for a reward, weather and night changing how you play | Physics sandbox complexity, weapon breakage |
| Skyrim | Dense points of interest, readable map, quest log with compass markers | Compass bar with markers, quest log, signposts, lore signs | Large dialogue trees, hundreds of items |
| Oceanhorn 2 / mobile action RPGs | Touch controls that work with two thumbs, short play sessions | Left joystick + right action cluster, auto-save at campfires | Linear chapter structure |
| Immortals Fenyx Rising | Light tone, narrated landmarks, beacons | Short lore text when using a sign or beacon | Large voiced content |

## 2. What players expect on a phone

- **Thumb-friendly controls.** A virtual stick on the left, action buttons on
  the right, drag anywhere on the right half to turn the camera.
- **Short sessions.** Auto-save at campfires, fast travel between lit beacons,
  and a main quest that can finish in about 30-45 minutes.
- **Readable goals.** One main objective on the HUD at all times, plus a
  compass marker. Side quests unlock as the story moves.
- **Fair screen space.** The HUD keeps the centre of the screen clear.

## 3. Lighting without ray tracing on mobile

Ray tracing is not usable on mid-range phones. The game gets a realistic look
from cheaper methods:

1. **One sun and one moon** as directional lights with real-time shadows.
   Shadow distance and atlas size scale with the quality setting.
2. **Procedural sky shader** gives the ambient colour, the horizon colour and
   the sun disc. It also colours the fog and the water "sky tint" so that the
   world looks like one scene.
3. **Tone mapping + glow** (ACES style filmic curve and bloom through a WorldEnvironment).
4. **Fog** for depth and for weather (mist and rain increase the density).
5. **Normal-mapped PBR materials** on terrain, rock, wood and foliage; the
   terrain shader blends grass, rock, sand and snow by height and slope.
6. **Wetness and rain** darken and gloss the terrain and add ripple normals to
   the water.
7. **Point lights** only where they matter: campfire, lit beacons, lantern, boss
   braziers, projectiles, fireflies. Mobile limits the count per object.
8. **Fake bounce light**: a cool ambient colour from the sky and a warm bounce
   colour from the sun, set every frame from the sun height.
9. **Screen-space ambient occlusion** is requested but the Mobile renderer
   ignores it (it is a Forward+ feature). It is left in as a no-op for future
   desktop builds (see docs/QA.md).

## 4. Performance budget (target: 60 fps on a mid-range phone)

- Vulkan **Mobile** renderer, one pass per frame, MSAA off, FXAA on.
- Vegetation is drawn with two MultiMesh groups (grass, trees) and fades out
  at distance. Grass count, shadow distance, 3D resolution scale and glow all
  drop with the quality setting (Low / Medium / High).
- Terrain is one 128x128 grid mesh, water is one quad, both with shaders.
- Each creature and enemy is built from low-poly primitives; no skinned meshes
  on enemies, and the player rig is about 30 primitive parts animated in code.
- Collision is analytic (heightmap sampling plus a list of circles), not done
  with a physics engine, so there are no physics broad-phase costs.

## 5. Audio

All sounds are synthesised by `tools/gen_assets.py` (WAV, 16-bit mono):
swings, hits, footsteps, spells, UI, campfire, water, night crickets, wind,
rain, thunder and four short music tracks (day, night, battle, boss) plus the
title theme.
