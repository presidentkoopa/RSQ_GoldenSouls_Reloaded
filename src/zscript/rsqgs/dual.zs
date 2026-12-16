// DUAL WIELD: a gun in each hand (after BD22 VR Weapons' RSQ_Dual). The off-hand copies' classes are generated with the guns (tools/build.py: zscript/rsqgs/guns.zs).
// Each dual-able gun has an off-hand copy: the same gun with its own magazine, living in the off hand. The Dual Wield key
// (netevent rsqgs_dual; bind it under Customize Controls) puts the copy of the gun you are holding in your off hand, or
// takes it away again and gives you your hand back. With sv_rsqgs_dual_second on, the copy has to be found first: picking up
// a gun you already carry gives it. Changing the main gun takes it away too. Reserve ammunition is shared.
// Guns: every gun of the set (Golden Souls itself has no pairs).

// THE RULE (test22, after BD22 VR Reloaded's RSQ_Dual, which the RSQ Wheel and Tactical Rig are written against):
//   - Owning a gun is owning its main-hand class. Its off-hand version (RSQGS_Off_<gun>) is made when first needed.
//   - Whatever moves a gun into a hand (the Dual Wield key, the Wheel, the Tactical Rig, a script), the version for THAT hand
//     is put there, every tic (Versions): the Rig flags the main class as an off-hand weapon, the Wheel asks the service.
//   - One gun is one gun: with a single Luger its two versions share one magazine state, which moves with it (MoveState).
//     The same gun in BOTH hands needs a second one (sv_rsqgs_dual_second; a pickup of a gun already carried is it).
class RSQGS_Dual : EventHandler
{
	static bool On(PlayerInfo p)
	{
		let c = CVar.GetCVar("rsqgs_dual", p);
		return !c || c.GetBool();
	}

	// the per-gun row (rsq_dual_<gun>): off = never paired
	static bool GunOn(PlayerInfo p, Weapon g)
	{
		if (!g) return false;
		String n = g.GetClassName();
		n = n.Left(10) ~== "RSQGS_Off_" ? n.Mid(10) : n.Mid(6);
		let c = CVar.GetCVar("rsq_dual_" .. n.MakeLower(), p);
		return !c || c.GetBool();
	}

	static bool IsCopy(Weapon g) { String n = g.GetClassName(); return n.Left(10) ~== "RSQGS_Off_"; }

	static class<Weapon> CopyOf(Weapon g)
	{
		if (!g) return null;
		String n = g.GetClassName();
		if (!(n.Left(6) ~== "RSQGS_") || n.Left(10) ~== "RSQGS_Off_") return null;
		class<Weapon> c = "RSQGS_Off_" .. n.Mid(6);
		return c;
	}

	static class<Weapon> MainOf(Weapon g)
	{
		if (!g || !IsCopy(g)) return null;
		String n = g.GetClassName();
		class<Weapon> c = "RSQGS_" .. n.Mid(10);
		return c;
	}

	// two of this gun are carried
	static bool HasSecond(Actor who, class<Weapon> main)
	{
		if (!sv_rsqgs_dual_second) return true;
		let g = RSQGS_Gun(who.FindInventory(main));
		return g && g.second;
	}

	// A second pickup of a gun the player already carries is the second gun of the pair.
	static void Second(Actor who, RSQGS_Gun g)
	{
		if (!g || g.second || !CopyOf(g)) return;
		g.second = true;
		if (who && who.player && who.CheckLocalView()) Console.MidPrint(null, "A second " .. g.GetTag() .. ": the Dual Wield key puts it in your other hand");
	}

	// one gun, two versions: what is loaded moves with it
	static void MoveState(RSQGS_Gun a, RSQGS_Gun b)
	{
		bool t;
		t = a.magIn; a.magIn = b.magIn; b.magIn = t;
		t = a.chambered; a.chambered = b.chambered; b.chambered = t;
		t = a.cocked; a.cocked = b.cocked; b.cocked = t;
		t = a.lockedBack; a.lockedBack = b.lockedBack; b.lockedBack = t;
		t = a.isOpen; a.isOpen = b.isOpen; b.isOpen = t;
		t = a.racked; a.racked = b.racked; b.racked = t;
		t = a.semi; a.semi = b.semi; b.semi = t;
		t = a.rifleLoaded; a.rifleLoaded = b.rifleLoaded; b.rifleLoaded = t;
		t = a.rifleInit; a.rifleInit = b.rifleInit; b.rifleInit = t;
		int i;
		i = a.magRounds; a.magRounds = b.magRounds; b.magRounds = i;
		i = a.spent; a.spent = b.spent; b.spent = i;
		double d;
		d = a.bolt; a.bolt = b.bolt; b.bolt = d;
		d = a.openF; a.openF = b.openF; b.openF = d;
		a.boltOld = a.bolt; b.boltOld = b.bolt; a.openFOld = a.openF; b.openFOld = b.openF;
	}

	// the version of gun g for a hand (made if need be)
	static Weapon VersionFor(PlayerPawn mo, Weapon g, bool off)
	{
		class<Weapon> want = off ? CopyOf(g) : MainOf(g);
		if (!want) return (IsCopy(g) == off) ? g : null;		// already that version, or a gun with only one
		let w = Weapon(mo.FindInventory(want));
		if (!w)
		{
			mo.GiveInventory(want, 1);
			w = Weapon(mo.FindInventory(want));
		}
		return w;
	}

	static void Hands(PlayerInfo p)
	{
		let h = Weapon(p.mo.FindInventory('RSQ_Hands'));
		if (h) p.PendingWeapon = h;
	}

	// a hand's weapon turned into its other version in place (BD22 VR's Become): it rises from where it is
	static void Become(PlayerInfo p, Weapon was, Weapon now, bool off)
	{
		was.bOffhandWeapon = IsCopy(was);
		now.bOffhandWeapon = off;
		if (off) { p.OffhandWeapon = now; if (p.ReadyWeapon == now) p.ReadyWeapon = null; }
		else { p.ReadyWeapon = now; if (p.OffhandWeapon == now) p.OffhandWeapon = null; }
		p.SetPsprite(off ? PSP_OFFHANDWEAPON : PSP_WEAPON, now.GetUpState(), false, now);
		if (p.PendingWeapon == now) p.PendingWeapon = WP_NOCHANGE;
	}

	static void Versions(PlayerPawn mo)
	{
		let p = mo.player;
		// on its way into a hand: the right version is raised instead
		let pend = RSQGS_Gun(p.PendingWeapon);
		if (pend && p.PendingWeapon != WP_NOCHANGE)
		{
			bool off = pend.bOffhandWeapon;
			Weapon w = pend;
			if (IsCopy(pend) != off)
			{
				let v = VersionFor(mo, pend, off);
				if (v && v != pend)
				{
					pend.bOffhandWeapon = IsCopy(pend);
					v.bOffhandWeapon = off;
					w = v;
				}
			}
			p.PendingWeapon = ((off ? p.OffhandWeapon : p.ReadyWeapon) == w) ? WP_NOCHANGE : w;
		}
		// already in a hand as the other hand's version
		let o = RSQGS_Gun(p.OffhandWeapon);
		if (o && !IsCopy(o) && CopyOf(o))
		{
			let w = VersionFor(mo, o, true);
			if (w && w != o) Become(p, o, w, true);
		}
		let r = RSQGS_Gun(p.ReadyWeapon);
		if (r && IsCopy(r))
		{
			let w = VersionFor(mo, r, false);
			if (w && w != r) Become(p, r, w, false);
		}
	}

	override void NetworkProcess(ConsoleEvent e)
	{
		if (e.Name != "rsqgs_dual" || e.Player < 0 || !playeringame[e.Player]) return;
		Toggle(players[e.Player]);
	}

	// the Dual Wield key: from the pack's own key (a network event) or Golden Souls' (its StartDualWield token, play)
	static void Toggle(PlayerInfo p)
	{
		if (!p.mo || p.mo.health <= 0) return;
		if (RSQGS_Gun(p.OffhandWeapon)) { Hands(p); return; }
		if (!On(p)) return;
		let cc = CopyOf(p.ReadyWeapon);
		if (!cc) { if (p == players[consoleplayer]) Console.MidPrint(null, "This weapon cannot be carried in pairs"); return; }
		if (!GunOn(p, p.ReadyWeapon)) { if (p == players[consoleplayer]) Console.MidPrint(null, "Dual Wield is off for this gun (Options > VR Weapons > Dual Wield)"); return; }
		if (!HasSecond(p.mo, (class<Weapon>)(p.ReadyWeapon.GetClass())))
		{
			if (p == players[consoleplayer]) Console.MidPrint(null, "You need a second one: pick up another " .. p.ReadyWeapon.GetTag());
			return;
		}
		let c = Weapon(p.mo.FindInventory(cc));
		if (!c)
		{
			p.mo.GiveInventory(cc, 1);
			c = Weapon(p.mo.FindInventory(cc));
		}
		if (c) p.PendingWeapon = c;
	}

	// With one of a gun, its loaded state lives on whichever version is in use: bring it to that version.
	static void Carry(PlayerPawn mo, class<Weapon> mc, bool toCopy)
	{
		let m = RSQGS_Gun(mo.FindInventory(mc));
		if (!m || m.second && sv_rsqgs_dual_second || m.stateOnCopy == toCopy) return;
		let c = RSQGS_Gun(mo.FindInventory(CopyOf(m)));
		if (!c) return;
		MoveState(m, c);
		m.stateOnCopy = toCopy;
	}

	Weapon lastReady[MAXPLAYERS], lastOff[MAXPLAYERS];
	int bare[MAXPLAYERS];

	override void WorldTick()
	{
		for (int i = 0; i < MAXPLAYERS; i++)
		{
			if (!playeringame[i]) continue;
			let p = players[i];
			let mo = p.mo;
			if (!mo || mo.health <= 0) continue;
			Versions(mo);
			let r = RSQGS_Gun(p.ReadyWeapon);
			let o = RSQGS_Gun(p.OffhandWeapon);
			if (o && (!On(p) || (MainOf(o) && r && r.GetClass() == MainOf(o) && !GunOn(p, o))) && p.PendingWeapon == WP_NOCHANGE) { Hands(p); o = null; }
			class<Weapon> oc = o ? MainOf(o) : null;
			if (r && o && oc && r.GetClass() == oc && !HasSecond(mo, oc))
			{
				// one gun, asked into both hands: the hand it has just come to keeps it, the other lets go
				bool mainNew = p.ReadyWeapon != lastReady[i], offNew = p.OffhandWeapon != lastOff[i];
				let fs = Weapon(mo.FindInventory('RSQGS_Fists'));
				let hs = Weapon(mo.FindInventory('RSQ_Hands'));
				if (offNew && fs) { Carry(mo, oc, true); Become(p, r, fs, false); }
				else if (hs)
				{
					Carry(mo, oc, false); Become(p, o, hs, true);
					if (!mainNew && i == consoleplayer) Console.MidPrint(null, "You have only one " .. r.GetTag());
				}
			}
			else
			{
				if (o && oc) Carry(mo, oc, true);
				if (r && !IsCopy(r) && CopyOf(r)) Carry(mo, (class<Weapon>)(r.GetClass()), false);
			}
			// a main hand left holding nothing (a mod took its gun to the other hand) gets the fists
			if (!p.ReadyWeapon && p.PendingWeapon == WP_NOCHANGE) bare[i]++; else bare[i] = 0;
			if (bare[i] > 8)
			{
				let fs = Weapon(mo.FindInventory('RSQGS_Fists'));
				if (fs) p.PendingWeapon = fs;
				bare[i] = 0;
			}
			lastReady[i] = p.ReadyWeapon; lastOff[i] = p.OffhandWeapon;
		}
	}
}

// THE OFF-HAND RULE FOR THE RSQ SERIES (Wheel, Tactical Rig): BD22 VR Reloaded's service, under its name, as the series' other
// weapon sets carry it. "main.of" an off-hand version's gun, "off.of" a gun's off-hand version ("" if none), "is.off", and
// "equip" (class, hand 0 main / 1 off, pawn): the gun into that hand as its version for that hand.
class RSQ_BD22OffhandService : Service
{
	static clearscope String Answer(String request, String cls)
	{
		bool off = cls.Left(10) ~== "RSQGS_Off_";
		if (request ~== "main.of")
		{
			if (!off) return cls;
			class<Weapon> m = "RSQGS_" .. cls.Mid(10);
			return m ? m.GetClassName() .. "" : cls;
		}
		if (request ~== "off.of")
		{
			if (off || !(cls.Left(6) ~== "RSQGS_")) return "";
			class<Weapon> o = "RSQGS_Off_" .. cls.Mid(6);
			return o ? o.GetClassName() .. "" : "";
		}
		return "";
	}

	override String GetString(String request, String stringArg, int intArg, double doubleArg, Object objectArg, Name nameArg) { return Answer(request, stringArg); }
	override String GetStringUI(String request, String stringArg, int intArg, double doubleArg, Object objectArg, Name nameArg) { return Answer(request, stringArg); }
	override int GetIntUI(String request, String stringArg, int intArg, double doubleArg, Object objectArg, Name nameArg)
	{
		return (request ~== "is.off" && Answer("main.of", stringArg) != stringArg) ? 1 : 0;
	}

	override int GetInt(String request, String stringArg, int intArg, double doubleArg, Object objectArg, Name nameArg)
	{
		if (request ~== "is.off") return Answer("main.of", stringArg) != stringArg ? 1 : 0;
		if (!(request ~== "equip")) return 0;
		let mo = PlayerPawn(objectArg);
		if (!mo || !mo.player || mo.health <= 0) return 0;
		String main = Answer("main.of", stringArg);
		if (Answer("off.of", main) == "") return 0;		// not one of our guns with an off-hand version: the asker does its own
		class<Weapon> mc = main;
		let g = Weapon(mo.FindInventory(mc));
		if (!g) return 1;								// not carried
		let p = mo.player;
		bool off = intArg == 1;
		// the gun is sent to that hand; RSQGS_Dual.Versions puts the hand's version there and empties the other hand of it
		if ((off ? p.OffhandWeapon : p.ReadyWeapon) == g) return 1;
		let c = Weapon(mo.FindInventory(RSQGS_Dual.CopyOf(g)));
		if (off && c && p.OffhandWeapon == c) return 1;
		Weapon w = (off && c && RSQGS_Dual.HasSecond(mo, mc)) ? c : g;
		w.bOffhandWeapon = off;
		p.PendingWeapon = w;
		return 1;
	}
}
