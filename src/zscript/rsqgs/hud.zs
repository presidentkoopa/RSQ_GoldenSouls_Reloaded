// AMMUNITION ON THE HUD. Golden Souls' status bar (sbarinfo.txt) draws the gun hand's weapon by Ammo1 / Ammo2, which the VR
// guns keep (the reserve and Golden Souls' own loaded counter), so the gun hand needs nothing here. With a gun in each hand
// the off gun's count is drawn bottom left (as BD22 VR's VR Row shows each hand's ammo on its side). rsqgs_offhud off hides it.
class RSQGS_HUD : EventHandler
{
	ui Font fnt;

	// x, y: from the screen's left (x >= 0) or right (x < 0) edge and from its bottom, in the status bar's 320x200 units
	ui void Count(RSQGS_Gun g, double x, double y)
	{
		if (!g) return;
		double k = max(1.0, Screen.GetHeight() / 200.0);
		String a = String.Format("%d", g.HudLoaded());
		String b = g.Ammo1 && !g.direct ? String.Format("%d", g.Ammo1.Amount) : "";
		double cx = x >= 0 ? x * k : Screen.GetWidth() + x * k;
		double cy = Screen.GetHeight() - y * k;
		Screen.DrawText(fnt, Font.CR_WHITE, cx - fnt.StringWidth(a) * k / 2, cy, a, DTA_ScaleX, k, DTA_ScaleY, k);
		if (b != "")
		{
			Font sf = smallfont;
			Screen.DrawText(sf, Font.CR_GRAY, cx - sf.StringWidth(b) * k / 2, cy + (fnt.GetHeight() + 1) * k, b, DTA_ScaleX, k, DTA_ScaleY, k);
		}
	}

	override void RenderOverlay(RenderEvent e)
	{
		let p = players[consoleplayer];
		if (!p.mo || p.mo.health <= 0 || automapactive || gamestate != GS_LEVEL) return;
		let c = CVar.GetCVar("rsqgs_offhud", p);
		if (c && !c.GetBool()) return;
		if (!fnt) fnt = bigfont;
		let o = RSQGS_Gun(p.OffhandWeapon);
		if (o) Count(o, 100, 30);
	}
}
