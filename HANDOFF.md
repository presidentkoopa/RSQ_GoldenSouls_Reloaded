# HANDOFF (2026-12-16)

0.1 built and checked on the rig, one run on the owner's own Golden Souls 1.4 (SDMLITE + GS1 pk3s) with RSQ Grenade
and RSQ Controls loaded, god mode: loads with no script error; each of the eight guns selected, fired, alt-fired,
reloaded and kicked. Sound log: every gun plays Golden Souls' own fire sound and spawns its real shot (Bulletbill_cannon,
SpikePlayer, SpikeBomb, the rail); reloads start (cylinder open, shells out, magazines out); kick on every gun; RSQ
Grenade's quick grenade throws. Log on the build machine: /tmp/gsrun/runs/gs_real3.log.

Fixed in this pass: a String-to-StateLabel ternary in gun.zs; MODELDEF sprites no actor named (tools/build.py now
writes zscript/rsqgs/sprnames.zs naming them all).

Not shown on the rig: a whole hand reload to full with the off hand, the second gun firing from the off hand, left
hand. The owner tests in the headset.

Rig note: RSQ Controls asks its first-start questions and pauses the game; the rig run presets rsqct_train_asked=1,
rsqct_layout_asked=490588885, rsqct_offer_gen=2.

Licences still open: the coach gun (Pippa) and the AK47 model carry none in their files (meshes/SOURCES.txt).
