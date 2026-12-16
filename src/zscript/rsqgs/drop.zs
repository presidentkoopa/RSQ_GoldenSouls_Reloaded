// A loose magazine: falls, bounces, lies down. One with rounds left goes back into the reserve
// when a player walks over it; an empty one stays a while, then fades, and so does a part-full one, later.

class RSQGS_DropMag : Actor
{
	int rounds;
	Name reserve;
	int age;
	bool landed;

	Default
	{
		Radius 3;
		Height 4;
		Gravity 0.8;
		Mass 5;
		BounceType "Doom";
		BounceFactor 0.3;
		WallBounceFactor 0.3;
		BounceCount 4;
		+DROPOFF
		+NOTELEPORT
		+THRUACTORS
		+NOBLOCKMONST
		+MOVEWITHSECTOR
		+CANNOTPUSH
		-SOLID
	}

	void Init(RSQGS_Gun g, int n, double ang, double pit, double rol)
	{
		rounds = n;
		reserve = g.rReserve;
		angle = ang;
		pitch = pit;
		roll = rol;
		sprite = g.sprIdx;
		frame = 1;
	}

	override void Tick()
	{
		Super.Tick();
		if (bDestroyed) return;
		age++;
		if (!landed && pos.z <= floorz + 0.5 && Vel.z <= 0)
		{
			landed = true;
			pitch = 90;		// lie on the floor, wide face down
			roll = 90;
			A_StartSound("rsqgs/magfloor", CHAN_BODY, CHANF_DEFAULT, 0.5);
		}
		if (rounds > 0 && landed && age > 70 && !(age & 3))
		{
			for (int i = 0; i < MAXPLAYERS; i++)
			{
				if (!playeringame[i] || !players[i].mo) continue;
				let pm = players[i].mo;
				if (Distance3D(pm) > pm.radius + 12) continue;
				let c = RSQGS_Util.ClsInventory(reserve);
				if (!c) break;
				let have = pm.FindInventory(c);
				if (have && have.Amount >= have.MaxAmount) break;
				pm.GiveInventory(c, rounds);
				pm.A_StartSound("rsqgs/pouch", CHAN_AUTO, CHANF_DEFAULT, 0.7);
				Destroy();
				return;
			}
		}
		// an empty one after 45 seconds; one with rounds in it (nobody could take them: the reserve was full) after three minutes
		if (age > (rounds <= 0 ? 35 * 45 : 35 * 180))
		{
			A_FadeOut(0.02);
		}
	}

	States
	{
	Spawn:
		#### # -1;
		Stop;
	}
}
