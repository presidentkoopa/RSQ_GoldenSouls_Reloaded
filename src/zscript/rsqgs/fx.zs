// RUMBLE, the series' way (RSQ Tactical Rig's RSQTR_Buzzer, as GNRC and WoS carry it): a tiny local A_QuakeEx, whose X
// intensity QuestZDoom sends to the left controller and Y to the right. Only the console player's own rumbles are made.
class RSQGS_Buzzer : Actor
{
	Actor feels;
	bool left;
	double amp;
	int total, tleft;

	Default { +NOINTERACTION +NOBLOCKMAP +NOSECTOR +DONTSPLASH }

	static void Start(Actor who, int hand, double strength, int tics)
	{
		if (!who || !who.player || who.player != players[consoleplayer]) return;
		// RSQ_Accessibility's RUMBLE STRENGTH (rsqa_rumble_scale, 0-2; by name, 1 without it), as every other series buzzer
		let rcv = CVar.FindCVar("rsqa_rumble_scale");
		double rs = rcv ? clamp(rcv.GetFloat(), 0.0, 2.0) : 1.0;
		if (rs <= 0) return;
		let q = RSQGS_Buzzer(Actor.Spawn("RSQGS_Buzzer", who.pos));
		if (!q) return;
		q.feels = who;
		q.left = (hand == 1) != RSQGS_Util.Lefty();
		q.amp = clamp(strength, 0.05, 1.0) * rs;
		q.total = clamp(tics, 1, 16);
		q.tleft = q.total;
	}

	// RSQ_Accessibility's RUMBLE BACKUP, by name: at Quake Haptics 0 it sends the engine's shot buzz on that controller
	static void RumbleBackup(Actor who, bool left)
	{
		if (!who || !who.player) return;
		Name rsqaN = "RSQA_Menu"; class<Object> rsqaC = rsqaN;
		if (!rsqaC) return;
		let cv = CVar.FindCVar('rsqa_rumble_backup');
		if (!cv || !cv.GetInt()) return;
		let it = ServiceIterator.Find("RSQA_Service");
		let s = it.Next();
		if (s) s.GetInt("buzz", "RSQGS", who.PlayerNumber(), left ? 1 : 0);
	}

	override void Tick()
	{
		Super.Tick();
		if (bDestroyed) return;
		if (!feels) { Destroy(); return; }
		SetOrigin(feels.pos, true);
		if (tleft <= 0) return;
		if (tleft == total) RumbleBackup(feels, left);
		double a = amp * tleft / double(total) / 3.2;
		tleft--;
		A_QuakeEx(left ? a : 0.0, left ? 0.0 : a, 0, 2, 0, 8, "", QF_WAVE, 17.5, 17.5, 1);
	}

	States { Spawn: TNT1 A 20; Stop; }
}

// THE KICK (stick down, +zoom, the series' button). Golden Souls has no kick of its own: this is the series' leg, with
// GNRC's numbers (2 x 5-15, berserk x10, 96 units, 112 in the air), a 3-tic swing before the hit.
class RSQGS_Kicking : Inventory
{
	const WIND = 3;
	int age;
	Default { Inventory.MaxAmount 1; +INVENTORY.UNDROPPABLE; +INVENTORY.UNTOSSABLE; }

	static void Start(PlayerPawn mo)
	{
		if (!mo || mo.health <= 0 || mo.FindInventory('RSQGS_Kicking')) return;
		mo.GiveInventory('RSQGS_Kicking', 1);
		mo.A_StartSound("rsqgs/kick", CHAN_AUTO);
	}

	static void Leg(PlayerPawn mo)
	{
		int dmg = 2 * random(5, 15);
		if (mo.FindInventory('PowerStrength', true)) dmg *= 10;
		bool air = !mo.player.onground && mo.vel.z != 0;
		double range = air ? 112 : 96;
		FTranslatedLineTarget t;
		double pitch = mo.AimLineAttack(mo.angle, range, t, 0., ALF_CHECK3D);
		mo.LineAttack(mo.angle, range, pitch, dmg, 'Melee', 'RSQGS_KickPuff', LAF_ISMELEEATTACK, t);
		mo.A_RadiusThrust(5000, 64, RTF_NOIMPACTDAMAGE | RTF_NOTMISSILE);
		RSQGS_Buzzer.Start(mo, 0, 0.5, 5);
		RSQGS_Buzzer.Start(mo, 1, 0.5, 5);
	}

	override void DoEffect()
	{
		Super.DoEffect();
		let mo = PlayerPawn(Owner);
		if (!mo || !mo.player || mo.health <= 0) { Destroy(); return; }
		if (++age >= WIND)
		{
			Leg(mo);
			Destroy();
		}
	}
}

class RSQGS_KickPuff : Actor
{
	Default
	{
		+NOBLOCKMAP +NOGRAVITY +PUFFONACTORS +NOEXTREMEDEATH
		AttackSound "rsqgs/kickhit";
		SeeSound "rsqgs/kickhit";
		DamageType "Melee";
		RenderStyle "None";
	}
	States
	{
	Spawn:
		TNT1 A 1;
		Stop;
	}
}

// the scope's camera (gun.zs ScopeTick)
class RSQGS_ScopeCam : Actor
{
	Default { +NOINTERACTION +NOBLOCKMAP +NOGRAVITY +DONTSPLASH +NOTELEPORT; Radius 1; Height 1; }
	States { Spawn: TNT1 A -1; Stop; }
}
