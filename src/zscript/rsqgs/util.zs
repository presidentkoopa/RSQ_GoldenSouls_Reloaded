// RSQGS maths. Gun frame: metres, x forward (muzzle), y left, z up, origin at the pistol grip.
// World offsets are turned "metric" first: doom units / vr_vunits_per_meter, with the vertical
// axis un-stretched by the level's pixel ratio (QuestZDoom squashes Y by pixelstretch).

class RSQGS_Util abstract
{
	// left-handed play (QuestZDoom's control scheme 10 and up): the gun is on the left controller, which the engine draws mirrored
	static bool Lefty()
	{
		let cv = CVar.FindCVar('vr_control_scheme');
		return cv && cv.GetInt() >= 10;
	}

	static double VUPM()
	{
		let cv = CVar.FindCVar("vr_vunits_per_meter");
		double v = cv ? cv.GetFloat() : 34.0;
		return v > 0 ? v : 34.0;
	}

	static double Stretch()
	{
		double s = level.pixelstretch;
		return s > 0 ? s : 1.2;
	}

	// run-time class lookup by name (Golden Souls classes are DECORATE, unknown when ZScript compiles)
	static clearscope class<Actor> ClsActor(Name n) { class<Actor> c = n; return c; }
	static clearscope class<Ammo> ClsAmmo(Name n) { class<Ammo> c = n; return c; }
	static clearscope class<Inventory> ClsInventory(Name n) { class<Inventory> c = n; return c; }

	static Vector3 ToMetric(Vector3 d)
	{
		double u = VUPM();
		return (d.x / u, d.y / u, d.z * Stretch() / u);
	}

	static Vector3 ToUnits(Vector3 m)
	{
		double u = VUPM();
		return (m.x * u, m.y * u, m.z * u / Stretch());
	}

	// Gun frame (x forward, y left, z up; metres) -> the model space a HUD layer's translation and pivot live in
	// (hw_weapon / models.cpp: applied before the MODELDEF scale): x LEFT, y up, z back. x is left, not right, because the
	// guns' MODELDEF X scale is negative (-100). With the old +100 it was (-y, z, -x).
	static clearscope Vector3 ToHud(Vector3 g)
	{
		return (g.y, g.z, -g.x);
	}

	// QuestZDoom 17.3 never hands a layer's pivot to the renderer (hw_weapon.cpp calls ModifyBobPivotLayer3D with the wrong
	// parameters, so an override cannot tell the layers apart). Rotating by r (the engine's order: r.x about Y, r.y about X,
	// r.z about Z, degrees) about pivot p is the same as rotating about the origin after this extra translation.
	static clearscope Vector3 PivotShift(Vector3 p, Vector3 r)
	{
		double a = -r.x, b = -r.y, c = -r.z;
		Vector3 v = (p.x * cos(a) + p.z * sin(a), p.y, -p.x * sin(a) + p.z * cos(a));		// about Y
		v = (v.x, v.y * cos(b) - v.z * sin(b), v.y * sin(b) + v.z * cos(b));				// about X
		v = (v.x * cos(c) - v.y * sin(c), v.x * sin(c) + v.y * cos(c), v.z);				// about Z
		return v - p;
	}
}

// A hand pose: position (doom units) and unit axes in metric world space.
// The axes come from AttackDir / OffhandDir, i.e. from the very matrix QuestZDoom draws the HUD
// model with and fires along, so the gun frame always matches what the player sees.
// (AttackAngle is not the barrel direction: it carries a -90 degree convention offset.)
class RSQGS_Pose
{
	Vector3 pos, f, l, u;
	double ang, pit, rol;

	static Vector3 DirOf(Vector3 ap)
	{
		double ca = cos(ap.x), sa = sin(ap.x), cp = cos(ap.y), sp = sin(ap.y);
		Vector3 d = (ca * cp, sa * cp, -sp * RSQGS_Util.Stretch());
		return d.Unit();
	}

	// fwd / up given as (angle, pitch, 0) from AttackDir / OffhandDir at (angle, pitch) and (angle, pitch + 90)
	// (rig-measured: pitch + 90 comes back as the hand's UP).
	// Left is NOT asked of the engine: for the hand it reverses (the left controller, hw_vrmodes.cpp GetWeaponTransform)
	// its matrix is mirrored left-right, so its "left" comes back as right and a frame built on it is upside down.
	// Forward and up are the same either way; left is up x forward.
	// mirrored: this hand's model is drawn mirrored left-right by the engine and its gun-frame numbers must follow the drawing
	// (the GUN in a left-handed player's hand): the frame's left is then the world's right.
	void SetFrom(Vector3 p, Vector3 fwdAP, Vector3 upAP, bool mirrored = false)
	{
		pos = p;
		f = DirOf(fwdAP);
		Vector3 u0 = DirOf(upAP);
		l = (u0 cross f).Unit();
		u = f cross l;
		if (mirrored) l = -l;
		ang = atan2(f.y, f.x);
		pit = -asin(clamp(f.z, -1, 1));
		Vector3 hl = (-sin(ang), cos(ang), 0);
		Vector3 hu = (cos(ang) * sin(pit), sin(ang) * sin(pit), cos(pit));
		rol = atan2(l dot hu, l dot hl);
	}

	// doom-unit world point -> this hand's frame (metres)
	Vector3 ToLocal(Vector3 world)
	{
		Vector3 m = RSQGS_Util.ToMetric(world - pos);
		return (m dot f, m dot l, m dot u);
	}

	Vector3 DirToLocal(Vector3 m) { return (m dot f, m dot l, m dot u); }
	Vector3 DirToWorld(Vector3 g) { return f * g.x + l * g.y + u * g.z; }

	// this hand's frame point (metres) -> doom-unit world point
	Vector3 ToWorld(Vector3 g) { return pos + RSQGS_Util.ToUnits(DirToWorld(g)); }
}
