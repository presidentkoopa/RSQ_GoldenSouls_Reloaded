// RSQ_Hands: the off hand. The way BD22 VR Weapons does it (zscript/rsq/hands.zs there):
//   - an off-hand weapon that never fires, handed to the player by the handler every tic and raised through the
//     engine's own weapon switch (PendingWeapon), only while the off hand is empty: a saber, shield or second gun
//     that is already there is left alone;
//   - QuestZDoom draws every psprite layer whose caller is the off-hand weapon on the off controller, so the hand
//     itself is a layer of this weapon (L_HAND) and so is the magazine, shell or round it holds (RSQGS_Gun.L_HELD);
//   - the hand mesh is one right hand: the engine mirrors it on the off controller.
// The hand: a fist unless it holds something (BD22 VR's rule), and one hold per kind of part (tools/gen_holds.py seats
// each gun's part in that hold; the part's mesh is already where the hand closes, so neither layer is offset).

class RSQ_Hands : Weapon
{
	// The class is RSQ_Hands and the layer 2200 because that is how the RSQ series (Wheel, Tactical Rig, Melee, Gun Cards...)
	// knows a VR weapon pack's empty off hand: BD22 VR Reloaded's names, as the series' other weapon sets carry them.
	const L_HAND = 2200;
	const WEAPONTOP = 32;

	RSQGS_Gun gun;
	int sprHand, sprHold;
	int toneWorn;

	int fistTone;
	Actor fistSeen;

	static void Wear(Actor a, int tone, bool worn)
	{
		if (tone > 0) a.A_ChangeModel('None', 7, "", 'None', 7, "models/rs_hands/tones/", Name(String.Format("fbx_hand_t%02d.png", tone)));
		else if (worn) a.A_ChangeModel('None', 7, "", 'None', 7, "", 'None');
	}

	RSQGS_Swing swing;		// the off hand's punch detector (swing.zs)
	double handSpeed;		// metres per second

	Default
	{
		Weapon.SelectionOrder 99999;
		Weapon.AmmoUse1 0;
		Weapon.BobRangeX 0;
		Weapon.BobRangeY 0;
		Weapon.Kickback 0;
		Weapon.UpSound "";
		Weapon.ReadySound "";
		Tag "Hand";
		+WEAPON.OFFHANDWEAPON
		+WEAPON.NOHANDSWITCH
		+WEAPON.NO_AUTO_SWITCH
		+WEAPON.NOAUTOSWITCHTO
		+WEAPON.CHEATNOTWEAPON
		+WEAPON.AMMO_OPTIONAL
		+WEAPON.ALT_AMMO_OPTIONAL
		+WEAPON.NOALERT
		+WEAPON.NOAUTOAIM
		+WEAPON.NOAUTOFIRE
		+WEAPON.NODEATHINPUT
		+INVENTORY.UNDROPPABLE
		+INVENTORY.UNTOSSABLE
		+INVENTORY.QUIET
	}

	override void BeginPlay()
	{
		Super.BeginPlay();
		sprHand = GetSpriteIndex('RQWH');
		sprHold = GetSpriteIndex('RQWF');
		melee = -1;
	}

	static bool InVR(PlayerPawn mo)
	{
		return mo && mo.player && mo.player.PlayInVR && mo.OverrideAttackPosDir;
	}

	// every tic, from RSQGS_Handler.WorldTick
	static void Upkeep(PlayerPawn mo)
	{
		let p = mo.player;
		if (!p || p.playerstate != PST_LIVE || mo.health <= 0 || !InVR(mo)) return;
		let h = Weapon(mo.FindInventory('RSQ_Hands'));
		if (!h)
		{
			mo.GiveInventory('RSQ_Hands', 1);
			h = Weapon(mo.FindInventory('RSQ_Hands'));
		}
		if (h && !p.OffhandWeapon && p.PendingWeapon == WP_NOCHANGE) p.PendingWeapon = h;
		if (!mo.FindInventory('RSQGS_Fists')) mo.GiveInventory('RSQGS_Fists', 1);
	}

	bool PunchOn(PlayerInfo p)
	{
		let cv = CVar.GetCVar("rsqgs_punch", p);
		return !cv || cv.GetBool();
	}

	int melee;		// RSQ Melee loaded: -1 not looked yet
	void Punch(PlayerPawn pm, PlayerInfo p, bool free)
	{
		if (!pm.OverrideAttackPosDir) return;		// the engine has not drawn a VR frame yet: OffhandDir would be a null call (crash)
		// RSQ Melee reads this hand itself (a closed RSQ_Hands is a fist to it): with it loaded our own punch stands down
		if (melee < 0) melee = (Object.FindClass("RSQML_Sim") != null) ? 1 : 0;
		if (melee == 1) free = false;
		// the knuckles: 2 cm ahead of the controller, 4 cm below it (the fist frame's front)
		Vector3 f = RSQGS_Pose.DirOf(pm.OffhandDir(pm, pm.angle, pm.pitch));
		Vector3 u = RSQGS_Pose.DirOf(pm.OffhandDir(pm, pm.angle, pm.pitch + 90));
		Vector3 k = pm.OffhandPos + RSQGS_Util.ToUnits(f * 0.02 - u * 0.043);
		if (!swing) swing = new('RSQGS_Swing');
		if (!free || !PunchOn(p)) { swing.Reset(); handSpeed = 0; return; }
		bool blow = swing.Tick(pm, k, 2.5, true);		// 2.5 m/s in the body frame: BD22 VR Weapons' PUNCH
		handSpeed = swing.speedMS;
		if (!blow) return;
		class<Actor> hit = RSQGS_Util.ClsActor('Fist_HitBox');
		if (!hit) return;
		let a = Spawn(hit, k, ALLOW_REPLACE);
		if (!a) return;
		a.target = pm;
		a.angle = atan2(swing.dir.y, swing.dir.x);
		a.pitch = -asin(clamp(swing.dir.z, -1, 1));
		a.Vel3DFromAngle(24, a.angle, a.pitch);	// about 70 cm: the hit lives one tic
		pm.A_StartSound("weapons/fistswing", CHAN_AUTO);
		RSQGS_Buzzer.Start(pm, 1, 0.35, 4);
	}

	// one layer on the off controller. A fresh layer has y 0, which tilts a HUD model 8 degrees
	// (hw_weapon.cpp: pitch (y - WEAPONTOP) / -4), so every layer here sits at WEAPONTOP.
	void Part(PlayerInfo p, int id, bool on, int spr, int fr, StateLabel st = "Part")
	{
		let psp = p.FindPSprite(id);
		if (!on || spr < 0)
		{
			if (psp) p.SetPsprite(id, null);
			return;
		}
		State want = FindState(st);
		if (!psp || psp.Caller != self || psp.CurState != want)
		{
			p.SetPsprite(id, want, false, self);
			psp = p.FindPSprite(id);
			if (!psp) return;
			psp.bAddWeapon = false;
			psp.bAddBob = true;
			psp.y = WEAPONTOP;
			psp.oldy = WEAPONTOP;
		}
		psp.Sprite = spr;
		psp.Frame = fr;
	}

	override void DoEffect()
	{
		Super.DoEffect();
		let pm = PlayerPawn(Owner);
		if (!pm || !pm.player) return;
		let p = pm.player;
		// Hand Skin Tone (after BD22 VR Weapons' RSQ_HandTone): the skin of model slot 7, on the off hand and on the bare-hands fist
		let tc = CVar.GetCVar("rsq_hand_tone", p);
		int tone = tc ? clamp(tc.GetInt(), 0, 17) : 0;
		// (as BD22: the model is only touched when what it wears changes, and never to "reset" a hand that was never re-skinned)
		if (tone != toneWorn) { Wear(self, tone, toneWorn > 0); toneWorn = tone; }
		let fs = pm.FindInventory('RSQGS_Fists');
		if (fs != fistSeen) { fistSeen = fs; fistTone = 0; }
		if (fs && tone != fistTone) { Wear(fs, tone, fistTone > 0); fistTone = tone; }
		if (p.OffhandWeapon != self)
		{
			Part(p, L_HAND, false, 0, 0);
			return;
		}
		let cv = CVar.GetCVar("rsq_hands", p);
		bool show = !cv || cv.GetBool();
		int look = -1;
		let g = RSQGS_Gun(p.ReadyWeapon);
		if (g && g.rigReady) look = g.HandLook();
		// VR punching: the free off hand closes as it swings, and a fast swing lands Golden Souls' punch
		Punch(pm, p, look == -1);
		if (look == -1) look = -2;	// BD22 VR Weapons' rule: the off hand is a fist unless it holds something
		if (look >= 0) Part(p, L_HAND, show, sprHold, look);		// a hold: the frame for this gun's part
		else if (look == -2) Part(p, L_HAND, show, sprHand, 1, "AmmoH");
		else Part(p, L_HAND, show, sprHand, -look - 1);			// -1 open, -2 fist, -3 pinch
	}

	States
	{
	Select:
		TNT1 A 1 A_Raise(99);
		Wait;
	Deselect:
		TNT1 A 1 A_Lower(99);
		Wait;
	Ready:
		// NOT WRF_NOSWITCH: on this engine the off hand's ready state also gates the gun hand's weapon switch, and with it
		// set no weapon could be changed at all (every build up to test5). BD22 VR's hand uses these two flags.
		TNT1 A 1 A_WeaponReady(WRF_NOFIRE | WRF_NOBOB);
		Loop;
	Fire:
		TNT1 A 1;
		Goto Ready;
	Spawn:
		TNT1 A -1;
		Stop;
	Part:
		#### # -1;
		Stop;
	AmmoH:		// the closed free fist, under BD22 VR Reloaded's state name: RSQ Melee punches with a hand in this state
		#### # -1;
		Stop;
	}
}
