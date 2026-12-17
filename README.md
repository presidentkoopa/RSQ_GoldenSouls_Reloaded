<h1 align="center"><img src="docs/img/title.gif" alt="Golden Souls VR"></h1>

<p align="center"><b>Doom: The Golden Souls in VR. Every gun in your hand, every reload by hand, built out of cubes or as a model.</b><br>
<sub>RSQ Golden Souls Reloaded (RSQGS) · 0.1 · QuestZDoom 17.3</sub></p>

Project conceptualized, directed and coordinated by **PresidentKoopa**. All coding done by agentic **Claude**.

<p align="center"><img src="docs/img/armoury.png" alt="Every Golden Souls VR gun in its cube look, side and three-quarter" width="100%"></p>

<p align="center"><sub>Every gun in its cube look (Gun Look's default), side and three-quarter, rendered from the pack's own
<code>meshes/cube</code> by <code>tools/readme_art/</code>. Not a game screenshot.</sub></p>

**[Install](#install)** · **[The guns](#the-guns)** · **[Reloading](#reloading)** · **[Gun Look](#gun-look)** ·
**[With the series](#with-the-series)** · **[Options](#options)** · **[Progress](#progress)** · **[Credits](#credits)**

| | |
|---|---|
| **Download** | [RSQ_GoldenSouls_Reloaded_0.1.pk3](https://github.com/presidentkoopa/RSQ_GoldenSouls_Reloaded/raw/main/pk3/RSQ_GoldenSouls_Reloaded_0.1.pk3) (31 MB) |
| **Plays on** | QuestZDoom 17.3. No engine changes, no ACS. |
| **Needs** | Doom: The Golden Souls (Remastered 1.4): its two pk3s, loaded first. |
| **What it is** | A VR weapon pack for Batandy's Golden Souls, built to the [RSQ UBQ Series](https://github.com/presidentkoopa/RSQ_UBQSeries) standard. |

<p align="center"><img src="docs/img/divider.png" alt=""></p>

- **Golden Souls' own guns, real in your hands.** Each one fires Golden Souls' own shots, damage and sounds.
- **Reload like you mean it.** The Revolver's cylinder swings out, the Over and Under breaks open, the AK47 and Auto
  Shotgun take a magazine from your other hand, and a dry gun wants its charging handle pulled.
- **Two looks, one switch.** Cube guns made from Golden Souls' own art (the default), or full 3D models. Both hands
  always match.
- **A gun in each hand.** Pick up a second one and the Dual Wield key puts it in your off hand.

<p align="center"><img src="docs/img/divider.png" alt=""></p>

<a name="install"></a><img src="docs/img/h2_install.gif" alt="Install">

```
00_SMD2_00_SuperMarioDoom_Assets_SDMLITE.pk3  ->  00_SMD2_A1_GoldenSouls1_Full_1.4.pk3  ->  RSQ_GoldenSouls_Reloaded_0.1.pk3  ->  RSQ series pk3s
```

- Golden Souls' player class stays, with its jumps.
- Golden Souls' guns become the VR guns by name, wherever they appear (`Replace Weapons` in Test and Debug turns that off).

<p align="right"><a href="#install">top &uarr;</a></p>

<p align="center"><img src="docs/img/divider.png" alt=""></p>

<a name="the-guns"></a><img src="docs/img/h2_the-guns.gif" alt="The guns">

Numbers from the code: `tools/lib/guns.py`, which the build turns into `zscript/rsqgs/guns.zs`. "30 + 1" means thirty in
the magazine and one in the chamber.

| Slot | Gun | Fire | Second trigger | Holds | Reload by hand |
|---|---|---|---|---|---|
| 2 | **Revolver** | one shot a pull | - | 6 | the cylinder swings out, rounds in from your other hand, flick it shut |
| 3 | **Over and Under** | one barrel | **both barrels**, 20 pellets | 2 | breaks open, a shell into each barrel, flick it shut |
| 3 | **Auto Shotgun** | 10 pellets, automatic | - | 8 + 1 | the drum, then the charging handle if it ran dry (it locks back empty) |
| 4 | **AK47** | automatic | - | 30 + 1 | the magazine, then the charging handle if it ran dry |
| 5 | **Cannon** | Golden Souls' cannonball | - | 1 | a muzzle loader: push a cannonball into the muzzle from your other hand; you can see it in the bore while loaded |
| 6 | **Spike Gun** | spikes, from its two barrels in turn | **spike bomb**, 10 spikes from the magazine | 50 + 1 | the spike magazine, then the cross knob if it ran dry |
| 7 | **RailBow** | Golden Souls' rail, after its 8-tic charge | **the scope**: the picture in the rifle's scope, on and off | your arrows | no reload |

<p align="right"><a href="#install">top &uarr;</a></p>

<p align="center"><img src="docs/img/divider.png" alt=""></p>

<a name="reloading"></a><img src="docs/img/h2_reloading.gif" alt="Reloading">

- **By hand (VR Reloading on, the default).** Press Reload: the magazine drops, or the cylinder swings out, or the gun
  breaks open. Pull your off trigger away from the gun to take a magazine or rounds, bring them to the gun, push them
  home. After a dry reload, take the charging handle with your off hand and pull it back.
- **By button.** VR Reloading off, or a gun in each hand: Reload does the whole reload. With two guns, one press reloads
  both.
- **By gesture.** Flick a gun down (or point it down and pull its trigger: Reload Gesture) and that gun reloads.

<p align="right"><a href="#install">top &uarr;</a></p>

<p align="center"><img src="docs/img/divider.png" alt=""></p>

<a name="gun-look"></a><img src="docs/img/h2_gun-look.gif" alt="Gun Look">

**Gun Look**, at the top of the options, switches every gun between **Cube** (the default) and **Original**, in both
hands at once. Each look reloads against its own measurements, and a gun changes look once your off hand is empty and it
is not firing.

- **Real-world guns** (AK47, Over and Under, Auto Shotgun, Revolver): our own model of the gun, sampled into 2 mm cubes,
  each cube coloured from Golden Souls' own art for that gun. The Auto Shotgun is painted straight from Golden Souls'
  sprite, shaded by its model.
- **Golden Souls' own guns** (Cannon, Spike Gun, RailBow): built from Golden Souls' sprites, enlarged four times, every
  colour kept.
- **The test case**: the AK47 at 0.5 mm cubes, 12 million cubes joined into 179,426 faces.

`tools/cube_guns.py` makes the cube meshes (`meshes/cube/`); `python3 tools/build.py --pk3` builds both looks into the
one pk3 (`tools/lib/lookmerge.py`, `tools/lib/meshcube.py`).

<p align="right"><a href="#install">top &uarr;</a></p>

<p align="center"><img src="docs/img/divider.png" alt=""></p>

<a name="with-the-series"></a><img src="docs/img/h2_with-the-series.gif" alt="With the series">

- **RSQ Wheel**: every gun has its card, from Golden Souls' own pickup art.
- **RSQ Grenade**: the quick grenade key throws RSQ Grenade's grenade when it is loaded.
- **The series' buttons**: kick, Dual Wield, Reload, the reload gesture.

<p align="right"><a href="#install">top &uarr;</a></p>

<p align="center"><img src="docs/img/divider.png" alt=""></p>

<a name="options"></a><img src="docs/img/h2_options.gif" alt="Options">

Options > Golden Souls VR Weapons. Every row has its tooltip in the menu.

<!-- GEN:options -->
**Golden Souls VR Weapons**

| Option | Default | What it does |
|---|---|---|
| Gun Look | Cube | Shows your guns as their own models, or built from cubes like Golden Souls' sprites. |
| VR Hands | On | Shows your VR hands on the controllers. |
| Hand Skin Tone | As Drawn | Changes the color of your VR hands. |
| Off-Hand Ammo | On | Shows the loaded rounds of the gun in your off hand on the HUD. |
| **Reloading** | | |
| VR Reloading | On | Reload by hand: drop the magazine, take a new one and push it in. Off, the Reload button reloads the gun for you. |
| Reload Gesture | Flick Down | The move that reloads a gun by gesture: point it down and pull its trigger, or flick it down. |
| Magazine From | Anywhere | Where your off hand can take a fresh magazine: anywhere away from the gun, or low by your belt. |
| Rig Pouch Only | On | With the Tactical Rig loaded, every reload takes its ammo from the rig's pouch only. |
| Shells Per Insert | 4 | How many shells one push loads into the Over and Under. |
| Auto Slide Release | Off | A fresh magazine makes the gun ready to fire. Off, you pull the bolt yourself. |
| Dual Reload Gesture | On | With a gun in each hand, the reload gesture reloads the gun that makes it. |
| **Combat** | | |
| True Bullets | On | Your shots fly as real bullets with glowing trails. Off gives Golden Souls' instant shots. |
| Ballistics | Max | Extra hit effects: chips, dust and sparks off what you hit. Stock is Golden Souls' own. |
| VR Punching | On | A real punch with a free hand or the fists lands a hit. |
| **Weapons** | | |
| Alt-Fires | On | The second trigger fires both barrels, throws the spike bomb and switches the RailBow scope. |
| Recoil | On | Each gun kicks back in your hand when it fires. |
| Two-Hand Grip | QuestZDoom's own setting | Hold a gun with both hands to steady your aim. |
| **Casings** | | |
| Cases From The Port | On | Empty cases fly from each gun's ejection port. |

**Dual Wield**

| Option | Default | What it does |
|---|---|---|
| Dual Wield | On | The Dual button puts your gun's twin in your other hand. |
| Needs A Second Gun | On | You must pick up a second gun before you can carry a pair. |
| **Guns** | | |
| Revolver | On | Lets you hold a Revolver in each hand. |
| Over and Under | On | Lets you hold an Over and Under in each hand. |
| AK47 | On | Lets you hold an AK47 in each hand. |
| Auto Shotgun | On | Lets you hold an Auto Shotgun in each hand. |
| Cannon | On | Lets you hold a Cannon in each hand. |
| Spikegun | On | Lets you hold a Spikegun in each hand. |
| RailBow | On | Lets you hold a RailBow in each hand. |

**Test and Debug**

| Option | Default | What it does |
|---|---|---|
| **Reloading** | | |
| Point Down Angle | 85 (40 to 85) | How far below where you look a gun must point for Point Down, Shoot to reload instead of fire, in degrees. |
| Hip Pouch Depth | 0.35 (0.15 to 0.80) | How far below your eyes the low magazine spot sits, in meters. |
| **Bullets** | | |
| True Bullet Speed | 80.0 (20 to 400) | How fast your bullets fly. 80 is the standard. |
| **Debug** | | |
| Replace Weapons | On | Golden Souls' weapons become the VR guns. Off keeps its own weapons. |
<!-- /GEN:options -->

<p align="right"><a href="#install">top &uarr;</a></p>

<p align="center"><img src="docs/img/divider.png" alt=""></p>

<a name="progress"></a><img src="docs/img/h2_progress.gif" alt="Progress">

**About 85% of the pack's plan, 2026-12-17.**

| | |
|---|---|
| **Done** | All seven guns with their parent's shots, damage and sounds; reloads by hand, by button and by gesture (the Cannon now loads at the muzzle, the Spike Gun takes a magazine); charging handles after a dry reload; dual wield; Gun Look with cube guns at maximum detail; RSQ Wheel cards; tooltips on every option. |
| **Rig** | The rig's robot hand reloads every hand-reload gun in both hands and both looks, including racking the charging handle. The newest code (the shared weapon hooks, the Wheel icons, the Cannon's muzzle loading and the Spike Gun's magazine) has not been through the rig yet. |
| **Next** | A rig pass of the newest code; whatever the owner finds in the headset. |

<p align="right"><a href="#install">top &uarr;</a></p>

<p align="center"><img src="docs/img/divider.png" alt=""></p>

<a name="credits"></a><img src="docs/img/h2_credits.gif" alt="Credits">

- **Doom: The Golden Souls**: Batandy. Its sprites and sounds stay in its own pk3s; nothing of it is in this repo.
- **Meshes** (the Original look; `meshes/SOURCES.txt` has every source and licence): the Revolver is Vanilla+'s; the
  Over and Under is the Double Barrel Coachgun by Pippa; the Auto Shotgun and RailBow are BD22 VR Reloaded's (the Auto
  Shotgun recolored plain red); the Cannon is from Ermac's Pirate Doom VR, model by William Riel; the Spike Gun is the
  Silent Nail Gun by kutejnikov (CC-BY 4.0); the AK47 is `meshes/ak47`.
- **Cube guns**: Voxel CubeKit by TefMeister (`forge_sprite`), with our sprite and model samplers.
- **Sounds** the parent has none for: RS Combat FX.
