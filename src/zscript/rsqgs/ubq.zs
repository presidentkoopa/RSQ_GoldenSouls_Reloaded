// What the RSQ UBQ series asks of a weapon pack, answered for the RSQGS guns. Neither side links against the other: each
// mod finds these by the name inside the class name and asks in strings (RSQ_UBQSeries: LaserSight sight.zs MuzzleFor,
// GunCards card.zs ModeOf). The Tactical Rig's holster table is the RSQTRFIT lump (tools/make_rsqtrfit.py).

// RSQ LaserSight: where each gun's barrel ends. "forward up side" in metres from the grip; side is to the gun's RIGHT.
class RSQGS_LaserMuzzleService : Service
{
	override String GetString(String request, String stringArg, int intArg, double doubleArg, Object objectArg)
	{
		if (request != "laser.muzzle") return "";
		let g = RSQGS_Gun(objectArg);
		if (!g || g.rMuzzle == (0, 0, 0)) return "";
		return String.Format("%.4f %.4f %.4f", g.rMuzzle.x, g.rMuzzle.z, -g.rMuzzle.y);
	}
}

// RSQ Gun Cards: the MODE line on the weapon card, for the guns with a fire selector (and the Drilling's rifle barrel).
class RSQGS_GunModeService : Service
{
	override String GetString(String request, String stringArg, int intArg, double doubleArg, Object objectArg)
	{
		if (request != "firemode") return "";
		let g = RSQGS_Gun(objectArg);
		if (!g || !g.AltOn()) return "";
		if (g.rAlt == RSQGS_Gun.ALT_SELECT) return g.semi ? "SEMI" : "AUTO";
		if (g.rAlt == RSQGS_Gun.ALT_SCOPE) return g.scopeOn ? "SCOPE 4X" : "SCOPE OFF";
		return "";
	}
}
