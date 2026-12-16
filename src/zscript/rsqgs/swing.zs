// Punch and blade-swing detection, taken from BD22 VR Weapons' RSQ_FistHand (src/zscript/rsq/fists.zs), which fixed this
// exact fault there ("constantly firing when I walk around"): the hand is measured IN THE BODY'S OWN FRAME (from the pawn at
// view height, turned by the pawn's angle), so walking, strafing and turning move nothing. A punch must be all of: fast (over
// the speed in the body frame), mostly forward, a real jab (15 cm forward within the last 6 tics) and out in front (25 cm
// ahead of the body). After a blow the hand must come back or go still before the next. A step of more than half a metre in
// one tic is the frame changing (snap turn, map start), not the arm: the history starts again.
// A blade (knife, axe, spear) uses the same frame, history, jump guard and re-arm, but may swing in any direction.
class RSQGS_Swing play
{
	const CALM = 0.35;
	const FORWARD = 0.7;
	const JAB_LEN = 0.15;
	const FRONT = 0.25;
	const RECOCK = 0.08;
	const HIST = 6;
	const JUMP = 0.5;

	double fx[HIST], fy[HIST], fz[HIST];
	int head, count;
	bool ready;
	double peak;
	Vector3 dir;		// world direction of the blow just detected
	double speedMS;		// body-frame speed, m/s (for the hand's look)

	Vector3 bodyOld, stepOld;	// the pawn's place and step last tic

	void Reset() { count = 0; ready = false; speedMS = 0; }

	// true on the tic a blow lands. jab: a punch (forward rules); otherwise a blade swing in any direction.
	bool Tick(PlayerPawn mo, Vector3 hand, double ms, bool jab)
	{
		let cv = CVar.FindCVar('vr_vunits_per_meter');
		double vu = cv ? cv.GetFloat() : 34;
		if (vu <= 0) vu = 34;
		// The body stopping or starting dead (a wall, a teleport, a lift) is not the arm: if the pawn's step changed by more
		// than 3 units in one tic (a run builds up at about 1.5 a tic), start the history again.
		Vector3 step = mo.pos - bodyOld;
		bool jolt = (step - stepOld).Length() > 3;
		bodyOld = mo.pos; stepOld = step;
		if (jolt) { Reset(); return false; }
		Vector3 d = hand - (mo.pos.x, mo.pos.y, mo.player ? mo.player.viewz : mo.pos.z);
		double c = cos(mo.angle), s = sin(mo.angle);
		double lf = d.x * c + d.y * s, ll = -d.x * s + d.y * c, lu = d.z;
		if (count > 0 && (lf - fx[head], ll - fy[head], lu - fz[head]).Length() > JUMP * vu) Reset();
		int prev = head;
		head = (head + 1) % HIST;
		fx[head] = lf; fy[head] = ll; fz[head] = lu;
		if (count < HIST)
		{
			count++;
			if (count < 2) { speedMS = 0; return false; }
		}
		Vector3 v = (lf - fx[prev], ll - fy[prev], lu - fz[prev]);
		double speed = v.Length();
		speedMS = speed * 35. / vu;
		double thr = ms * vu / 35.;
		if (!ready)
		{
			if (speed < thr * CALM || (jab && lf < peak - RECOCK * vu)) ready = true;
			return false;
		}
		if (speed < thr) return false;
		if (jab)
		{
			if (v.x / speed < FORWARD || lf < FRONT * vu) return false;
			double back = lf;
			for (int i = 0; i < count; i++) back = min(back, fx[(head - i + HIST) % HIST]);
			if (lf - back < JAB_LEN * vu) return false;
		}
		else
		{
			// a real swing: the blade has travelled JAB_LEN across the window, not a twitch
			int o = (head - (count - 1) + HIST) % HIST;
			if ((lf - fx[o], ll - fy[o], lu - fz[o]).Length() < JAB_LEN * vu) return false;
		}
		ready = false;
		peak = lf;
		dir = (v.x * c - v.y * s, v.x * s + v.y * c, v.z) / speed;
		return true;
	}
}
