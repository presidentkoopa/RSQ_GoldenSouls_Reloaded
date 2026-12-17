# RSQ Golden Souls Reloaded

VR weapons for Doom: The Golden Souls (Remastered 1.4) on QuestZDoom 17.3. Loads on top of Golden Souls, the way
Brutal Wolf VR loads on top of its parent. Part of the RSQ UBQ series.

Load order: `00_SMD2_00_SuperMarioDoom_Assets_SDMLITE.pk3`, `00_SMD2_A1_GoldenSouls1_Full_1.4.pk3`, then
`pk3/RSQ_GoldenSouls_Reloaded_0.1.pk3`, then any RSQ series mods. Golden Souls' player class stays (its jumps).

Every Golden Souls 1 weapon becomes a VR gun with a 3D mesh, firing Golden Souls' own shots and sounds: primary, and
alt where the original has one (Over and Under both barrels, Spike Gun's spike bomb, RailBow's zoom as a scope).
Reloads by hand, by the Reload button or by gesture: cylinder (Revolver), break-open (Over and Under), magazine (AK47,
Auto Shotgun). Cannon, Spike Gun and RailBow never reload, as in the original. Series buttons: kick, Dual from a
second pickup, quick grenade left to RSQ Grenade. Floor pickups are voxels made from Golden Souls' own sprites.

| Golden Souls weapon | Mesh |
| --- | --- |
| Fist | BD22 VR Reloaded fist |
| Revolver | Vanilla+ revolver |
| Over and Under | Double Barrel Coachgun by Pippa (`meshes/overunder`) |
| Auto Shotgun | BD22 VR Reloaded Assault Shotgun, camo replaced with plain red |
| AK47 | `meshes/ak47` |
| Cannon | Ermac's Pirate Doom VR cannon, model by William Riel (`meshes/cannon`) |
| Spike Gun | Silent Nail Gun by kutejnikov, CC-BY 4.0 (`meshes/spikegun`) |
| RailBow | BD22 VR Reloaded sniper rifle |

`meshes/SOURCES.txt` has every source and licence. The owner allows resizing and retexturing these to sit better
with Golden Souls' look: the Auto Shotgun is plain red, the Cannon a Bill Blaster black, the rest brighter and
more saturated (`tools/lib/looks.py`).

## The cube look

Gun Look, at the top of the options menu, switches every gun between its own model and cube guns made from Golden Souls'
own pickup sprites (Voxel CubeKit's forge_sprite; the Revolver is the cube study `forge/gs1_revolver.py`). Both looks are
in the one pk3, and each look reloads against its own measurements; a gun changes look when the off hand is empty and it
is not firing. The Auto Shotgun's magazine, the Over and Under's shells and the RailBow's scope are added art, since the
sprites show none. `tools/cube_guns.py` makes the meshes (`meshes/cube/`); `python3 tools/build.py` builds the cube tree
too and merges it in (`tools/lib/lookmerge.py`, sprite names RZ + the gun's two letters). Look: `docs/cube_look_all_guns.png`.

Rebuild: `python3 tools/build.py --pk3` (audits every sound and model file first).

- `tools/to_md3.py` converts an FBX or GLB into MD3 parts from a job file (`tools/job_*.json`); the source files go
  in `ref/`, which is not committed. `tools/md3view.py` draws a part map.
- `forge/gs1_revolver.py` is a cube-model Revolver made with Voxel CubeKit, kept as a study (`docs/cube_revolver_look.png`).
