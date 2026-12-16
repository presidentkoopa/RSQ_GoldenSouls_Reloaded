# RSQ Golden Souls Reloaded

VR weapons for Doom: The Golden Souls (Remastered 1.4) on QuestZDoom 17.3. Loads on top of Golden Souls, the way
Brutal Wolf VR loads on top of its parent. Part of the RSQ UBQ series.

State, 2026-12-16: meshes chosen and converted. No game code yet.

| Golden Souls weapon | Mesh |
| --- | --- |
| Fist | BD22 VR Reloaded fist |
| Revolver | Vanilla+ revolver |
| Over and Under | Double Barrel Coachgun by Pippa (`meshes/overunder`) |
| Auto Shotgun | BD22 VR Reloaded Assault Shotgun, to be reskinned |
| AK47 | `meshes/ak47` |
| Cannon | Ermac's Pirate Doom VR cannon, model by William Riel (`meshes/cannon`) |
| Spike Gun | Silent Nail Gun by kutejnikov, CC-BY 4.0 (`meshes/spikegun`) |
| RailBow | BD22 VR Reloaded sniper rifle |

`meshes/SOURCES.txt` has every source and licence. The owner allows resizing and retexturing these to sit better
with Golden Souls' look.

- `tools/to_md3.py` converts an FBX or GLB into MD3 parts from a job file (`tools/job_*.json`); the source files go
  in `ref/`, which is not committed. `tools/md3view.py` draws a part map.
- `forge/gs1_revolver.py` is a cube-model Revolver made with Voxel CubeKit, kept as a study (`docs/cube_revolver_look.png`).
