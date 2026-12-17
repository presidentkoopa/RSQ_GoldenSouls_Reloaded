# HANDOFF (2026-12-17)

## UNDONE (next session, 2026-12-17 05:00; owner's order: GNRC, WoS, then the rest)
- Today's code is built and audited but NOT loaded in the engine: Cannon muzzle loading (kind 'muzzle'), Spike Gun
  magazine (top-mounted, rail (0, 0, -1)), gun.zs AltHas/AltSpend, and Agent C's hooks and Wheel icons from before. Load
  check, then `python3 tools/build.py --pk3`, deliver.
- Engine launches need the owner's word each time (owner 2026-12-17: "code fixes only"; auto mode blocked a launch). Ask
  for one batched load check, then build the pk3 and deliver to C:\Users\Command\Desktop\WEAPONTEST.
- The rig robot does not know muzzle loading or a magazine going in downward. Teach it first.

Every gun now loads by hand (owner's charter, 2026-12-17: every gun animated, every VR mechanic, the parent's sounds and
damage). Cannon: a muzzle loader, cap 1 (tools/make_cannonball.py adds a 7 cm ball to the mesh, meshes/cannon/cannon_rig.md3;
the cube Cannon has a bore cut and the ball in it, tools/cube_guns.py ball=True); the ball shows in the bore while loaded
(X_LOADED), the off hand carries it (hold T) and pushes it in at the muzzle (build.py kind 'muzzle': RigPort at the muzzle,
nothing to open); sound rsqgs/ballin (CombatFX RL_MagPlace). Spike Gun: a 50-spike magazine (our mesh's magazine on top,
going in downward: build.py now reads a magazine's rail from where it sits; the cube's spike strip under it, upward), the
cross knob racks (A_CLOSED, 4 cm, Golden Souls' spikechange sounds), the spike bomb takes 10 from the magazine
(gun.zs AltHas/AltSpend; a gun firing from its reserve still pays from the reserve). Built and audited; not yet loaded
in the engine (the owner's no-launch order).


0.1 built and checked on the rig, one run on the owner's own Golden Souls 1.4 (SDMLITE + GS1 pk3s) with RSQ Grenade
loaded (RSQ Controls was loaded too in that run; it is no longer part of rig runs), god mode: loads with no script error; each of the eight guns selected, fired, alt-fired,
reloaded and kicked. Sound log: every gun plays Golden Souls' own fire sound and spawns its real shot (Bulletbill_cannon,
SpikePlayer, SpikeBomb, the rail); reloads start (cylinder open, shells out, magazines out); kick on every gun; RSQ
Grenade's quick grenade throws. Log on the build machine: /tmp/gsrun/runs/gs_real3.log.

Fixed in this pass: a String-to-StateLabel ternary in gun.zs; MODELDEF sprites no actor named (tools/build.py now
writes zscript/rsqgs/sprnames.zs naming them all).

Not shown on the rig: a whole hand reload to full with the off hand, the second gun firing from the off hand, left
hand. The owner tests in the headset.

Rig runs never load RSQ Controls (owner, 2026-12-16): its first-start questions pause the game.

Licences still open: the coach gun (Pippa) and the AK47 model carry none in their files (meshes/SOURCES.txt).

Cube guns at maximum detail (owner, 2026-12-16: no face budget). Real-world guns from real references in Golden Souls' style
(owner): AK47, Over and Under and Revolver are our own models sampled into 2 mm cubes, each colour snapped to the nearest of
Golden Souls' own colours for the gun (its sprite; the Revolver, which has none, the revolver study's); the Auto Shotgun's
model is one colour all over, so it is painted from Golden Souls' sprite and shaded by the model (meshcube.SpritePaint).
Cannon, Spike Gun, RailBow: the sprites, 4 Scale2x passes, every colour. tools/cube_guns.py, tools/lib/meshcube.py.

Batched rig test (2026-12-16, two launches: vr_control_scheme 0 and 10, RSQ Grenade, no RSQ Controls, god mode;
logs /tmp/gsrun/runs/gs_batch_right.log, gs_batch_left.log): with rsr_reload 0 the Reload button reloads each
reloading gun from empty to full, the rounds coming out of the reserve, and it fires again: Revolver 0 -> 6 (reserve
200 -> 194), Over and Under 0 -> 2, AK47 0 -> 30, Auto Shotgun 0 -> 8. Same numbers in both handedness settings (the rig
has no view of the hands, so this shows nothing breaks left-handed, not how it looks). Dual (gs_dual.log, 2026-12-16): after a second AK47 pickup and +user3 the off hand holds RSQGS_Off_AK47 with 30
loaded. Its trigger fires 30 shots, one every 4 tics, its count going 30 -> 25 -> 0, then a dry click; the main AK stays at 30
until its own trigger takes it 30 -> 15. The earlier "count did not drop" was the old probe reading the off gun only
before it fired. Reload by hand: the rig robot (RSQ_UBQSeries tools/wskit/rig) reloads Revolver, Over and Under, AK47 and Auto
Shotgun from empty to full with the off hand, right- and left-handed, then fires (2026-12-16).

Dual-wield reloads (2026-12-16, rig gs_dualreload): the Reload button now answers QuestZDoom's three reload buttons
(BT_RELOAD, BT_MAINHANDRELOAD, BT_OFFHANDRELOAD) as WoS does. With a gun in each hand one press reloads both (AK47s 0 -> 30
each); the Flick Down gesture reloads only the gun that flicked (off-hand AK 0 -> 30, main left at 0).

Gun Look (2026-12-16, owner: cube models as an option, in the menu): the cube pk3 is gone; the regular pk3 carries both looks
(tools/lib/lookmerge.py, gun.zs CheckLook, rsqgs_look). Rig robot, both hands, both looks (robot_gs_cube, robot_gs_orig):
Revolver 0 -> 6, Over and Under 0 -> 2, AK47 0 -> 30, Auto Shotgun 0 -> 8 by hand, drawn with RZ sprites in Cube and RG in
Original. A changed look waits for an empty off hand and a gun not firing.
Maximum-detail cube guns on the rig (robot_gs_cubemax, robot_gs_auto): Revolver, Over and Under, AK47, Auto Shotgun empty to
full by hand in both hands in the cube look. The robot now waits for its hand to arrive after each move: with these meshes
the rig's software renderer runs several tics a frame and a fixed wait read the hand before it had moved.

Gun Look default is Cube (owner, 2026-12-16), Cube listed first in the menu. Next (owner): FX Lab: Guns looks on the cube guns (see Bloom HANDOFF).

Rig robot, cube look, both hands (2026-12-16, robot_*_c2): every hand reload passes, 29 of 30 test shots fired (the last, a Tommy
Gun loaded and chambered, never saw its trigger press: the rig's slow software GL; the test shot now holds 20 tics).

Test case (owner, 2026-12-16: "pick one and go totally nuts"): the cube AK47 at 0.5 mm cubes (q=0.0005 in tools/cube_guns.py;
meshcube._dense fills and joins in arrays): 12.1 million quarter cubes, 179426 faces, Golden Souls' 78 colours. Robot
(robot_gs_aknuts, --window 2500: the software GL crawls with it) reloads it by hand in both hands. Owner: "looks sick".

Actions and menus (2026-12-17): Auto Slide Release is off by default (series standard): after a dry reload the off hand pulls
the charging handle, slide or bolt; the rig robot racks every such gun in both hands and it chambers and fires. The Test and
Debug page now shows its tooltips (it lacked the tooltip menu class).

Agent C pass (2026-12-17): per-gun check against the real or parent gun: Revolver and Over and Under break open, AK47 does not lock
back (as a real AK), Auto Shotgun locks back, RailBow keeps its 8-tic charge and charge sound; True Bullets, Ballistics and True
Bullet Speed rows present; sound audit clean. No change needed beyond the shared gun code (identical to Blood's and Bloom's).

RSQ Wheel (owner, 2026-12-17: every weapon on the Wheel): each class names the parent's own pickup art as Inventory.Icon (our
weapons spawn on TNT1 and draw their model at run time, so the Wheel had no card art); the Pitchfork its first-person sprite.

Rig status (2026-12-17, owner: no more rig launches without his permission): the shared-code changes of this pass (hooks,
bursts, melee path, wind-up options, shot counter, Icon lines) are not yet run on the rig for Golden Souls (its batched run was
stopped by the owner's order); builds and audits are clean.
