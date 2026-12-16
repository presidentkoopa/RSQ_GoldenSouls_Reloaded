# HANDOFF (2026-12-16)

The first build was stopped part way by the owner to save usage. Nothing here has been loaded in the game yet.

Done:
- Meshes chosen and converted (`meshes/`, sources in `meshes/SOURCES.txt`): over and under, AK47, spike gun, cannon;
  plus what the stopped build brought in: `meshes/revolver` (Vanilla+), `meshes/autoshotgun` and `meshes/railbow`
  (BD22 VR Reloaded), `meshes/pickups` (voxel floor pickups from the game's own sprites).
- Tools: `tools/to_md3.py`, `md3view.py`, `sprite_vox.py`, and the stopped build's `build.py`, `lib/`, `gunview.py`,
  `make_pickups.py`.
- `src/`: the stopped build's game code so far (`src/zscript/rsqgs`), unfinished and never compiled in the engine.

Owner's rules for this set: loads on top of Golden Souls 1 (Remastered 1.4) and replaces its eight weapons; series
controls; grenade button left to RSQ Grenade; voxel pickups for weapons and ammo; works with either hand; ONE check at
the end with god mode, no launching the game per gun.

Next: finish `src/` for the eight guns in the order Revolver, Over and Under, AK47, Auto Shotgun, Cannon, Spike Gun,
RailBow, Fist; one load to confirm it compiles on the parent; then the one end-of-build suite.
The parent's files are never committed. A partial copy for testing was at /tmp/gs1/GoldenSouls1_partial.pk3 in the
build workspace and may need staging again from Desktop\GOLDENSOULS.

Side study: a cube Cannon made from the game's own sprite (`forge/`, and `forge_sprite.py` on presidentkoopa's fork of
blender-cubekit). The owner will send that upstream once more meshes prove it.
