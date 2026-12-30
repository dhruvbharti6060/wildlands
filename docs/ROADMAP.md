# Roadmap

## v1.0.0 (this release)

- [x] 480 m valley with river, lake, nine regions and four biomes
- [x] Third-person controller: run, sprint, jump, roll, swim, climb
- [x] Sword combo, Ember Bolt, Nova, tonics
- [x] Five enemy kinds and one three-phase boss
- [x] 5 beacons, 10 chests, 12 Aether Crystals, 9 signposts with lore
- [x] Main quest (8 steps) and 4 side quests
- [x] Shop with 5 upgrade lines, 3 currencies
- [x] Day/night cycle, 5 weather types, 2 random events
- [x] Wildlife, fireflies, particles, procedural audio and music
- [x] Touch controls and keyboard/mouse controls
- [x] Save/load, title screen, pause, settings with Low/Medium/High quality
- [x] Android arm64 signed release build

## v1.1 (planned)

- [ ] Controller (gamepad) support
- [ ] More side quests in the north-east and a second mini-boss
- [ ] Weapon skins bought with Starstone
- [ ] Optional daily challenge: clear a region before dawn
- [ ] Photo mode

## v1.2 (planned)

- [ ] Second valley (snow coast) connected by the river
- [ ] Mount and boats
- [ ] Localisation (Hindi, Spanish, French)
- [ ] Cloud save

## Known limits to improve first

- Enemies and the player use primitive rigs; real skinned meshes would look
  better, at the cost of larger files and more GPU skinning work.
- The Mobile renderer ignores screen-space ambient occlusion.
- Frame rate was not measured on a real phone yet. Measure on a target device
  and tune the quality presets (see docs/QA.md).
