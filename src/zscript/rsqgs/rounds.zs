// True Bullets, after BD22 VR Weapons' RSQ_PlayerRound / RSQ_PlayerRounds (src/zscript/rsq/playerrounds.zs).
//
// Off: Golden Souls' hitscans as they ship. On (sv_rsq_true_bullets): each hitscan of an RSQGS gun is
// cancelled and a round flies its line instead, from the gun's drawn muzzle, at sv_rsq_round_speed map units a tic.
//   * One round per pellet, each on the line that pellet's hitscan would have taken (the event's own angles, mapped
//     through the weapon controller exactly as the engine does).
//   * A round does not deal damage as a missile. Where its flight reaches something it fires the ORIGINAL hitscan
//     (the event's damage, damage type and puff) from there for the rest of the range, with the player as the source:
//     Golden Souls' puffs, blood, decals and kill credit all behave as they always did.
//   * Shots shorter than MISSILERANGE (melee) stay hitscans.
// The round never collides as a missile: each tic it traces its own next step as the shooter and moves if it is clear.
// Server cvars: they decide where shots go. No random numbers are used.
class RSQGS_Round : Actor
{
	Default
	{
		+NOINTERACTION;
		+NOBLOCKMAP;
		+NOGRAVITY;
		+DONTSPLASH;
		+NOTELEPORT;
		Radius 1;
		Height 1;
		RenderStyle "Add";
		+FORCEXYBILLBOARD;
		Alpha 0.5;
		Scale 0.5;
	}

	double shotAngle, shotPitch, rangeLeft, flySpeed;
	int dmg, laf, life, maxLife;
	Name dmgType;
	class<Actor> puffType;
	Vector3 dir;
	double dotCarry;	// shotfx.zs: where the next Dakka dot falls on the next step
	bool offHand;		// fired by the off hand (its delivery carries no hand flag; shotfx.zs reads this)

	void Setup(Actor shooter, double ang, double pit, double dist, int damage, Name dtype, class<Actor> puff, int flags, double spd)
	{
		target = shooter;
		Species = shooter.GetSpecies();
		shotAngle = ang; shotPitch = pit; angle = ang; pitch = pit;
		double cp = cos(pit);
		dir = (cp * cos(ang), cp * sin(ang), -sin(pit));
		rangeLeft = dist; dmg = damage; dmgType = dtype; puffType = puff;
		offHand = (flags & LAF_ISOFFHAND) != 0;
		laf = flags & ~(LAF_ABSPOSITION | LAF_ABSOFFSET | LAF_ISOFFHAND | LAF_OVERRIDEZ | LAF_TARGETISSOURCE);
		flySpeed = spd;
		maxLife = max(350, int(dist / max(spd, 1.0)) + 35);
	}

	override void Tick()
	{
		if (isFrozen()) return;
		if (life++ > maxLife || rangeLeft <= 0) { Destroy(); return; }
		double step = min(flySpeed, rangeLeft);
		FLineTraceData t;
		if (target) target.LineTrace(shotAngle, step, shotPitch, TRF_ABSPOSITION, pos.z, pos.x, pos.y, t);
		else LineTrace(shotAngle, step, shotPitch, TRF_ABSPOSITION, pos.z, pos.x, pos.y, t);
		if (t.HitType != TRACE_HitNone) { Arrive(t.Distance); return; }
		rangeLeft -= step;
		Vector3 was = pos;
		SetOrigin(pos + dir * step, true);
		RSQGS_ShotFX.RoundStep(was, pos, flySpeed, dotCarry);	// BD22 VR's True Bullets look: Dakka's dots follow the round
	}

	// something is within this tic's step: deliver the hitscan from 2 units short of it, for the rest of the range
	void Arrive(double dist)
	{
		if (target && puffType)
		{
			double back = max(0.0, dist - 2.0);
			SetOrigin(pos + dir * back, false);
			rangeLeft -= back;
			RSQGS_Rounds.SetDelivering(true);
			// BD22 VR's guard: from inside the shooter's own box (a gun pointed down beside the body) this hitscan hit him.
			// He is not shootable for this one LineAttack.
			bool shootable = target.bShootable;
			target.bShootable = false;
			LineAttack(shotAngle, max(rangeLeft, 4.0), shotPitch, dmg, dmgType, puffType, laf | LAF_ABSPOSITION | LAF_TARGETISSOURCE, null, pos.z, pos.x, pos.y);
			target.bShootable = shootable;
			RSQGS_Rounds.SetDelivering(false);
		}
		Destroy();
	}

	States
	{
	Spawn:
		RSDP A -1 Bright;	// Dakka's tracer dot as the round's head, as BD22 VR (shotfx.zs lays the trail)
		Stop;
	}
}

class RSQGS_Rounds : EventHandler
{
	bool delivering;

	override void OnRegister() { SetOrder(1000); }

	static void SetDelivering(bool on)
	{
		let h = RSQGS_Rounds(EventHandler.Find('RSQGS_Rounds'));
		if (h) h.delivering = on;
	}

	static bool On()
	{
		let cv = CVar.FindCVar('sv_rsq_true_bullets');
		return cv && cv.GetBool();
	}

	static double Speed()
	{
		let cv = CVar.FindCVar('sv_rsq_round_speed');
		return cv ? clamp(cv.GetFloat(), 10.0, 1000.0) : 80.0;
	}

	override bool WorldHitscanPreFired(WorldEvent e)
	{
		if (delivering || !On()) return false;
		let mo = PlayerPawn(e.Thing);
		if (!mo || !mo.player) return false;
		bool off = (e.AttackLineFlags & LAF_ISOFFHAND) != 0;		// a dual-wield copy's shot
		let g = RSQGS_Gun(off ? mo.player.OffhandWeapon : mo.player.ReadyWeapon);
		if (!g || (e.AttackLineFlags & LAF_ISMELEEATTACK)) return false;
		if (e.AttackDistance < MISSILERANGE || !e.AttackPuffType) return false;

		// the start: the gun's drawn muzzle, unless a wall stands between the controller and it
		Vector3 at;
		if (e.AttackLineFlags & LAF_ABSPOSITION) at = (e.AttackOffsetForward, e.AttackOffsetSide, e.AttackZ);
		else if (mo.OverrideAttackPosDir)
		{
			at = off ? mo.OffhandPos : mo.AttackPos;
			if (g.gp && g.rMuzzle != (0, 0, 0))
			{
				Vector3 mz = g.gp.ToWorld(g.rMuzzle);
				Vector3 d = level.Vec3Diff(at, mz);
				double len = d.Length();
				FLineTraceData t;
				if (len > 0.5)
				{
					mo.LineTrace(atan2(d.y, d.x), len, -asin(clamp(d.z / len, -1, 1)), TRF_ABSPOSITION | TRF_THRUACTORS, at.z, at.x, at.y, t);
					if (t.HitType == TRACE_HitNone) at = mz;
				}
			}
		}
		else at = mo.pos + (0, 0, mo.Height * 0.5 - mo.Floorclip + mo.AttackZOffset * mo.player.crouchFactor + e.AttackZ);

		// the line: the engine's own mapping of the event's angles through the controller
		double ang = e.AttackAngle, pit = e.AttackPitch;
		if (mo.OverrideAttackPosDir)
		{
			Vector3 ap = off ? mo.OffhandDir(mo, ang, pit) : mo.AttackDir(mo, ang, pit);
			ang = ap.x; pit = ap.y;
		}
		let r = RSQGS_Round(Actor.Spawn('RSQGS_Round', at, ALLOW_REPLACE));
		if (!r) return false;
		r.Setup(mo, ang, pit, e.AttackDistance, e.Damage, e.DamageType, e.AttackPuffType, e.AttackLineFlags, Speed());
		return true;	// the hitscan is not run now: the round carries it
	}
}
