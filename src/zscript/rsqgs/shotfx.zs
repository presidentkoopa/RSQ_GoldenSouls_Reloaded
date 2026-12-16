// shotfx.zs: the look of True Bullets, as BD22 VR Reloaded draws it (its src/zscript/rsq/shotfx.zs, 2.0.6f): Dakka's tracer
// dots behind each round, and at the impact Dakka's puff and sparks. Dakka by ijon (github.com/0dot0repeating/dakka, WTFPL).
// Every dot, puff and spark is an ordinary actor: 2.0.6d's VisualThinker dots broke True Bullets in the headset (owner 12-05).
// Taken whole from BD22 VR; only its Ruger rule and its BD22 melee test are left out, and the names are RSQGS_.

class RSQGS_DakkaDot : Actor
{
	Default
	{
		+NOINTERACTION; +NOBLOCKMAP; +NOGRAVITY; +DONTSPLASH; +NOTRIGGER; +FORCEXYBILLBOARD; +NOTELEPORT;
		Radius 0; Height 0;
		RenderStyle "Add";
		Alpha 0.5;
		Scale 0.5;
	}

	double a0;	// Dakka's alphaScalar, 0..1

	override void OnDestroy()
	{
		RSQGS_ShotFX.Count(-1, 0);
		Super.OnDestroy();
	}

	States
	{
	Spawn:
		RSDP A 1 Bright { A_SetScale(0.4 + a0 * 0.1); A_SetRenderStyle(0.4 + a0 * 0.1, STYLE_Add); }
	Fade:
		RSDP A 1 Bright { A_SetScale(scale.x - 0.1); A_FadeOut(0.1); if (scale.x <= 0) Destroy(); }
		Loop;
	}
}

class RSQGS_DakkaSpark : Actor
{
	Default
	{
		Radius 1; Height 1;
		Projectile;
		-NOGRAVITY;
		+THRUACTORS;
		BounceType "Doom"; +FORCEXYBILLBOARD; +DONTSPLASH; +NOTRIGGER; +NOTELEPORT;
		Gravity 0.5;
		BounceFactor 0.1;
		Damage 0;
		RenderStyle "Add";
		Scale 0.25;
	}

	override void OnDestroy()
	{
		RSQGS_ShotFX.Count(0, -1);
		Super.OnDestroy();
	}

	States
	{
	Spawn:
		RSDP A 105 Bright;
		Stop;
	Death:
		TNT1 A 0;
		Stop;
	}
}

class RSQGS_DakkaSpark2 : RSQGS_DakkaSpark
{
	Default { Scale 0.5; }
}

// DakkaPuff's own sprite run (BulletPuff style), after the impact: DPUF AB 4 bright, CD 2
class RSQGS_DakkaPuff : Actor
{
	Default
	{
		+NOINTERACTION; +NOBLOCKMAP; +NOGRAVITY; +DONTSPLASH; +NOTRIGGER; +FORCEXYBILLBOARD; +NOTELEPORT;
		Radius 0; Height 0;
		RenderStyle "Translucent";
		Alpha 0.5;
	}
	States
	{
	Spawn:
		RSDP AB 4 Bright;
		RSDP CD 2;
		Stop;
	}
}

// One tracer being revealed, muzzle to hit, at Dakka's 256 units a tic.
class RSQGS_DakkaLine : Thinker
{
	Vector3 from, dir;
	double dist, step, tic;

	const DENSITY = 12.0;	// dakka_cl_tracerdensity 0
	const SPEED = 256.0;	// dakka_cl_tracerspeed default

	static void Draw(Vector3 a, Vector3 b)
	{
		Vector3 d = b - a;
		double len = d.Length();
		if (len < 1)
			return;
		let l = new('RSQGS_DakkaLine');
		l.ChangeStatNum(STAT_USER + 7);
		l.from = a;
		l.dir = d / len;
		l.dist = len;
		l.step = (len % DENSITY) / 2;	// Dakka: startPoint = mod(dist, density) / 2
		l.tic = l.step;
		l.Tick();	// the first tic's stretch now, as Dakka's script runs inside the shot
	}

	override void Tick()
	{
		let h = RSQGS_ShotFX.Get();	// once per tic, not once per dot (performance, 2026-11-27)
		while (step < dist)
		{
			RSQGS_ShotFX.PutDotH(h, from + dir * step, tic / SPEED);
			step += DENSITY;
			tic += DENSITY;
			if (tic >= SPEED)
			{
				tic -= SPEED * int(tic / SPEED);
				return;	// the rest next tic
			}
		}
		Destroy();
	}
}

class RSQGS_ShotFX : EventHandler
{
	const MAX_DOTS = 600;
	const MAX_SPARKS = 96;

	int dots, sparks;

	static bool On()
	{
		let cv = CVar.FindCVar('sv_rsq_true_bullets');	// "True Bullets: On / Off": one switch for the rounds and their look
		return cv && cv.GetBool();
	}

	static RSQGS_ShotFX Get()
	{
		return RSQGS_ShotFX(EventHandler.Find('RSQGS_ShotFX'));
	}

	static void Count(int d, int s)
	{
		let h = Get();
		if (!h)
			return;
		h.dots = max(0, h.dots + d);
		h.sparks = max(0, h.sparks + s);
	}

	static void PutDot(Vector3 at, double a)
	{
		PutDotH(Get(), at, a);
	}

	// PutDot with the handler already found: a tracer lays up to ~170 dots, and each EventHandler.Find walks every
	// registered handler. It is the same handler for the whole level. (performance, 2026-11-27)
	static void PutDotH(RSQGS_ShotFX h, Vector3 at, double a)
	{
		if (!h || h.dots >= MAX_DOTS)
			return;
		// 2.0.6f (owner 12-05): back to the actor. 2.0.6d's VisualThinker dot broke True Bullets in the headset.
		let d = RSQGS_DakkaDot(Actor.Spawn('RSQGS_DakkaDot', at));
		if (!d)
			return;
		d.a0 = clamp(a, 0.0, 1.0);
		h.dots++;
	}

	// The round's own stretch this tic (playerrounds.zs, Bullet mode): Dakka's dots at the round's speed.
	// The round only exists with True Bullets On, and this IS how it looks (owner, 20:09:
	// "dakka has shotgun visuals that [I] want as our bullets").
	static void RoundStep(Vector3 a, Vector3 b, double speed, out double carry)
	{
		Vector3 d = b - a;
		double len = d.Length();
		if (len < 0.01)
			return;
		Vector3 u = d / len;
		double s = carry;
		let h = Get();	// once per step, not once per dot (performance, 2026-11-27)
		while (s < len)
		{
			PutDotH(h, a + u * s, s / max(speed, 1.0));
			s += RSQGS_DakkaLine.DENSITY;
		}
		carry = s - len;
	}

	// a melee shot (a knife or fist trace) or a melee weapon in that hand: no tracer
	static bool Melee(Actor who, int flags, bool off = false)
	{
		if (flags & LAF_ISMELEEATTACK) return true;
		if (!who || !who.player) return true;
		let w = off ? who.player.OffhandWeapon : who.player.ReadyWeapon;
		return w is 'RSQGS_Melee';
	}

	override void WorldHitscanFired(WorldEvent e)
	{
		if (!e.Thing || !On())
			return;	// True Bullets Off: BD22's own hitscan look, no Dakka effect at all (the Ruger included)
		let rnd = RSQGS_Round(e.Thing);
		Actor shooter = rnd ? rnd.target : e.Thing;
		// 2.0.5c: which hand fired it: the round remembers (its delivery carries no hand flag), a hitscan says
		bool off = rnd ? rnd.offHand : (e.AttackLineFlags & LAF_ISOFFHAND) != 0;
		if (!shooter || !shooter.player || Melee(shooter, e.AttackLineFlags, off))
			return;
		// a hitscan starts at the muzzle already (muzzle.zs re-fires it from there) or, off the muzzle
		// table, at the controller; the round's delivery starts at the round
		RSQGS_DakkaLine.Draw(e.AttackPos, e.DamagePosition);
		Impact(e.DamagePosition, e.AttackPos);
	}

	// DakkaPuff's spawn states: which surface, then one Spark and three Spark2 at Dakka's speeds,
	// thrown along the puff's angle (back toward the shooter), and the DPUF puff itself.
	void Impact(Vector3 at, Vector3 from)
	{
		let sec = level.PointInSector(at.xy);
		double fz = sec ? sec.floorplane.ZatPoint(at.xy) : at.z - 100;
		double cz = sec ? sec.ceilingplane.ZatPoint(at.xy) : at.z + 100;
		if (sec && sec.GetTexture(Sector.ceiling) == skyflatnum && cz - at.z < 8)
			return;	// into the sky: nothing to spark off
		Vector3 back = from - at;
		double ang = VectorAngle(back.x, back.y);
		Actor.Spawn('RSQGS_DakkaPuff', at);	// 2.0.6f (owner 12-05): the actor again, as before 2.0.6d
		if (at.z - fz < 8)
		{	// FloorHit
			Spark('RSQGS_DakkaSpark', at, ang, 0, frandom[rsqdk](10.0, 16.0), frandom[rsqdk](-5.0, 5.0), frandom[rsqdk](2.5, 10.0));
			for (int i = 0; i < 3; i++)
				Spark('RSQGS_DakkaSpark2', at, ang, 0, frandom[rsqdk](4.0, 14.0), frandom[rsqdk](-3.0, 3.0), frandom[rsqdk](0.5, 4.0));
		}
		else if (cz - at.z < 8)
		{	// CeilingHit
			Spark('RSQGS_DakkaSpark', at, ang, -4, frandom[rsqdk](10.0, 32.0), frandom[rsqdk](-5.0, 5.0), -frandom[rsqdk](1.5, 12.0));
			for (int i = 0; i < 3; i++)
				Spark('RSQGS_DakkaSpark2', at, ang, -4, frandom[rsqdk](4.0, 24.0), frandom[rsqdk](-3.0, 3.0), -frandom[rsqdk](0.5, 8.0));
		}
		else
		{	// WallHit
			Spark('RSQGS_DakkaSpark', at, ang, -4, frandom[rsqdk](3.0, 8.0), frandom[rsqdk](-3.0, 3.0), -frandom[rsqdk](-6.0, 6.0));
			for (int i = 0; i < 3; i++)
				Spark('RSQGS_DakkaSpark2', at, ang, -4, frandom[rsqdk](2.0, 6.0), frandom[rsqdk](-2.0, 2.0), -frandom[rsqdk](-4.0, 4.0));
		}
	}

	// A_SpawnItemEx's frame: x forward along the angle, y to the side
	void Spark(class<Actor> cls, Vector3 at, double ang, double zofs, double vx, double vy, double vz)
	{
		if (sparks >= MAX_SPARKS)
			return;
		let s = Actor.Spawn(cls, at + (0, 0, zofs));
		if (!s)
			return;
		double c = cos(ang), n = sin(ang);
		s.vel = (vx * c + vy * n, vx * n - vy * c, vz);
		sparks++;
	}
}
