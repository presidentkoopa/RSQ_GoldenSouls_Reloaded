# HANDOFF (2026-12-16)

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

Cube look (2026-12-16, owner: no tests for it): RSQ_GoldenSouls_Reloaded_Cube_0.1.pk3, built and audited, never run on
the rig. Faces a gun: AK 6767, Over and Under 4639, Auto Shotgun 4351, Cannon 6717, Spike Gun 7187, RailBow 5077,
Revolver 14803 (heavy for Quest; its forge study has many quarter cubes).
