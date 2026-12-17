// Swaps Golden Souls' 2D weapons for the VR ones. Golden Souls' weapons are DECORATE, so ZScript can't inherit from them
// or 'replaces' them at compile time: everything is by name, at run time. The pairs are the build's gun table
// (RSQGS_Table, zscript/rsqgs/guns.zs).

class RSQGS_Handler : EventHandler
{
	// RSQ Grenade is loaded (found by its handler's name, a String looked up at run time: no dependency). Golden Souls has no
	// grenade and this set adds none, so the quick grenade button (+user1) is RSQ Grenade's alone either way.
	static bool RSQGrenade()
	{
		String n = "RSQGN_Handler";
		class<Object> c = n;
		return c != null;
	}

	// THE SERIES' BUTTONS (RSQ Controls, rsq_ubqseries design/controls/CONTROLS.md), read from the synced command:
	//   stick down, +zoom:            kick (fx.zs RSQGS_Kicking: the series' leg; Golden Souls has none).
	//   grip + A, +user3:             Dual, as the Dual Wield key.
	//   grip + stick up, +user1:      quick grenade: nothing here, with or without RSQ Grenade (RSQGrenade above).
	//   grip + stick down, +reload:   the gun hand's gun is reloaded in its own DoEffect; the off hand's gun here (the
	//                                 engine sends the off hand's Reload only on +oh_reload, which the layout does not bind).
	void Buttons(PlayerInfo p)
	{
		let mo = p.mo;
		if (mo.health <= 0) return;
		int now = p.cmd.buttons, was = p.oldbuttons;
		if ((now & BT_ZOOM) && !(was & BT_ZOOM) && RSQGS_Gun(p.ReadyWeapon)) RSQGS_Kicking.Start(mo);
		if ((now & BT_USER3) && !(was & BT_USER3)) RSQGS_Dual.Toggle(p);
		if ((now & (BT_RELOAD | BT_MAINHANDRELOAD | BT_OFFHANDRELOAD)) && !(was & (BT_RELOAD | BT_MAINHANDRELOAD | BT_OFFHANDRELOAD)))
		{
			let o = RSQGS_Gun(p.OffhandWeapon);
			if (o && o.rigReady) o.QuickReload(mo);
		}
	}

	override void CheckReplacement(ReplaceEvent e)
	{
		if (!e.Replacee) return;
		let on = CVar.FindCVar("sv_rsqgs_replace");
		if (on && !on.GetBool()) return;
		Name n = e.Replacee.GetClassName();
		// Doom's Fist stands for "the bare hand" to the RSQ series (the Wheel's fist card asks what replaces it): ours
		if (n == 'Fist') { e.Replacement = 'RSQGS_Fists'; return; }
		for (int i = 0; i < RSQGS_Table.Count(); i++)
		{
			if (n == Name(RSQGS_Table.From(i)))
			{
				class<Actor> to = RSQGS_Table.To(i);
				if (to) e.Replacement = to;
				return;
			}
		}
	}

	// guns that arrive some other way (the player's start items, give, scripts) are swapped in the inventory
	override void WorldTick()
	{
		for (int p = 0; p < MAXPLAYERS; p++)
			if (playeringame[p] && players[p].mo) { RSQ_Hands.Upkeep(players[p].mo); Buttons(players[p]); }
		if (level.maptime % 5) return;
		let on = CVar.FindCVar("sv_rsqgs_replace");
		if (on && !on.GetBool()) return;
		for (int p = 0; p < MAXPLAYERS; p++)
		{
			if (!playeringame[p] || !players[p].mo) continue;
			let pm = players[p].mo;
			for (int i = 0; i < RSQGS_Table.Count(); i++)
			{
				class<Inventory> from = RSQGS_Util.ClsInventory(RSQGS_Table.From(i));
				class<Inventory> to = RSQGS_Util.ClsInventory(RSQGS_Table.To(i));
				if (!from || !to) continue;
				let old = Weapon(pm.FindInventory(from, false));
				if (!old || old.GetClass() != from) continue;
				let neu = Weapon(pm.FindInventory(to));
				if (!neu)
				{
					// Golden Souls' weapon has already given its ammunition: the VR gun that takes its place gives none
					let g = Weapon(Actor.Spawn(to, pm.pos, NO_REPLACE));
					if (g)
					{
						g.AmmoGive1 = 0; g.AmmoGive2 = 0;
						g.bQuiet = true;
						if (!g.CallTryPickup(pm)) g.Destroy();
					}
					neu = Weapon(pm.FindInventory(to));
				}
				// THE SECOND GUN: Golden Souls' weapon handed over again while the VR gun is carried
				else RSQGS_Dual.Second(pm, RSQGS_Gun(neu));
				bool sel = players[p].ReadyWeapon == old || players[p].PendingWeapon == old;
				if (sel && neu) players[p].PendingWeapon = neu;
				old.Destroy();
			}
		}
	}
}
