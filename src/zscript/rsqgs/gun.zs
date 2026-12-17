// RSQGS_Gun: base of every Golden Souls Reloaded gun.
//
// The gun is drawn from separate meshes, one psprite layer per moving part, each with its own
// MODELDEF frame of the gun's sprite:
//   A body   B magazine / clip / warhead (or the held round)   C action (bolt, slide, pump, barrels)
//   D extra (chambered round, spinning barrels)   E a loose round / shell held in the off hand
// Parts move through ModifyBobLayer3D (translation) and ModifyBobPivotLayer3D (hinges), so nothing
// is hidden or swapped. A part in the off hand is a layer of the off-hand weapon (RSQ_Hands),
// which QuestZDoom renders at the off controller.
//
// Feeds:   MAG    detachable magazine on a rail (pouch -> hand -> rail -> seated; drop / pull out)
//          PORT   rounds or shells pushed in one handful at a time at a loading port
//          DIRECT fires straight from the reserve (flamethrower, Gatling)
// Actions: NONE   self-loading, nothing to work
//          OPEN   open bolt: cock once, it stays back, closes when the magazine runs dry (MP40)
//          CLOSED spring-return bolt or slide: rack to chamber; may lock back when empty
//          MANUAL bolt or pump that stays where you leave it: back to eject, forward to chamber
//          BREAK  hinge or swing-out (M30 barrels, revolver cylinder): open to load, close to fire

class RSQGS_Gun : Weapon abstract
{
	const L_MAG   = 2150;	// 2140 / 2141 are RSQ LaserSight's: with both loaded the magazine and bolt vanished
	const L_BOLT  = 2151;
	const L_EXTRA = 2152;
	const L_HELD  = 2201;	// caller: RSQ_Hands

	enum EFeed { F_MAG, F_PORT, F_DIRECT };
	enum EAct { A_NONE, A_OPEN, A_CLOSED, A_MANUAL, A_BREAK };
	enum EHeld { H_NONE, H_MAG, H_RAIL, H_BOLT, H_ROUND };
	// the secondary trigger (rsqgs_altfire), each as Golden Souls' own gun has it:
	//   ALT_BOTH     the Over and Under: both barrels at once (its AltFire: 20 pellets, the wider spread, OUFIREB); with one
	//                shell in it the secondary fires that one, as Golden Souls does
	//   ALT_MISSILE  the Spike Gun: the spike bomb (rAltProjectile, rAltCost spikes a shot), with its change-over sounds
	//   ALT_SCOPE    the RailBow: its 4x zoom, here the picture in the rifle's scope, switched on and off
	//   ALT_SELECT   a fire selector (none of Golden Souls' guns has one)
	enum EAlt { ALT_NONE, ALT_SELECT, ALT_BOTH, ALT_MISSILE, ALT_SCOPE };
	int rAlt;
	bool rSlam, semi, both, rifleLoaded, rifleInit;
	bool second;		// two of this gun are carried (dual.zs): set on the main-hand class
	bool stateOnCopy;	// with one of this gun: what is loaded is on its off-hand version right now (dual.zs Carry)

	void LoadRifleBarrel() {}
	enum EExtra { X_NONE, X_CHAMBER, X_SPIN, X_LID, X_BOLT, X_LOADED, X_SCOPE };	// X_SCOPE: the scope's picture, shown while it is on	// X_LOADED: shown while anything is loaded (the Nebelwerfer's rockets)

	// ---- rig (gun frame: metres, x forward, y left, z up, origin at the grip) ----
	Name rReserve, rLoaded, rOriginal;
	Name rSprite;
	int rFeed, rAction, rExtra;
	int rMagCap;
	// magazine
	Vector3 rMagTop, rMagRail, rMagGrab, rMagBottom;
	double rMagRailLen;
	bool rMagConsume;		// spent with its last round (warheads)
	bool rMagEjectEmpty;	// flies out when emptied (Garand clip)
	// loading port
	Vector3 rPort, rRoundGrab;
	int rPortLoad;			// rounds per handful (0: rsr_shell_credit)
	bool rPortNeedOpen;
	// action
	Vector3 rBoltGrab, rBoltAxis;
	bool rSeatCloses;
	// X_LID: a top cover on a hinge (frame D). The belt goes in and out only with it open; the gun fires only with it shut.
	Vector3 rLidGrab, rLidHinge, rLidRot;
	bool lidOpen;
	double lidF, lidFOld;
	// BREAK: fired cases stay in the gun until it is opened, then fall out
	Name rBreakCase;
	Vector3 rMuzzle;		// the muzzle (gun frame, metres): ports.zs; True Bullets start here
	Vector3 rEject;			// where the empty case leaves the gun (gun frame, metres): ports.zs
	int rEjectMode;			// 0 none, 1 right, 2 left, 3 up, 4 down
	double rCarrierTravel;	// X_BOLT: the bolt seen in the ejection port (frame D) rides back this far while the gun is cocked
	double carrier, carrierOld;
	bool rHandleStays;		// open bolt, but the cocking handle does not ride the bolt (BAR, MG 42): it rests forward
	bool hasCase;			// a hand-worked gun: the fired case is still in the chamber
	int spent;		// a locked-back bolt closes by itself when the magazine or clip seats (M1 Garand)
	double rBoltTravel;
	bool rLockBack;
	Vector3 rHinge;			// BREAK: hinge point
	Vector3 rHingeRot;		// BREAK: rotation when fully open (yaw, pitch, roll degrees)
	// extra
	Vector3 rSpinPivot;
	// fire
	Sound sFire, sMagOut, sMagIn, sBoltBack, sBoltFwd, sDry, sLoad;
	// test23, each as Golden Souls' own gun plays it (its SelectAnimation / Fire / FireStop states):
	Sound sDraw;		// brought up
	Sound sFireLast;	// the shot that empties the gun, in place of sFire (M1 Garand: GARF2, the shot with the clip's ping)
	Sound sFireBoth;	// both barrels at once (M30: M30F1)
	Sound sFireStop;	// trigger let go after firing (Gatling spin-down, flamethrower cut-off, Tesla power-off)
	int rPerShot;		// a direct-fed gun's ammunition per shot (the Leichenfaust 1944: 50 energy); 0 = 1
	// Countdowns, never map-time stamps: a stamp travels with the gun to the next map, where the clock starts again and the
	// difference is negative (the last handling sound and the "No ... left" line stayed muted there).
	Sound sCycle; int rCycleAt, cycleIn;	// fired from the reserve: Golden Souls' own reload sound this many tics after each shot
	int rDirectTics;	// fired from the reserve: the whole of Golden Souls' fire and reload time (0 = rTics)
	bool rFireLoops;	// sFire is a loop held while firing (flamethrower, MG 42, Tesla), not a shot
	Sound sIdle;		// a loop while the gun is in the hand and can fire (the flamethrower's pilot light, the Leichenfaust's hum)
	Sound lastSnd; int sndMute; bool firing; int fireHold;
	Sound sLater; int laterIn;	// one handling sound that follows another (the Panzerschreck's last step, the revolver's empties)
	Sound sRailOn;		// played as the part is caught on its rail, in place of the click (the Panzerschreck's first step)
	Sound sEject;		// BREAK: the empties falling out (the revolver)
	bool rNoTrigger;	// the trigger does nothing at all (the fists: swing to punch)
	// MANUAL BOLT AND PUMP (rsqgs_manual), BD22 VR's rule: the hand works the bolt or pump only while it is on it. Option off,
	// or hand elsewhere, the gun cycles itself after the shot with Golden Souls' own two sounds, the case out of the port.
	int cycWait, cyc;
	bool openByHand;		// the hand left the bolt or pump open: with the option on it stays open
	const CYC_BACK = 4;		// tics the bolt or pump takes to come back
	const CYC_FWD = 12;		// the tic it starts forward again (Golden Souls: K98R1 .. 12 tics .. K98R2)
	const CYC_HAND = 35;	// Manual Bolt And Pump on: this long for the hand to get to the part before the gun does it
	// NON-STANDARD RELOADS (rsqgs_nonstandard): guns Golden Souls never reloads by hand (Nebelwerfer, Leichenfaust). Off:
	// they fire straight from the reserve, as Golden Souls has them. direct = fires from the reserve right now.
	bool rNonStd, direct;
	double rSpreadXY, rSpreadZ;
	// GOLDEN SOULS' OWN (decorate/dec_weps.dec), each used by the guns that need it:
	int rPreTics; Sound sPre;			// the wait between the pull and the shot, and its sound (the RailBow's charge: 8 tics)
	bool rRail;						// the shot is Golden Souls' rail (its A_RailAttack, same arguments)
	double rAltSpreadXY, rAltSpreadZ; int rAltBullets;	// ALT_BOTH: both barrels' pattern
	Name rAltProjectile; int rAltCost, rAltTics, rAltInTics; Sound sAlt, sAltIn, sAltOut;	// ALT_MISSILE
	double rAltPitch;					// ALT_MISSILE: thrown this many degrees above the barrel (the spike bomb: 10)
	double rSideOfs; bool sideFlip;	// shots leave left and right of the bore in turn (the Spike Gun's two barrels), map units
	Sound sFireLow; int rLowAt;		// the fire sound once this few rounds are left (the AK47: AKFIRE2 for the last ten)
	double rFireVol;				// the fire sound's volume (Golden Souls plays some at 0.8)
	Name rCaseFlat;					// flat screen: Golden Souls' own casing spawner
	bool rExtraRides;				// frame D rides the break action (the rounds in the cylinder, the shells in the barrels)
	bool scopeOn;					// ALT_SCOPE: the scope's picture is on
	Vector3 rScope;					// ALT_SCOPE: the scope's front lens (gun frame, metres): where its camera sits
	Actor scopeCam;
	bool needLoad;					// a new gun's first load is still to come out of the reserve (FirstLoad)
	// KICK HAPTICS (the series' way, GNRC / WoS gun.zs Kick): after the engine's own pulse, a rumble of the gun's own strength
	// and length in the firing hand, and in the other hand too for the guns held with both.
	const BUZZ_WAIT = 6;
	double rBuzz; int rBuzzTics; bool rBuzzBoth;
	double pendBuzz; int pendTics, buzzWait; bool pendBoth;
	// RELOAD GESTURE (rsq_reload_gesture, BD22 VR's two: 0 Point Down, Shoot / 1 Flick Down)
	double pitchHist[5]; int pitchN; bool flickArmed;
	int rBullets, rDamage, rTics;
	Name rPuff, rCasing, rProjectile;
	bool rAuto, rTracer;
	double rKick;

	// ---- live state ----
	bool magIn, chambered, cocked, lockedBack, isOpen, racked, needRelease;
	int magRounds, held, heldRounds, boltSnap;
	double railS, railSOld, bolt, boltOld, kick, kickOld, grabOfs, spin, spinOld, spinVel, openF, openFOld;
	Vector3 offOld, offVel;
	bool trigOld;
	RSQ_Hands hands;
	bool railOut;			// the magazine on the rail has been outside the seat depth (one pulled from the gun starts inside it)
	bool handsOn;			// our hand is the off-hand weapon: hand reloading works
	int noAmmoWait;
	// DUAL WIELD (dual.zs): an off-hand copy of a gun is the same class with bOffhandWeapon. It takes its pose and trigger
	// from the off controller and draws its parts on layers of its own. With a gun in each hand nothing is free to work a
	// magazine, so each gun reloads by BD22 VR's gesture: point it at the ground and pull its trigger.
	const OFF_LAYERS = 30;
	bool Mine(PlayerInfo plr) { return (bOffhandWeapon ? plr.OffhandWeapon : plr.ReadyWeapon) == self; }
	// QuestZDoom's three reload buttons, any of them (as WoS's RSQ_Flick reads them)
	const RELOAD_BTNS = BT_RELOAD | BT_MAINHANDRELOAD | BT_OFFHANDRELOAD;
	static bool TwoGuns(PlayerInfo plr) { return RSQGS_Gun(plr.OffhandWeapon) != null; }
	RSQGS_Pose gp, op;
	bool lefty;
	// the held part in the off hand (holds.zs, from tools/gen_holds.py): off hand's drawn frame, metres
	int rHoldFrame;
	Vector3 rHeldTop, rHeldAxis, rHeldGrip;
	double rMagMouth;		// how far the magazine's top is inside the gun when seated (metres along the rail)
	double rMagSeat;		// it counts as seated this far from home (BD22 VR's 60% rule, kept reachable: holds.zs)

	// BD22 VR Weapons' reload zones (its rsr_assist.zs), in metres
	const CAPTURE = 0.08;		// radius about the insertion axis, and how far beyond the mouth a part is caught
	const LEAVE = 0.12;			// further out than this it is back in the hand
	const TILT = 0.5;			// cos 60: how far off the axis the held part may point
	const GRABR = 0.10;			// a bolt, slide, pump or seated magazine is taken within this of the hand
	int sprIdx;
	bool rigReady;

	Default
	{
		Weapon.AmmoUse1 0;
		Weapon.AmmoUse2 0;
		Weapon.AmmoGive1 0;
		Weapon.AmmoGive2 0;
		Weapon.BobRangeX 0;
		Weapon.BobRangeY 0;
		+WEAPON.AMMO_OPTIONAL
		+WEAPON.ALT_AMMO_OPTIONAL
		+WEAPON.NOAUTOAIM
		+WEAPON.NOALERT
		+WEAPON.NOAUTOFIRE
	}

	virtual void SetupRig() {}
	// GUN LOOK (rsqgs_look, the options menu): the cube look's own measurements, from its own meshes (tools/lib/lookmerge.py).
	// A gun with no cube model keeps its own.
	virtual void SetupRigCube() { SetupRig(); }
	int look;		// the look the measurements and parts are in now: 0 the gun's own, 1 cubes

	// ---- compact rig setters for SetupRig() ----
	void RigAmmo(Name orig, Name reserve, Name loaded, Name spr, int cap)
	{
		rOriginal = orig; rReserve = reserve; rLoaded = loaded; rSprite = spr; rMagCap = cap;
	}
	void RigMag(Vector3 top, Vector3 rail, double len, Vector3 grab, Vector3 bottom)
	{
		rFeed = F_MAG; rMagTop = top; rMagRail = rail.Unit(); rMagRailLen = len; rMagGrab = grab; rMagBottom = bottom;
	}
	void RigPort(Vector3 port, Vector3 roundGrab, int perLoad, bool needOpen)
	{
		rFeed = F_PORT; rPort = port; rRoundGrab = roundGrab; rPortLoad = perLoad; rPortNeedOpen = needOpen;
	}
	void RigAction(int kind, Vector3 grab, Vector3 axis, double travel)
	{
		rAction = kind; rBoltGrab = grab; rBoltAxis = axis.Unit(); rBoltTravel = travel;
	}
	void RigBullets(Sound snd, double sxy, double sz, int n, int dmg, Name puff, int tics, bool isAuto, Name casing)
	{
		sFire = snd; rSpreadXY = sxy; rSpreadZ = sz; rBullets = n; rDamage = dmg; rPuff = puff; rTics = tics; rAuto = isAuto; rCasing = casing;
	}
	void RigMissile(Sound snd, Name proj, int tics, bool isAuto)
	{
		sFire = snd; rProjectile = proj; rTics = tics; rAuto = isAuto; rTracer = false;
	}
	void RigSounds(Sound magOut, Sound magIn, Sound back, Sound fwd, Sound load)
	{
		sMagOut = magOut; sMagIn = magIn; sBoltBack = back; sBoltFwd = fwd; sLoad = load;
	}

	override void BeginPlay()
	{
		Super.BeginPlay();
		gp = new("RSQGS_Pose");
		op = new("RSQGS_Pose");
		rKick = 0.012;
		rBullets = -1;
		rTics = 4;
		rMagRail = (0, 0, 1);
		rBoltAxis = (-1, 0, 0);
		rPortLoad = 1;
		rTracer = true;
		sDry = "rsqgs/dry";
		rFireVol = 1.0;
		rBuzz = 0.5; rBuzzTics = 6;
		flickArmed = true;
		SetupRig();
		ApplyHold();
		ApplyPort();
		ApplyMuzzle();
		if (rMagMouth <= 0) rMagMouth = rMagRailLen;
		if (rMagSeat <= 0) rMagSeat = 0.008;
		if (rReserve != 'None') AmmoType1 = RSQGS_Util.ClsAmmo(rReserve);
		if (rLoaded != 'None') AmmoType2 = RSQGS_Util.ClsAmmo(rLoaded);
		// what is loaded, counted where other mods read it (Weapon.Ammo2: RSQ Gun Cards' watch card): a gun with no loaded-ammo
		// item of Golden Souls' gets the pack's own counter, and an off-hand gun its own (it used to share the main gun's)
		if (rFeed != F_DIRECT && (bOffhandWeapon || !AmmoType2)) AmmoType2 = bOffhandWeapon ? (class<Ammo>)('RSQGS_OffMagCount') : (class<Ammo>)('RSQGS_MagCount');
		let orig = RSQGS_Util.ClsActor(rOriginal);
		if (orig)
		{
			let def = Weapon(GetDefaultByType(orig));
			if (def) AmmoGive1 = def.AmmoGive1;
		}
		if (bOffhandWeapon) AmmoGive1 = 0;	// an off-hand version is the same gun (or its twin, whose pickup already gave): no ammunition of its own
		sprIdx = GetSpriteIndex(rSprite);
		// a gun comes ready to fire
		magIn = true;
		magRounds = rMagCap;
		cocked = true;
		if (rAction == A_CLOSED || rAction == A_MANUAL)
		{
			chambered = true;
			magRounds = max(0, rMagCap - 1);
		}
		if (rAction == A_OPEN && rBoltTravel > 0 && !rHandleStays) bolt = boltOld = rBoltTravel;
		direct = rFeed == F_DIRECT;
		needLoad = !direct;
		rigReady = true;
	}

	// THE FIRST LOAD. Golden Souls counts the rounds in a gun as part of the reserve (its Fire takes one from both); here
	// what is loaded has left the reserve. So a new gun's first load comes out of what the pickup gave, and the number of
	// shots a pickup is worth stays Golden Souls' own.
	void FirstLoad()
	{
		if (!Owner) return;
		needLoad = false;
		if (direct || rFeed == F_DIRECT) return;
		if (!Ammo1) Ammo1 = Ammo(Owner.FindInventory(AmmoType1));
		int want = magRounds + (chambered ? 1 : 0);
		int have = Ammo1 ? Ammo1.Amount : 0;
		int n = min(want, have);
		if (Ammo1) Ammo1.Amount -= n;
		if (n < want)
		{
			if (chambered && n > 0) { magRounds = n - 1; }
			else { chambered = false; magRounds = n; }
			if (rAction == A_CLOSED && !chambered && rLockBack) lockedBack = true;
			if (rAction == A_OPEN && magRounds <= 0) cocked = false;
		}
	}

	// THE SCOPE (ALT_SCOPE; after BD22 VR's live scope, zscript/rsq/scope_real.zs): a camera at the scope's front lens, looking
	// down the barrel, drawn into the camera texture RSQGSSCP (ANIMDEFS.rsqgs) that the scope's glass wears while it is on
	// (the gun's frame D). 4x, Golden Souls' own zoom.
	void ScopeTick(PlayerPawn pm)
	{
		if (!scopeOn || !gp)
		{
			if (scopeCam) { scopeCam.Destroy(); scopeCam = null; }
			return;
		}
		Vector3 at = gp.ToWorld(rScope);
		if (!scopeCam) scopeCam = Actor.Spawn('RSQGS_ScopeCam', at, NO_REPLACE);
		if (!scopeCam) return;
		scopeCam.SetOrigin(at, true);
		scopeCam.angle = gp.ang; scopeCam.pitch = gp.pit; scopeCam.roll = gp.rol;
		TexMan.SetCameraToTexture(scopeCam, "RSQGSSCP", 90.0 / 4.0);
	}

	// this shot's kick in the hands
	void Buzz(double power = -1, int tics = -1, int both = -1)
	{
		double p = power >= 0 ? power : rBuzz;
		int t = tics >= 0 ? tics : rBuzzTics;
		if (p <= 0 || t <= 0) return;
		if (buzzWait > 0 && p < pendBuzz) { buzzWait = BUZZ_WAIT; return; }
		pendBuzz = p; pendTics = t; pendBoth = both >= 0 ? both != 0 : rBuzzBoth;
		buzzWait = BUZZ_WAIT;
	}
	void BuzzNow()
	{
		if (!Owner || !Owner.player || Owner.health <= 0) return;
		int h = bOffhandWeapon ? 1 : 0;
		RSQGS_Buzzer.Start(Owner, h, pendBuzz, pendTics);
		if (pendBoth && !TwoGuns(Owner.player)) RSQGS_Buzzer.Start(Owner, 1 - h, pendBuzz * 0.6, pendTics);
	}

	// THE RELOAD GESTURE (BD22 VR's rsq_reload_gesture; a lone gun answers it too, as GNRC and WoS have it).
	// Point Down, Shoot is asked by the trigger (A_RSQGSTryFire -> PointedDown). Flick Down is watched here: the barrel drops
	// 45 degrees within 4 tics and ends 40 or more below level; it re-arms above 15 below.
	static int GestureKind(PlayerInfo plr)
	{
		let c = CVar.GetCVar('rsq_reload_gesture', plr);
		return c ? c.GetInt() : 1;
	}
	bool GestureOn(PlayerInfo plr)
	{
		if (direct || rFeed == F_DIRECT) return false;
		if (TwoGuns(plr)) return Opt(plr, 'rsq_flick', true);
		return true;
	}
	bool PointedDown(PlayerPawn pm)
	{
		if (!gp || !pm.player || GestureKind(pm.player) != 0 || !GestureOn(pm.player)) return false;
		let c = CVar.GetCVar('rsq_offscreen_deg', pm.player);
		double deg = c ? clamp(c.GetFloat(), 40, 85) : 85;
		double cp = cos(pm.pitch);
		Vector3 view = (cp * cos(pm.angle), cp * sin(pm.angle), -sin(pm.pitch));
		double d = clamp(gp.f dot view, -1, 1);
		double off = acos(d);
		return (off >= deg && gp.f.z < view.z) || off >= 120;
	}
	bool NeedsReload() { return Ammo1 && Ammo1.Amount > 0 && Loaded() < rMagCap + ((rAction == A_CLOSED || rAction == A_MANUAL) ? 1 : 0) && !(magIn && magRounds >= rMagCap); }
	void Gesture(PlayerPawn pm, PlayerInfo plr)
	{
		double p = asin(clamp(gp.f.z, -1, 1));
		for (int i = 4; i > 0; i--) pitchHist[i] = pitchHist[i - 1];
		pitchHist[0] = p;
		if (pitchN < 5) { pitchN++; return; }
		if (p > -15) flickArmed = true;
		if (GestureKind(plr) != 1 || !GestureOn(plr) || !flickArmed || held != H_NONE) return;
		if (p < -40 && pitchHist[4] - p >= 45)
		{
			flickArmed = false;
			if (NeedsReload() || isOpen || lockedBack) QuickReload(pm);
		}
	}

	// ------------------------------------------------------------------
	// Input
	// ------------------------------------------------------------------

	// The off hand grabs with its trigger. The "Grip" choice is gone: under the series' layout the left grip is bound to
	// nothing and is the engine's two-hand steadying, so it never reached here (it was read as BT_USER4).
	static int GrabButtons(PlayerInfo plr) { return BT_OFFHANDATTACK; }

	clearscope int HudLoaded() const { return direct ? (Ammo1 ? Ammo1.Amount : 0) : (magIn || rFeed == F_PORT ? magRounds : 0) + (chambered ? 1 : 0); }
	int Loaded() { return direct ? (Ammo1 ? Ammo1.Amount : 0) : (magIn ? magRounds : 0) + (chambered ? 1 : 0); }

	static bool Opt(PlayerInfo plr, Name cv, bool def)
	{
		let c = CVar.GetCVar(cv, plr);
		return c ? c.GetBool() : def;
	}
	bool ManualOn() { return Owner && Opt(Owner.player, 'rsqgs_manual', false); }
	// the off hand is where a grab would take the bolt or pump
	bool HandOnPart(Vector3 offG) { return handsOn && (offG - (rBoltGrab + rBoltAxis * bolt)).Length() < GRABR; }

	// ------------------------------------------------------------------
	// Per tic
	// ------------------------------------------------------------------

	// The player's Gun Look. Measurements and parts change together, and only while nothing is in the off hand and the gun
	// is not firing, so a reload never changes shape under the hand.
	void CheckLook(PlayerInfo plr)
	{
		let c = CVar.GetCVar('rsqgs_look', plr);
		int want = c ? clamp(c.GetInt(), 0, 1) : 0;
		if (want == look || held != H_NONE || firing) return;
		int old = sprIdx;
		look = want;
		if (look == 1) SetupRigCube(); else SetupRig();
		ApplyHold();
		ApplyPort();
		ApplyMuzzle();
		if (rMagMouth <= 0) rMagMouth = rMagRailLen;
		if (rMagSeat <= 0) rMagSeat = 0.008;
		sprIdx = GetSpriteIndex(rSprite);
		// the parts already on screen: this gun's layers and the hands' layers showing this gun
		for (let q = plr.psprites; q; q = q.Next)
			if (q.Sprite == old && (q.Caller == self || q.Caller == hands)) q.Sprite = sprIdx;
	}

	override void DoEffect()
	{
		Super.DoEffect();
		let pm = PlayerPawn(Owner);
		if (!pm || !pm.player || !rigReady) return;
		let plr = pm.player;
		if (sndMute > 0) sndMute--;
		if (noAmmoWait > 0) noAmmoWait--;
		if (laterIn > 0 && --laterIn == 0 && sLater) pm.A_StartSound(sLater, CHAN_AUTO);
		if (needLoad) FirstLoad();
		CheckLook(plr);
		if (buzzWait > 0 && --buzzWait == 0) BuzzNow();
		if (rNonStd)
		{
			bool d = !Opt(plr, 'rsqgs_nonstandard', false);
			if (d != direct)
			{
				direct = d;
				if (held != H_NONE) LetGo(pm, false);
				if (d) magIn = true;	// drawn with its cell in
			}
		}

		if (!Mine(plr))
		{
			if (held != H_NONE) LetGo(pm, false);
			if (firing || sIdle) SoundTick(plr, false);
			return;
		}
		SoundTick(plr, true);

		EnsureHands(pm);
		if (bOffhandWeapon || TwoGuns(plr)) handsOn = false;
		if (!handsOn && held != H_NONE) LetGo(pm, false);

		railSOld = railS;
		if (held != H_RAIL && railS < 0) railS = min(0, railS + 0.05);	// a seated magazine slides home
		boltOld = bolt;
		kickOld = kick;
		spinOld = spin;
		carrierOld = carrier;
		carrier += ((cocked ? rCarrierTravel : 0) - carrier) * 0.6;	// an open bolt: held back when cocked, home when not
		openFOld = openF;
		lidFOld = lidF;
		lidF += clamp((lidOpen ? 1.0 : 0.0) - lidF, -0.2, 0.2);
		kick *= 0.5;
		if (kick < 0.0004) kick = 0;
		if (boltSnap > 0) boltSnap--;
		spin += spinVel;
		spinVel *= 0.93;
		if (!(plr.cmd.buttons & (bOffhandWeapon ? BT_OFFHANDATTACK : BT_ATTACK))) needRelease = false;

		// The engine fills in AttackDir / OffhandDir when it first draws a VR frame. A tic can run before that (map start under
		// load): calling them then is a call through a null pointer and the engine dies (seen under gdb, AF_AActor_AttackDir).
		if (!pm.OverrideAttackPosDir) return;
		lefty = RSQGS_Util.Lefty();
		if (!rifleInit) { rifleInit = true; LoadRifleBarrel(); }	// picked up shut: the rifle barrel is loaded if there is a round for it
		// the top cover is a hand-worked part: with Manual Bolt And Pump off it stays shut and the belt box goes on and off under it
		if (rExtra == X_LID && lidOpen && !ManualOn()) { lidOpen = false; Snd(sBoltFwd); }
		if (bOffhandWeapon) gp.SetFrom(pm.OffhandPos, pm.OffhandDir(pm, pm.angle, pm.pitch), pm.OffhandDir(pm, pm.angle, pm.pitch + 90), !lefty);
		else gp.SetFrom(pm.AttackPos, pm.AttackDir(pm, pm.angle, pm.pitch), pm.AttackDir(pm, pm.angle, pm.pitch + 90), lefty);
		op.SetFrom(pm.OffhandPos, pm.OffhandDir(pm, pm.angle, pm.pitch), pm.OffhandDir(pm, pm.angle, pm.pitch + 90));
		offVel = pm.OffhandPos - offOld;
		offOld = pm.OffhandPos;
		if (offVel.Length() > 40) offVel = (0, 0, 0);

		// the middle of the closed off hand, seen from the gun: what reaches for bolts, handles and seated magazines
		Vector3 offG = HandPt((-0.015, 0.02, -0.045));
		int b = plr.cmd.buttons;
		bool trig = handsOn && (b & GrabButtons(plr)) != 0;
		bool press = trig && !trigOld;
		bool release = !trig && trigOld;
		trigOld = trig;

		// the break action eases open / shut
		double ot = isOpen ? 1 : 0;
		openF += clamp(ot - openF, -0.2, 0.2);

		// THE RELOAD BUTTON, read here and not in a weapon state, so no press is dropped while the gun winds down from a shot.
		// (The off hand's gun: handler.zs Buttons.)
		if (!bOffhandWeapon && (b & RELOAD_BTNS) && !(plr.oldbuttons & RELOAD_BTNS)) ReloadButton(pm);
		Gesture(pm, plr);

		switch (held)
		{
		case H_NONE:
			if (press) TryGrab(pm, offG);
			break;

		case H_MAG:
		{
			if (release) { LetGo(pm, true); break; }
			// THE CAPTURE ZONE, as BD22 VR Weapons has it: a cylinder of CAPTURE about the well's axis, from home out to
			// CAPTURE beyond the mouth. The part's top inside it, pointing within 60 degrees of the axis, is caught: from
			// here it is drawn on the axis at the depth the hand has reached, so the hand only pushes along it.
			Vector3 d = HandPt(rHeldTop) - rMagTop;
			double s = d dot rMagRail;
			double lat = (d - rMagRail * s).Length();
			if (LidOK() && lat < CAPTURE && s > -rMagMouth - CAPTURE && s < CAPTURE * 0.5 && (HandDir(rHeldAxis) dot rMagRail) > TILT)
			{
				if (magIn && !rMagConsume)
				{
					// a magazine is still in the gun: it drops for the new one (no reload button needed)
					magIn = false;
					DropMagOnGun(magRounds, 0, false);
					magRounds = 0;
					Snd(sMagOut);
				}
				if (!magIn)
				{
					railS = railSOld = clamp(s, -rMagMouth - CAPTURE, 0);
					ShowGunMag(plr, true);
					ShowHeld(plr, false, 1);
					if (s >= -rMagSeat)
					{
						// caught already at the seat depth (from the side of a pistol's grip: its seat depth is the whole grip):
						// it is home. Through SeatMag, so it sounds, the slide drops and the Garand's bolt closes. (It used to be
						// drawn home but stay in the hand until let go, then seat with no sound: test27.)
						SeatMag(heldRounds);
						heldRounds = 0;
						held = H_NONE;
						break;
					}
					held = H_RAIL;
					railOut = true;
					if (sRailOn) Snd(sRailOn);
					else Owner.A_StartSound("rsqgs/railon", CHAN_AUTO, CHANF_DEFAULT, 0.6);
				}
			}
			break;
		}

		case H_RAIL:
		{
			Vector3 d = HandPt(rHeldTop) - rMagTop;
			double s = d dot rMagRail;
			double lat = (d - rMagRail * s).Length();
			railS = clamp(s, -rMagMouth - CAPTURE, 0);
			if (!railOut)
			{
				// taken from the gun and not yet pulled clear: let go and it is still seated
				if (s < -rMagSeat - 0.02) railOut = true;
				else if (release)
				{
					magIn = true;
					magRounds = heldRounds;
					heldRounds = 0;
					held = H_NONE;
				}
				break;
			}
			if (s >= -rMagSeat)
			{
				// home: it slides the rest of the way by itself (DoEffect eases railS to 0)
				SeatMag(heldRounds);
				heldRounds = 0;
				held = H_NONE;
			}
			else if (release)
			{
				DropMagOnGun(heldRounds, railS, true);
				heldRounds = 0;
				held = H_NONE;
				railS = railSOld = 0;
				ShowGunMag(plr, false);
			}
			else if (lat > LEAVE || s < -rMagMouth - LEAVE)
			{
				held = H_MAG;
				railS = railSOld = 0;
				ShowGunMag(plr, false);
				ShowHeld(plr, true, 1);
			}
			break;
		}

		case H_ROUND:
		{
			if (release)
			{
				// put the rounds back
				if (Ammo1) Ammo1.Amount = min(Ammo1.MaxAmount, Ammo1.Amount + heldRounds);
				heldRounds = 0;
				held = H_NONE;
				ShowHeld(plr, false, 4);
				break;
			}
			// the round's nose, seen from the gun
			Vector3 rG = HandPt(rHeldTop);
			if ((rG - PortNow()).Length() < CAPTURE && PortOpen() && magRounds < rMagCap)
			{
				int n = min(heldRounds, rMagCap - magRounds);
				magRounds += n;
				heldRounds -= n;
				Snd(sLoad);
				cycWait = 12;
				AutoChamber();
				if (heldRounds <= 0)
				{
					held = H_NONE;
					ShowHeld(plr, false, 4);
				}
			}
			break;
		}

		case H_BOLT:
		{
			double p = (offG dot rBoltAxis) - grabOfs;
			bolt = clamp(p, 0, rBoltTravel);
			ActionMoved(bolt);
			if (release)
			{
				held = H_NONE;
				ActionLetGo();
			}
			break;
		}
		}

		if (rAlt == ALT_SCOPE) ScopeTick(pm);
		AutoCycle(offG);
		if (held != H_BOLT && boltSnap <= 0) ActionRest();
		SyncAmmo();
	}

	// MANUAL BOLT AND PUMP off, or the hand not on the part: the bolt or pump works itself (fields above). Back: Brutal
	// Wolfenstein's first sound and the case out of the port. Forward: its second sound and the next round chambered. A gun
	// that loads through its open bolt (Kar98k) stays open when it is empty and closes once rounds are in.
	void AutoCycle(Vector3 offG)
	{
		if (rAction != A_MANUAL || rBoltTravel <= 0) return;
		if (held == H_BOLT) { cyc = 0; return; }
		if (cyc > 0)
		{
			cyc++;
			if (cyc <= CYC_BACK + 1)
			{
				bolt = rBoltTravel * min(1.0, (cyc - 1) / double(CYC_BACK));
				if (cyc == CYC_BACK + 1) { ActionMoved(rBoltTravel, false); if (rPortNeedOpen && magRounds <= 0) cyc = 0; }
			}
			else if (cyc > CYC_FWD)
			{
				bolt = max(0.0, bolt - rBoltTravel / 3);
				if (bolt <= 0) { ActionMoved(0, false); cyc = 0; }
			}
			return;
		}
		bool need = !chambered && (isOpen ? magRounds > 0 : (hasCase || magRounds > 0));
		if (!need || held == H_ROUND) return;
		if (ManualOn() && (HandOnPart(offG) || (isOpen && openByHand))) return;		// the hand is on it, or left it open: the hand does it
		if (cycWait > 0) { cycWait--; return; }
		if (isOpen) { cyc = CYC_FWD; bolt = rBoltTravel; }
		else cyc = 1;
	}

	// AUTO SLIDE RELEASE (rsqgs_slide_auto): with rounds in the gun and nothing chambered, the action is worked for you. A
	// locked-back slide drops, a bolt that does not lock back (StG 44, FG 42, AA-12) chambers, an open bolt is cocked.
	void AutoChamber()
	{
		if (direct || !AutoSlide() || !(magIn || rFeed == F_PORT) || magRounds <= 0 || held == H_BOLT) return;
		if (rAction == A_CLOSED && !chambered && !racked)
		{
			if (lockedBack) { ReleaseSlide(); return; }
			magRounds--; chambered = true;
			boltSnap = 2; bolt = rBoltTravel * 0.6;
			Snd(sBoltFwd);
		}
		else if (rAction == A_OPEN && !cocked)
		{
			cocked = true;
			Snd(sBoltBack);
		}
	}

	// rounds go in: the port needs nothing open, or it is open, or it is a bolt the gun works itself (Manual Bolt And Pump off)
	bool PortOpen() { return !rPortNeedOpen || isOpen || (rAction == A_MANUAL && !ManualOn()); }

	// where the loading port is right now (it rides the swing-out cylinder)
	Vector3 PortNow()
	{
		if (rAction == A_BREAK) return HingeMove(rPort + rBoltAxis * (rBoltTravel * openF));
		return rPort;
	}

	// a point on a part that turns on rHinge (the M30's barrels), where it is with the action openF open. Pitch only: negative
	// pitch = what is ahead of the hinge goes down (the drawing's sign, seen in the engine)
	Vector3 HingeMove(Vector3 p)
	{
		double a = rHingeRot.y * openF;
		if (a == 0) return p;
		Vector3 d = p - rHinge;
		double c = cos(a), s = sin(a);
		return rHinge + (d.x * c - d.z * s, d.y, d.x * s + d.z * c);
	}

	// ---- actions -------------------------------------------------------

	void ActionMoved(double b, bool byHand = true)
	{
		bool back = b >= rBoltTravel * 0.9;
		switch (rAction)
		{
		case A_OPEN:
			if (back && !cocked) { cocked = true; Snd(sBoltBack); }
			break;
		case A_CLOSED:
			if (back && !racked)
			{
				racked = true;
				if (chambered) chambered = false;	// the round in the chamber flies out
				lockedBack = false;
				Snd(sBoltBack);
			}
			break;
		case A_MANUAL:
			if (back && !isOpen)
			{
				isOpen = true;
				openByHand = byHand;
				if (byHand) cycWait = 12;
				if (chambered) chambered = false;	// eject the live round
				cocked = false;
				if (hasCase) { hasCase = false; Eject(); }	// and the spent case, out of the port
				Snd(sBoltBack);
			}
			else if (isOpen && b <= rBoltTravel * 0.1)
			{
				isOpen = false;
				if (magIn && magRounds > 0) { magRounds--; chambered = true; }
				Snd(sBoltFwd);
				if (rSlam && AltOn() && byHand) needRelease = false;	// slam fire: a held trigger fires as the hand brings the pump home
			}
			break;
		}
	}

	void ActionLetGo()
	{
		switch (rAction)
		{
		case A_CLOSED:
			if (racked)
			{
				racked = false;
				if (magIn && magRounds > 0) { magRounds--; chambered = true; }
				else if (rLockBack) { lockedBack = true; return; }
			}
			Snd(sBoltFwd);
			break;
		case A_OPEN:
			if (!cocked) Snd(sBoltFwd);
			break;
		}
	}

	void ActionRest()
	{
		switch (rAction)
		{
		case A_OPEN:   bolt = (cocked && !rHandleStays) ? rBoltTravel : 0; break;
		case A_CLOSED: bolt = lockedBack ? rBoltTravel : 0; break;
		case A_BREAK:  bolt = 0; break;
		// MANUAL: stays where it was left
		}
	}

	bool AutoSlide()
	{
		return Owner && Opt(Owner.player, 'rsqgs_slide_auto', true);
	}

	void ReleaseSlide()
	{
		lockedBack = false;
		if (magIn && magRounds > 0) { magRounds--; chambered = true; }
		Snd(sBoltFwd);
	}

	void ToggleBreak()
	{
		isOpen = !isOpen;
		if (!isOpen) LoadRifleBarrel();	// shutting the Drilling: its rifle barrel takes one round from the Mauser reserve
		Snd(isOpen ? sBoltBack : sBoltFwd);
		if (isOpen) DropSpent();
	}

	// BREAK: the fired cases fall out as it opens
	void DropSpent()
	{
		if (spent <= 0) return;
		class<Actor> cs = RSQGS_Util.ClsActor(rBreakCase);
		for (int i = 0; cs && gp && i < spent; i++)
		{
			let c = Spawn(cs, gp.ToWorld(PortNow() + (frandom(-0.01, 0.01), frandom(-0.01, 0.01), 0)), ALLOW_REPLACE);
			if (c) { c.target = Owner; c.angle = gp.ang + 180 + frandom(-20, 20); c.Vel = (frandom(-1, 1), frandom(-1, 1), frandom(0, 1)); }
		}
		spent = 0;
		Later(sEject, 4);
	}

	void Later(Sound snd, int tics) { if (snd) { sLater = snd; laterIn = tics; } }

	bool LidOK() { return rExtra != X_LID || lidOpen || !ManualOn(); }
	Vector3 LidGrabNow()
	{
		// the grab point rides the cover: up and forward as it opens (close enough for a 10 cm reach)
		return rLidGrab + (0.04, 0, 0.08) * lidF;
	}
	void ToggleLid()
	{
		lidOpen = !lidOpen;
		Snd(lidOpen ? sBoltBack : sBoltFwd);
	}

	void SeatMag(int rounds)
	{
		magIn = true;
		magRounds = rounds;
		Snd(sMagIn);
		Later(sSeatAfter, rSeatAfterTics);
		// the slide stays locked back on a fresh magazine: take it and let it go (Auto Slide Release does it for you)
		if (rAction == A_CLOSED && lockedBack && rSeatCloses) ReleaseSlide();
		else AutoChamber();
	}
	Sound sSeatAfter; int rSeatAfterTics;	// Golden Souls' next reload sound, this long after the part seats

	// ---- grabbing ------------------------------------------------------

	void TryGrab(PlayerPawn pm, Vector3 offG)
	{
		let plr = pm.player;

		// the top cover: take it to swing it open or shut
		if (rExtra == X_LID && ManualOn() && (offG - LidGrabNow()).Length() < GRABR) { ToggleLid(); return; }

		// action: bolt, slide, pump, barrels, cylinder
		if (rAction != A_NONE && rBoltTravel + rHingeRot.Length() > 0)
		{
			Vector3 hg = rBoltGrab + rBoltAxis * (rAction == A_BREAK ? rBoltTravel * openF : bolt);
			if (rAction == A_BREAK) hg = HingeMove(hg);
			if ((offG - hg).Length() < GRABR)
			{
				if (rAction == A_BREAK) { ToggleBreak(); return; }
				held = H_BOLT;
				grabOfs = (offG dot rBoltAxis) - bolt;
				return;
			}
		}

		// seated magazine: take it where the hand would hold it, and pull it out along the rail
		Vector3 mg = rMagTop - rMagRail * ((rHeldTop - rHeldGrip) dot rHeldAxis);
		if (rFeed == F_MAG && !direct && magIn && !rMagConsume && LidOK() && ((offG - mg).Length() < GRABR || (offG - rMagGrab).Length() < GRABR))
		{
			magIn = false;
			heldRounds = magRounds;
			magRounds = 0;
			held = H_RAIL;
			railOut = false;
			railS = railSOld = 0;
			Snd(sMagOut);
			return;
		}

		if (direct || !InPouch(pm)) return;
		int have = Ammo1 ? Ammo1.Amount : 0;
		if (rFeed == F_MAG)
		{
			int n = min(rMagCap, have);
			if (n <= 0) { NoAmmo(pm); return; }
			Ammo1.Amount -= n;
			heldRounds = n;
			held = H_MAG;
			ShowHeld(plr, true, 1);
		}
		else
		{
			int per = rPortLoad;
			if (per <= 0)
			{
				let sc = CVar.GetCVar("rsr_shell_credit", plr);
				per = sc ? clamp(sc.GetInt(), 1, 8) : 1;
			}
			int n = min(per, have);
			if (n <= 0) { NoAmmo(pm); return; }
			Ammo1.Amount -= n;
			heldRounds = n;
			held = H_ROUND;
			ShowHeld(plr, true, 4);
		}
		Owner.A_StartSound("rsqgs/pouch", CHAN_AUTO, CHANF_DEFAULT, 0.7);
	}

	// the reserve is empty: say so (a dry click and a line), at most once a second
	void NoAmmo(PlayerPawn pm)
	{
		if (noAmmoWait > 0) return;
		noAmmoWait = 35;
		pm.A_StartSound(sDry, CHAN_AUTO, CHANF_DEFAULT, 0.8);
		String what = Ammo1 ? Ammo1.GetTag() : "ammo";
		pm.A_Print(String.Format("No %s left", what), 1.5);
	}

	// a point / a direction given in the off hand's drawn frame (a right hand: the engine mirrors it left-right on the
	// off controller), seen from the gun
	// a point / direction of the off hand's DRAWN frame, seen from the gun. The off hand is the mirrored (left) controller for a
	// right-handed player, so its drawn left is the world's right; for a left-handed player it is the right controller, unmirrored.
	Vector3 HandPt(Vector3 d) { return gp.ToLocal(op.ToWorld((d.x, lefty ? d.y : -d.y, d.z))); }
	Vector3 HandDir(Vector3 d) { return gp.DirToLocal(op.DirToWorld((d.x, lefty ? d.y : -d.y, d.z))); }

	// what the off hand shows: a hold frame (0 and up) while it has this gun's part, else -1 open, -2 fist
	clearscope int HandLook()
	{
		if (held == H_MAG || held == H_RAIL || held == H_ROUND) return rHoldFrame;
		if (held == H_BOLT) return -2;
		return -1;
	}

	// THE RSQ TACTICAL RIG'S AMMO POUCH (as BD22 VR Reloaded, its vreload.zs RigPouch): with the rig loaded and its Ammo Pouch
	// on, every magazine, shell and round comes ONLY from the pouch left of the rig's belt buckle. Asked by name
	// (RSQTR_RigService "pouch.at", the off hand: 1 in it, 0 not, -1 no pouch), so nothing needs the rig. "Ammo From the Rig's
	// Pouch Only" (rsr_rig_pouch) off, or no answer: the pack's own rule below.
	static int RigPouch(PlayerPawn pm)
	{
		let c = CVar.GetCVar("rsr_rig_pouch", pm.player);
		if (c && !c.GetBool()) return -1;
		let s = ServiceIterator.Find("RSQTR_RigService").Next();
		if (!s) return -1;
		return s.GetInt("pouch.at", "", 1, 0, pm);
	}

	bool InPouch(PlayerPawn pm)
	{
		int rp = RigPouch(pm);
		if (rp >= 0) return rp == 1;
		let where = CVar.GetCVar("rsr_pouch", pm.player);
		if (!where || where.GetInt() == 0) return true;	// anywhere away from the gun's parts
		double s = RSQGS_Util.Stretch(), u = RSQGS_Util.VUPM();
		double handH = (pm.OffhandPos.z - pm.pos.z) * s / u;
		double eyeH = (pm.player.viewz - pm.pos.z) * s / u;
		let cv = CVar.GetCVar("rsqgs_pouchdrop", pm.player);
		double drop = cv ? cv.GetFloat() : 0.35;
		return handH < eyeH - drop;
	}

	// Off hand lets go of whatever it holds (or the gun is put away).
	void LetGo(PlayerPawn pm, bool fling)
	{
		let plr = pm.player;
		switch (held)
		{
		case H_MAG:
			DropMagInHand(pm, heldRounds, fling);
			ShowHeld(plr, false, 1);
			break;
		case H_RAIL:
			DropMagOnGun(heldRounds, railS, fling);
			ShowGunMag(plr, false);
			break;
		case H_ROUND:
			if (Ammo1) Ammo1.Amount = min(Ammo1.MaxAmount, Ammo1.Amount + heldRounds);
			ShowHeld(plr, false, 4);
			break;
		case H_BOLT:
			ActionLetGo();
			break;
		}
		heldRounds = 0;
		held = H_NONE;
	}

	// Loose magazines. The world mesh has its origin at the magazine's bottom centre.
	void DropMagInHand(PlayerPawn pm, int rounds, bool fling)
	{
		// the magazine's bottom, from where it is in the hand
		Vector3 hb = rHeldTop - rHeldAxis * ((rMagTop - rMagBottom) dot rMagRail);
		SpawnMag(rounds, op.ToWorld((hb.x, lefty ? hb.y : -hb.y, hb.z)), op.ang, op.pit, op.rol, fling);	// mirrored as HandPt is
	}

	void DropMagOnGun(int rounds, double s, bool fling)
	{
		SpawnMag(rounds, gp.ToWorld(rMagBottom + rMagRail * s), gp.ang, gp.pit, gp.rol, fling);
	}

	void SpawnMag(int rounds, Vector3 at, double ang, double pit, double rol, bool fling)
	{
		let m = RSQGS_DropMag(Spawn("RSQGS_DropMag", at, ALLOW_REPLACE));
		if (!m) return;
		m.Init(self, rounds, ang, pit, rol);
		if (fling) m.Vel = offVel;
	}

	// Reload button: drop the magazine / open the action (VR reloading),
	// or a whole reload in one press (rsr_reload off).
	void ReloadButton(PlayerPawn pm)
	{
		let cv = CVar.GetCVar("rsr_reload", pm.player);
		// no hand to reload with (not in VR, or the off hand holds something else): the button does the whole reload
		bool quick = (cv && !cv.GetBool()) || !handsOn;
		if (quick) { QuickReload(pm); return; }
		if (rAction == A_BREAK) { ToggleBreak(); return; }
		if (direct) return;
		if (rExtra == X_LID && !lidOpen && ManualOn()) { ToggleLid(); return; }	// the button opens the cover; the box comes out by hand or on the next press
		if (rFeed == F_MAG && magIn && !rMagConsume)
		{
			magIn = false;
			DropMagOnGun(magRounds, 0, false);
			magRounds = 0;
			ShowGunMag(pm.player, false);
			Snd(sMagOut);
		}
	}

	// The whole reload at once: the Reload button with VR Reloading off or no free hand, and the dual-wield gesture. Each
	// step is done only if there is something to do, so with an empty reserve the rounds still in the gun are chambered.
	void QuickReload(PlayerPawn pm)
	{
		if (direct || held != H_NONE || !Ammo1) return;
		bool did = false;
		if (rFeed == F_MAG)
		{
			if (Ammo1.Amount > 0 && !(magIn && magRounds >= rMagCap))
			{
				if (magIn && magRounds > 0 && !rMagConsume) Ammo1.Amount = min(Ammo1.MaxAmount, Ammo1.Amount + magRounds);
				int n = min(rMagCap, Ammo1.Amount);
				Ammo1.Amount -= n;
				magIn = true;
				magRounds = n;
				ShowGunMag(pm.player, true);
				Snd(sMagIn);
				Later(sSeatAfter, rSeatAfterTics);
				did = true;
			}
		}
		else
		{
			int n = min(rMagCap - magRounds, Ammo1.Amount);
			if (n > 0)
			{
				Ammo1.Amount -= n;
				magRounds += n;
				if (rAction == A_BREAK) DropSpent();
				Snd(sLoad);
				did = true;
			}
		}
		if (lidOpen) { lidOpen = false; did = true; }		// the MG 42's cover: shut, or the gun stays dead
		if (isOpen || lockedBack || racked) did = true;
		isOpen = false;
		lockedBack = false;
		racked = false;
		cyc = 0;
		if (rAction == A_MANUAL)
		{
			if (hasCase) { hasCase = false; Eject(); did = true; }
			bolt = 0;
		}
		if ((rAction == A_CLOSED || rAction == A_MANUAL) && !chambered && (magIn || rFeed == F_PORT) && magRounds > 0) { magRounds--; chambered = true; did = true; }
		if (rAction == A_OPEN && !cocked && magIn && magRounds > 0) { cocked = true; did = true; }
		if (did) Snd(sBoltFwd);
	}

	// a handling sound. Golden Souls' rack / bolt samples are the whole movement, back AND forward, so when a gun uses one
	// sample for both the forward half is not played again within half a second of the back half (it played twice: test22).
	void Snd(Sound snd)
	{
		if (!Owner || !snd) return;
		if (snd == lastSnd && sndMute > 0) return;
		lastSnd = snd; sndMute = 18;
		Owner.A_StartSound(snd, CHAN_AUTO);
	}

	void SyncAmmo()
	{
		// an off-hand gun counts into its own item (RSQGS_OffMagCount), so the main gun's count stays its own
		if (bOffhandWeapon && Ammo2 && !(Ammo2 is 'RSQGS_OffMagCount')) return;
		if (Ammo2) Ammo2.Amount = clamp(Loaded(), 0, Ammo2.MaxAmount);
	}

	// ------------------------------------------------------------------
	// Firing
	// ------------------------------------------------------------------

	// HOOKS for a weapon whose own code differs from a gun's (special.zs): can a direct-fed one fire, what one shot spawns
	// (true: it spawned its own and nothing else is fired), and what a shot costs
	virtual bool DirectReady() { return Ammo1 && Ammo1.Amount >= max(1, rPerShot); }
	virtual bool CustomAttack(Actor shooter) { return false; }
	virtual void DirectSpend() { if (Ammo1) Ammo1.Amount = max(0, Ammo1.Amount - max(1, rPerShot)); }
	double rMisAngRnd, rMisPitRnd, rMisOfsRnd, rMisHgtRnd;	// a missile's random spread, as the parent's A_FireCustomMissile has it
	virtual void AfterShot(Actor shooter) {}		// what the parent does beside the shot (a burn, a light, the cost in health)
	int rBurst, rBurstRest, burstN;	// bursts: this many shots, then this many tics more before the next (Bloom's Tesla Cannon: 5, 26)
	// MELEE as the parent's own (Blood's Pitchfork: four short A_FireBullets and A_Punch): up to four explicit bullet calls
	int rMeleeShots; bool rMeleePunch;
	double rMeleeAng[4], rMeleeRange[4]; int rMeleeN[4], rMeleeDmg[4], rMeleeFlags[4];
	int shotsFired;		// every shot this gun has fired (the rig's check)
	bool rPreRefire;	// the wind-up does not wait for the trigger to be let go: held, it winds up and fires again (Blood's Pitchfork)
	bool rPreOnce;		// the wind-up only at the start of a pull, then it streams (Blood's Life Leech)
	int rSoundEvery;		// the fire sound once at the start of a stream, then every this many shots (Blood's Spray Can: 20)
	bool rStopOnRelease;	// the fire sound is cut when firing ends (the Spray Can's A_StopSound)
	int streamShots;

	virtual bool CanShoot()
	{
		if (needRelease || held == H_BOLT) return false;
		if (rExtra == X_LID && (lidOpen || lidF > 0.05) && ManualOn()) return false;
		if (direct) return DirectReady();
		switch (rAction)
		{
		case A_OPEN:   return magIn && magRounds > 0 && cocked;
		case A_CLOSED: return chambered && !racked;
		case A_MANUAL: return chambered && !isOpen;
		case A_BREAK:  return !isOpen && openF < 0.05 && magRounds > 0;
		}
		return (magIn || rFeed == F_PORT) && magRounds >= max(1, rPerShot);
	}

	// ---- the empty case, out of the gun's own ejection port (after BD22 VR Weapons' RSA_Casings) ----
	bool CanEject()
	{
		let eo = Owner && Owner.player ? CVar.GetCVar("rsqgs_eject", Owner.player) : null;
		return rEjectMode != 0 && gp && Owner && Owner.player && Owner.player.PlayInVR && (!eo || eo.GetBool());
	}

	static Name CaseOf(Name casing) { return casing; }	// the table names Golden Souls' casing actor itself

	void Throw(Name what)
	{
		class<Actor> cls = RSQGS_Util.ClsActor(what);
		if (!cls) return;
		let c = Spawn(cls, gp.ToWorld(rEject), ALLOW_REPLACE);
		if (!c) return;
		Vector3 d;
		double slow = 1.0;
		if (rEjectMode == 4) d = gp.u * -frandom(0.85, 1.0) - gp.f * frandom(0.0, 0.2) + gp.l * frandom(-0.3, 0.3);
		else if (rEjectMode == 3) { d = gp.u * frandom(0.8, 1.0) - gp.l * frandom(0.15, 0.45) - gp.f * frandom(0.05, 0.25); slow = 0.8; }
		else if (rEjectMode == 2) d = gp.l * 0.75 + gp.u * frandom(0.45, 0.7) - gp.f * frandom(0.05, 0.25);
		else d = gp.l * -0.75 + gp.u * frandom(0.45, 0.7) - gp.f * frandom(0.05, 0.25);
		d = d.Unit();
		double spd = c.Speed > 0 ? c.Speed : 6;
		c.target = Owner;
		c.vel = d * spd * slow + Owner.vel;
		c.angle = atan2(d.y, d.x);
	}

	void Eject()
	{
		if (!CanEject()) return;
		Throw(CaseOf(rCasing));
	}

	// ALT_MISSILE's cost: from the reserve on a gun that fires from it, else from what is loaded (the Spike Gun's magazine:
	// the spike bomb takes ten of its spikes, the chambered one and nine more)
	bool AltHas(int n)
	{
		if (direct) return Ammo1 && Ammo1.Amount >= n;
		if (!CanShoot()) return false;
		// a gun that holds fewer than the cost (the Flare Gun's starburst, 8 flares, from its one): the loaded round and the
		// rest from the reserve
		if (rMagCap < n) return Loaded() >= 1 && Loaded() + (Ammo1 ? Ammo1.Amount : 0) >= n;
		return Loaded() >= max(1, n);
	}
	void AltSpend(int n)
	{
		if (direct)
		{
			if (!(sv_infiniteammo || (Owner && Owner.FindInventory('PowerInfiniteAmmo', true)))) Ammo1.Amount -= n;
			return;
		}
		if (rMagCap < n)
		{
			if (Ammo1 && !(sv_infiniteammo || (Owner && Owner.FindInventory('PowerInfiniteAmmo', true)))) Ammo1.Amount = max(0, Ammo1.Amount - (n - Loaded()));
		}
		else magRounds = max(0, magRounds - max(0, n - 1));
		Shot();
	}

	void Shot()
	{
		let rc = Owner && Owner.player ? CVar.GetCVar("rsq_recoil", Owner.player) : null;
		kick = (!rc || rc.GetBool()) ? rKick : 0;
		kickOld = kick * 0.3;
		if (!rAuto || semi) needRelease = true;
		if (rBurst > 0) burstN++;
		shotsFired++;
		Buzz();
		if (rExtra == X_SPIN) spinVel = 40;
		if (rExtra == X_BOLT) carrier = 0;	// the bolt flies forward on the shot, then comes back if there is another round

		if (direct)
		{
			DirectSpend();
			if (sCycle && Ammo1 && Ammo1.Amount >= max(1, rPerShot)) cycleIn = rCycleAt;
			SyncAmmo();
			return;
		}
		switch (rAction)
		{
		case A_OPEN:
			magRounds--;
			boltSnap = 1;
			bolt = 0;
			if (magRounds <= 0) { cocked = false; boltSnap = 0; }
			break;
		case A_CLOSED:
			chambered = false;
			boltSnap = 1;
			bolt = rBoltTravel * 0.6;
			if (magIn && magRounds > 0) { magRounds--; chambered = true; }
			else if (rLockBack) lockedBack = true;
			break;
		case A_MANUAL:
			chambered = false;	// the spent case waits for the bolt / pump
			hasCase = true;
			cycWait = ManualOn() && handsOn ? CYC_HAND : rTics + 2;
			break;
		default:
			magRounds = max(0, magRounds - max(1, rPerShot));
			if (rAction == A_BREAK) spent++;
			break;
		}
		if (rFeed == F_MAG && magIn && magRounds <= 0 && !chambered)
		{
			if (rMagConsume)
			{
				magIn = false;
				ShowGunMag(Owner.player, false);
			}
			else if (rMagEjectEmpty)
			{
				magIn = false;
				DropMagOnGun(0, 0, false);
				ShowGunMag(Owner.player, false);
				if (!sFireLast) Snd(sMagOut);	// the Garand's ping is in its last shot (GARF2)
			}
		}
		SyncAmmo();
	}

	// ------------------------------------------------------------------
	// Layers
	// ------------------------------------------------------------------

	// the hand itself is handed out and raised by the handler (RSQ_Hands.Upkeep); here the gun only finds it
	void EnsureHands(PlayerPawn pm)
	{
		if (!hands || hands.Owner != pm) hands = RSQ_Hands(pm.FindInventory("RSQ_Hands"));
		handsOn = hands && pm.player.OffhandWeapon == hands;
		if (hands && !bOffhandWeapon) hands.gun = self;
	}

	void SetPart(PlayerInfo plr, int id, bool on, int frame, Actor caller)
	{
		if (bOffhandWeapon && id >= L_MAG && id <= L_EXTRA) id += OFF_LAYERS;
		if (!on || sprIdx < 0 || !caller)
		{
			if (plr.FindPSprite(id)) plr.SetPsprite(id, null);
			return;
		}
		State st = caller.FindState("Part");
		plr.SetPsprite(id, st, false, caller);
		let psp = plr.FindPSprite(id);
		if (psp)
		{
			psp.Sprite = sprIdx;
			psp.Frame = frame;
			psp.bAddBob = true;
			psp.bAddWeapon = true;
		}
	}

	void ShowGunMag(PlayerInfo plr, bool on) { if (rFeed == F_MAG) SetPart(plr, L_MAG, on, 1, self); }
	override bool HandlePickup(Inventory item)
	{
		// Golden Souls' own Dual Wield key (KEYCONF "dual" = puke 308: StartDualWield) works the pack's dual wield, as
		// BD22 VR Reloaded takes Brutal Doom's token. Only the gun in the main hand answers, once per token.
		if (item && item.GetClassName() == 'StartDualWield' && Owner && Owner.player && Owner.player.ReadyWeapon == self)
		{
			RSQGS_Dual.Toggle(Owner.player);
			item.bPickupGood = true;
			return true;
		}
		if (item.GetClass() == GetClass() && Owner && !RSQGS_Dual.IsCopy(self)) RSQGS_Dual.Second(Owner, self);
		return Super.HandlePickup(item);
	}

	bool rHeldHanded;	// the held magazine is not the same left and right (MG 42 drum): a left-handed player gets frame G
	void ShowHeld(PlayerInfo plr, bool on, int frame) { if (hands) hands.Part(plr, L_HELD, on, sprIdx, (frame == 1 && rHeldHanded && lefty) ? 6 : frame); }

	void ShowAll(PlayerInfo plr)
	{
		let psp = plr.FindPSprite(bOffhandWeapon ? PSP_OFFHANDWEAPON : PSP_WEAPON);
		if (psp && sprIdx >= 0) { psp.Sprite = sprIdx; psp.Frame = 0; }
		ShowGunMag(plr, magIn || held == H_RAIL);
		SetPart(plr, L_BOLT, rAction != A_NONE && (rBoltTravel > 0 || rHingeRot.Length() > 0), 2, self);
		ShowExtra(plr);
	}

	void ShowExtra(PlayerInfo plr)
	{
		bool on = rExtra == X_SPIN || rExtra == X_LID || rExtra == X_BOLT || (rExtra == X_CHAMBER && chambered) || (rExtra == X_LOADED && (direct ? Loaded() > 0 : magRounds > 0)) || (rExtra == X_SCOPE && scopeOn);
		let psp = plr.FindPSprite(bOffhandWeapon ? L_EXTRA + OFF_LAYERS : L_EXTRA);
		if (on != (psp != null)) SetPart(plr, L_EXTRA, on, 3, self);
	}

	override void Tick()
	{
		Super.Tick();
		if ((rExtra == X_CHAMBER || rExtra == X_LOADED || rExtra == X_SCOPE) && Owner && Owner.player && Mine(Owner.player)) ShowExtra(Owner.player);
	}

	// ------------------------------------------------------------------
	// Rendering: every part's offset, interpolated between tics
	// ------------------------------------------------------------------

	override Vector3, Vector3 ModifyBobLayer3D(Vector3 t, Vector3 r, int layer, double ticfrac)
	{
		if (bOffhandWeapon && layer >= L_MAG + OFF_LAYERS && layer <= L_EXTRA + OFF_LAYERS) layer -= OFF_LAYERS;
		double k = kickOld + (kick - kickOld) * ticfrac;
		Vector3 g = (-k, 0, 0);
		Vector3 ra = (0, 0, 0);		// this part's own rotation, about pv (gun frame)
		Vector3 pv = (0, 0, 0);
		if (layer == L_MAG)
		{
			double s = railSOld + (railS - railSOld) * ticfrac;
			g += rMagRail * s;
		}
		else if (layer == L_BOLT)
		{
			if (rAction == A_BREAK)
			{
				double o = openFOld + (openF - openFOld) * ticfrac;
				g += rBoltAxis * (rBoltTravel * o);
				ra = rHingeRot * o;
				pv = rHinge;
			}
			else
			{
				double b = boltSnap > 0 ? bolt : boltOld + (bolt - boltOld) * ticfrac;
				g += rBoltAxis * b;
			}
		}
		else if (layer == L_EXTRA && rExtraRides && rAction == A_BREAK)
		{
			double o = openFOld + (openF - openFOld) * ticfrac;
			g += rBoltAxis * (rBoltTravel * o);
			ra = rHingeRot * o;
			pv = rHinge;
		}
		else if (layer == L_EXTRA && rExtra == X_SPIN)
		{
			ra = (0, 0, spinOld + (spin - spinOld) * ticfrac);
			pv = rSpinPivot;
		}
		else if (layer == L_EXTRA && rExtra == X_BOLT) g += rBoltAxis * (carrierOld + (carrier - carrierOld) * ticfrac);
		else if (layer == L_EXTRA && rExtra == X_LID)
		{
			ra = rLidRot * (lidFOld + (lidF - lidFOld) * ticfrac);
			pv = rLidHinge;
		}
		// the pivot is folded into the translation (RSQGS_Util.PivotShift says why)
		return t + RSQGS_Util.ToHud(g) + RSQGS_Util.PivotShift(RSQGS_Util.ToHud(pv + g), ra), r + ra;
	}

	// ------------------------------------------------------------------
	// Actions
	// ------------------------------------------------------------------

	action void A_RSQGSShowParts()
	{
		invoker.ShowAll(player);
	}

	action void A_RSQGSDraw()
	{
		if (invoker.sDraw) A_StartSound(invoker.sDraw, CHAN_AUTO);
		invoker.AutoChamber();	// Auto Slide Release switched on since this gun ran dry
		invoker.ShowAll(player);
	}

	// each hand's gun fires on a channel of its own: on one channel a gun cut the other's shot, and stopping a loop cut both
	int FireChan() { return bOffhandWeapon ? CHAN_6 : CHAN_WEAPON; }

	// the fire sound of this shot
	void FireSound(Actor who, Sound fs)
	{
		bool fresh = !firing;
		firing = true;
		fireHold = max(rTics, 2) + 3;
		if (!fs) return;
		if (rSoundEvery > 0)
		{
			if (fresh) streamShots = 0;
			if (streamShots++ % rSoundEvery != 0) return;
		}
		if (rFireLoops) { if (!who.IsActorPlayingSound(FireChan(), fs)) who.A_StartSound(fs, FireChan(), CHANF_LOOPING); }
		else who.A_StartSound(fs, FireChan(), CHANF_DEFAULT, rFireVol);
	}

	// firing over (trigger let go, or no shot for a moment: it ran dry with the trigger held), and the in-hand loop (DoEffect)
	void SoundTick(PlayerInfo plr, bool mine)
	{
		if (!Owner) return;
		if (fireHold > 0) fireHold--;
		if (firing && (!mine || fireHold <= 0 || !(plr.cmd.buttons & (bOffhandWeapon ? BT_OFFHANDATTACK : BT_ATTACK))))
		{
			firing = false;
			if (rFireLoops) Owner.A_StopSound(FireChan());
			if (sFireStop) Owner.A_StartSound(sFireStop, CHAN_AUTO);
			if (rStopOnRelease) Owner.A_StopSound(FireChan());
			burstN = 0;
		}
		if (cycleIn > 0 && --cycleIn == 0 && sCycle && mine && direct) Owner.A_StartSound(sCycle, CHAN_AUTO);
		if (sIdle)
		{
			int ch = bOffhandWeapon ? CHAN_7 + 1 : CHAN_7;
			bool want = mine && !firing && cycleIn <= 0 && Loaded() >= max(1, rPerShot);
			bool on = Owner.IsActorPlayingSound(ch, sIdle);
			if (want && !on) Owner.A_StartSound(sIdle, ch, CHANF_LOOPING, 0.6);
			else if (!want && on) Owner.A_StopSound(ch);
		}
	}

	bool AltOn()
	{
		let c = Owner && Owner.player ? CVar.GetCVar("rsqgs_altfire", Owner.player) : null;
		return !c || c.GetBool();
	}

	// the secondary trigger
	action state A_RSQGSAlt()
	{
		let w = invoker;
		if (!w.AltOn()) return ResolveState("ReadyLoop");
		if (w.rAlt == ALT_NONE)
		{
			// no secondary on this gun (Golden Souls gives it none): it says so with a click, once per pull
			if (!w.rNoTrigger) A_StartSound(w.sDry, CHAN_AUTO, CHANF_DEFAULT, 0.7);
			return ResolveState("AltHeld");
		}
		if (w.rAlt == ALT_SELECT)
		{
			w.semi = !w.semi;
			A_Print(w.semi ? "Single shots" : "Automatic", 1.0);
			A_StartSound(w.sDry, CHAN_AUTO, CHANF_DEFAULT, 0.7);
			return ResolveState("AltWait");
		}
		if (w.rAlt == ALT_SCOPE)
		{
			w.scopeOn = !w.scopeOn;
			A_StartSound(w.sDry, CHAN_AUTO, CHANF_DEFAULT, 0.5);
			A_Print(w.scopeOn ? "Scope 4x" : "Scope off", 1.0);
			return ResolveState("AltHeld");
		}
		if (w.rAlt == ALT_BOTH)
		{
			if (w.PointedDown(PlayerPawn(self))) { w.QuickReload(PlayerPawn(self)); w.needRelease = true; return ResolveState("AltHeld"); }
			if (!w.CanShoot()) { if (w.needRelease) return ResolveState("ReadyLoop"); return ResolveState("Dry"); }
			w.both = w.magRounds >= 2;	// one shell left: that one, as Golden Souls' AltFire goes to Fire
			return ResolveState("Shoot");
		}
		// ALT_MISSILE
		if (!w.AltHas(w.rAltCost)) { if (!w.direct && w.PointedDown(PlayerPawn(self))) { w.QuickReload(PlayerPawn(self)); w.needRelease = true; return ResolveState("AltHeld"); } return ResolveState("Dry"); }
		if (w.sAltIn) A_StartSound(w.sAltIn, CHAN_AUTO);
		return ResolveState("AltMissile");
	}

	// ALT_MISSILE: one shot (Golden Souls' ContinueFire), or the end of it when the spikes ran out
	action state A_RSQGSAltShot()
	{
		let w = invoker;
		class<Actor> pr = RSQGS_Util.ClsActor(w.rAltProjectile);
		if (!pr || !w.AltHas(w.rAltCost)) return ResolveState("AltMissileEnd");
		w.AltSpend(w.rAltCost);
		if (w.sAlt) A_StartSound(w.sAlt, w.FireChan());
		A_AlertMonsters();
		A_FireProjectile(pr, 0, false, 0, -5, 0, -w.rAltPitch);
		w.kick = w.rKick * 1.6; w.kickOld = w.kick * 0.3;
		w.Buzz(min(1.0, w.rBuzz * 1.6), w.rBuzzTics + 4, 1);
		A_SetTics(max(1, w.rAltTics));
		return null;
	}

	action state A_RSQGSTryFire()
	{
		if (invoker.rNoTrigger) return ResolveState("ReadyLoop");
		// Point Down, Shoot (BD22 VR's gesture): pointed at the ground, the trigger reloads the gun
		if (invoker.PointedDown(PlayerPawn(self)))
		{
			invoker.QuickReload(PlayerPawn(self));
			invoker.needRelease = true;
			return ResolveState("AltWait");
		}
		if (invoker.CanShoot())
		{
			if (invoker.rPreTics > 0 && !(invoker.rPreOnce && invoker.firing))
			{
				if (invoker.sPre) A_StartSound(invoker.sPre, CHAN_AUTO);
				if (!invoker.rPreRefire) invoker.needRelease = true;
				return ResolveState("Charge");
			}
			return ResolveState("Shoot");
		}
		if (invoker.needRelease) return ResolveState("ReadyLoop");
		return ResolveState("Dry");
	}

	// one shot of the gun's own Golden Souls attack, with Golden Souls' own arguments (ammo and parts are handled by Shot())
	action void A_RSQGSFire()
	{
		let w = invoker;
		Sound fs = w.sFire;
		if (w.both && w.sFireBoth) fs = w.sFireBoth;
		else if (w.sFireLast && !w.direct && w.chambered && w.magRounds <= 0) fs = w.sFireLast;
		else if (w.sFireLow && !w.direct && w.Loaded() <= w.rLowAt) fs = w.sFireLow;
		w.FireSound(self, fs);
		A_AlertMonsters();
		if (w.CustomAttack(self)) {}
		else if (w.rMeleeShots > 0)
		{
			class<Actor> mp = RSQGS_Util.ClsActor(w.rPuff);
			if (!mp) mp = "BulletPuff";
			for (int i = 0; i < min(4, w.rMeleeShots); i++) A_FireBullets(w.rMeleeAng[i], 0, w.rMeleeN[i], w.rMeleeDmg[i], mp, w.rMeleeFlags[i], w.rMeleeRange[i]);
			if (w.rMeleePunch) A_Punch();
		}
		else if (w.rRail)
		{
			// Golden Souls' RailBow: A_RailAttack(700, 0, 1, "Red", "Red", RGF_FULLBRIGHT|RGF_SILENT, 0, "HeartHurter", 0, 0, 0, 0, 0.00001, 1.0, "HeartParticle", 2)
			class<Actor> hp = RSQGS_Util.ClsActor('HeartHurter');
			class<Actor> sp = RSQGS_Util.ClsActor('HeartParticle');
			if (!hp) hp = "BulletPuff";
			A_RailAttack(w.rDamage, 0, false, "Red", "Red", RGF_FULLBRIGHT | RGF_SILENT, 0, hp, 0, 0, 0, 0, 0.00001, 1.0, sp, 2);
		}
		else if (w.rProjectile != 'None')
		{
			class<Actor> pr = RSQGS_Util.ClsActor(w.rProjectile);
			double side = 0;
			if (w.rSideOfs != 0) { side = w.sideFlip ? w.rSideOfs : -w.rSideOfs; w.sideFlip = !w.sideFlip; }
			// the parent's own random spread, if it has one (Blood's Life Leech: 8 degrees across, 4 up and down)
			if (pr) A_FireProjectile(pr, frandom(-w.rMisAngRnd, w.rMisAngRnd), false, side + frandom(-w.rMisOfsRnd, w.rMisOfsRnd),
				-5 + frandom(-w.rMisHgtRnd, w.rMisHgtRnd), 0, frandom(-w.rMisPitRnd, w.rMisPitRnd));
		}
		else if (w.rDamage > 0)
		{
			class<Actor> puff = RSQGS_Util.ClsActor(w.rPuff);
			if (!puff) puff = "BulletPuff";
			// flags 0: Golden Souls' own damage roll (its A_FireBullets has none), and no ammunition taken here
			if (w.both) A_FireBullets(w.rAltSpreadXY, w.rAltSpreadZ, w.rAltBullets, w.rDamage, puff, 0);
			else A_FireBullets(w.rSpreadXY, w.rSpreadZ, w.rBullets, w.rDamage, puff, 0);
		}
		if (w.rAction != A_MANUAL && w.rAction != A_BREAK)
		{
			class<Actor> cs = RSQGS_Util.ClsActor(w.rCaseFlat);
			if (w.CanEject()) w.Eject();
			else if (cs) A_FireProjectile(cs, 5, false, 2, -8);	// flat screen: Golden Souls' own throw
		}
		w.AfterShot(self);
		w.Shot();
		if (w.both)
		{
			// the second barrel went with the first
			w.both = false;
			w.Shot();
			w.kick *= 1.6;
			w.Buzz(1.0, 12, 1);
		}
	}

	action void A_RSQGSDry()
	{
		A_StartSound(invoker.sDry, CHAN_AUTO);
	}

	action void A_RSQGSReload()
	{
		invoker.ReloadButton(PlayerPawn(self));
	}

	action void A_RSQGSPutAway()
	{
		invoker.SoundTick(player, false);
		if (invoker.scopeCam) { invoker.scopeCam.Destroy(); invoker.scopeCam = null; }
		if (invoker.held != H_NONE) invoker.LetGo(PlayerPawn(self), false);
		invoker.ShowGunMag(player, false);
		invoker.SetPart(player, L_BOLT, false, 2, invoker);
		invoker.SetPart(player, L_EXTRA, false, 3, invoker);
	}

	action state A_RSQGSWait()
	{
		// the Golden Souls fire time between shots
		// the shot frame is one tic; a gun that fires every tic (Bloom's chaingun: four 1-tic shots and A_Refire) skips the wait
		int t = (invoker.direct && invoker.rDirectTics > 0 ? invoker.rDirectTics : invoker.rTics) - 1;
		if (invoker.rBurst > 0 && invoker.burstN >= invoker.rBurst) { invoker.burstN = 0; t += invoker.rBurstRest; }
		if (t <= 0) return ResolveState("FireEnd");
		A_SetTics(t);
		return null;
	}

	States
	{
	Select:
		TNT1 A 0 A_RSQGSDraw;
		#### # 1 A_Raise(12);
		Wait;
	Deselect:
		#### # 0 A_RSQGSPutAway;
		#### # 1 A_Lower(12);
		Wait;
	Ready:
		TNT1 A 0 A_RSQGSShowParts;	// a real sprite here: Weapon.TryPickup validates the Ready frame
	ReadyLoop:
		#### # 1 A_WeaponReady();		// the Reload button is read in DoEffect, every tic
		Loop;
	Fire:
		#### # 0 A_RSQGSTryFire;
		Goto ReadyLoop;
	Charge:
		#### # 1 A_SetTics(max(1, invoker.rPreTics));
		Goto Shoot;
	Shoot:
		#### # 1 Bright { A_Light(1); A_RSQGSFire(); }
		#### # 1 { A_Light(0); return A_RSQGSWait(); }
	FireEnd:
		#### # 0 A_ReFire;
		Goto ReadyLoop;
	Dry:
		#### # 8 A_RSQGSDry;
		// one click a pull: it waits for the trigger to let go
		#### # 1 A_JumpIf(!(player.cmd.buttons & (invoker.bOffhandWeapon ? (BT_OFFHANDATTACK | BT_OFFHANDALTATTACK) : (BT_ATTACK | BT_ALTATTACK))), "ReadyLoop");
		Wait;
	AltFire:
		#### # 0 A_RSQGSAlt;
		Goto ReadyLoop;
	AltMissile:
		#### # 1 A_SetTics(max(1, invoker.rAltInTics));
	AltMissileFire:
		#### # 1 Bright A_RSQGSAltShot;
		#### # 0 A_ReFire("AltMissileFire");
	AltMissileEnd:
		#### # 9 { if (invoker.sAltOut) A_StartSound(invoker.sAltOut, CHAN_AUTO); }
		Goto ReadyLoop;
	AltWait:
		#### # 10;
		Goto ReadyLoop;
	AltHeld:
		#### # 1 A_JumpIf(!(player.cmd.buttons & (invoker.bOffhandWeapon ? BT_OFFHANDALTATTACK : BT_ALTATTACK)), "ReadyLoop");
		Loop;
	Reload:
		#### # 6;
		Goto ReadyLoop;
	Part:
		#### # -1;
		Stop;
	Spawn:
		TNT1 A 0 NoDelay { invoker.SetWorldLook(); }
		#### # -1;
		Stop;
	}

	// on the ground: the whole gun as one mesh (frame F)
	void SetWorldLook()
	{
		if (sprIdx >= 0) { sprite = sprIdx; frame = 5; }
	}
}

// the loaded rounds of a gun with no loaded-ammo item of Golden Souls', and of the off-hand gun (gun.zs BeginPlay)
class RSQGS_MagCount : Ammo
{
	Default { Inventory.MaxAmount 999; Ammo.BackpackMaxAmount 999; +INVENTORY.IGNORESKILL; +INVENTORY.UNDROPPABLE; +INVENTORY.UNTOSSABLE; Inventory.Icon "TNT1A0"; }
}
class RSQGS_OffMagCount : RSQGS_MagCount {}
