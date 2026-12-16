// The fists. Golden Souls' own punch is a short-lived projectile (Fist_HitBox: 15 damage of its FistDMG type, which its
// monsters have their own deaths for). Here it is thrown two ways: by the trigger, as Golden Souls' Fire does (straight
// ahead of the fist, its swing sound, its rate), and by a real swing of the hand (BD22 VR's punch: 2.5 m/s, forward).
// RSQ Melee, when loaded, reads the closed hand itself; the swing then stands down (hands.zs does the same for the off hand).

class RSQGS_Melee : RSQGS_Gun abstract
{
	Name rHit;			// Golden Souls' attack actor
	Vector3 rBlade;		// the striking point, gun frame
	double rSwing;		// metres per second to count as a swing
	Sound sSwing;
	bool rJab;			// a fist: forward jabs only (swing.zs)
	RSQGS_Swing swing;
	int meleeMod;		// RSQ Melee loaded: -1 not looked yet

	override void BeginPlay() { Super.BeginPlay(); meleeMod = -1; }

	override void DoEffect()
	{
		let pm = PlayerPawn(Owner);
		if (!pm || !pm.player || pm.player.ReadyWeapon != self || !rigReady) { Super.DoEffect(); return; }
		Super.DoEffect();
		if (!pm.OverrideAttackPosDir || !gp) return;
		if (meleeMod < 0) meleeMod = (Object.FindClass("RSQML_Sim") != null) ? 1 : 0;
		if (!swing) swing = new('RSQGS_Swing');
		if (meleeMod == 1 || !Opt(pm.player, 'rsqgs_punch', true)) { swing.Reset(); return; }
		Vector3 blade = gp.ToWorld(rBlade);
		if (swing.Tick(pm, blade, rSwing, rJab)) Strike(pm, blade, swing.dir, 24);
	}

	// reach: map units the hit travels in its one tic (Golden Souls' own from the trigger: the actor's Speed, 70)
	void Strike(PlayerPawn pm, Vector3 blade, Vector3 dir, double reach)
	{
		class<Actor> hit = RSQGS_Util.ClsActor(rHit);
		if (!hit) return;
		double ang = atan2(dir.y, dir.x);
		double pit = -atan2(dir.z, dir.xy.Length());
		let a = Spawn(hit, blade, ALLOW_REPLACE);
		if (!a) return;
		a.target = pm;
		a.angle = ang;
		a.pitch = pit;
		a.Vel3DFromAngle(reach > 0 ? reach : a.Speed, ang, pit);
		pm.A_StartSound(sSwing, CHAN_WEAPON);
		Buzz();
	}

	States
	{
	Shoot:
		#### # 4;		// Golden Souls' wind-up (FireLoop: 4 tics before the swing)
		#### # 1
		{
			let w = RSQGS_Melee(invoker);
			let pm = PlayerPawn(self);
			if (w && pm && w.gp) w.Strike(pm, w.gp.ToWorld(w.rBlade) - w.gp.f * 8, w.gp.f, 0);
			return A_RSQGSWait();
		}
		#### # 0 A_ReFire;
		Goto ReadyLoop;
	}
}

// Bare hands: the gun hand as a fist (BD22 VR's hand mesh). Takes the place of Golden Souls' Fist2 (and of Doom's Fist,
// which is "the bare hand" to the RSQ series). Handed to every VR player by the handler; slot 1.
class RSQGS_Fists : RSQGS_Melee
{
	Default
	{
		Weapon.SlotNumber 1; Weapon.SelectionOrder 3700; Weapon.Kickback 100; Tag "$FIST"; Obituary "$OB_MPFIST";
		+WEAPON.WIMPY_WEAPON +WEAPON.MELEEWEAPON +WEAPON.CHEATNOTWEAPON +INVENTORY.UNDROPPABLE +INVENTORY.UNTOSSABLE
	}
	override void SetupRig()
	{
		RigAmmo('Fist2', 'None', 'None', 'RQFS', 0);
		rFeed = F_DIRECT; rAuto = true; rTics = 9;		// Golden Souls: 4 + 1 + 8 tics a punch
		rHit = 'Fist_HitBox'; rBlade = (0.02, 0.014, -0.043); rSwing = 2.5; rJab = true;	// the knuckles; 2.5 m/s as BD22 VR
		sSwing = "weapons/fistswing"; sDraw = "SWAPFIST";
		rKick = 0; rBuzz = 0.35; rBuzzTics = 4;
	}
	override bool CanShoot() { return !needRelease; }
}
