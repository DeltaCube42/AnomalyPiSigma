//============================================================================
// Mall of PhiLambda - Children's Store: "The House That Isn't Right" (zone 03A)
//
// Design: Art Direction & Asset Register v1.0, section 4 (03A).
// Attached to a logic_script named  <prefix>script  (e.g. ks_dh_script).
//
// Five dollhouse rooms (info_target <prefix>room1..5 at the centre of each socket):
//   1 bedroom   2 living room   3 bathroom   4 playroom   5 entrance
// Five removable objects (prop_physics_override <prefix><name>, skin 0 normal / 1 corrupted):
//   rabbit clock mirror horse door      homes: info_target <prefix>home_<name>
//
//   Stage I  : bedroom = normal rabbit, living = normal clock, bathroom = normal mirror
//              -> <prefix>relay_stage1 (tune; ks_backGate opens the backroom playroom:
//                 horse + door, 2nd illustration, corruption field X)
//   Stage II : bedroom = corrupted horse, living = corrupted clock, bathroom = corrupted mirror,
//              playroom = normal rabbit, entrance = normal door
//              -> <prefix>relay_solved (clocks stop, mirror shows the carnival, horse display,
//                 music change, full-size door + K01 open). Latched for good.
//   Feedback when an object enters a socket the current stage uses (spec v1.1):
//     right object, right state -> <prefix>relay_ok         (green glow, click)
//     right object, wrong state -> <prefix>relay_wrongState (violet glow, low buzz)
//     wrong object              -> <prefix>relay_wrong      (amber glow, buzz)
//   Sockets the stage does not use (playroom / entrance in stage I) stay silent and inactive.
//   Nothing but Complete() ever latches; every object stays removable.
//   Returns counter (<prefix>counter): a corrupted object left on it is restored to normal.
//   Lost & found buttons: Recover() returns objects that are in no room to their homes
//   (horse + door live in the backroom playroom and stay put until stage I opens it).
//
// Inputs (RunScriptCode): Tick() [logic_timer, 4 Hz]  Corrupt(i)  Recover()  Report()
//============================================================================

NAMES <- ["rabbit", "clock", "mirror", "horse", "door"];
ROOMS <- ["-", "bedroom", "living", "bathroom", "playroom", "entrance"];
// required object per room (index into NAMES, -1 = must be empty / don't care) and its state
STAGE1 <- [[1, 0, false], [2, 1, false], [3, 2, false]];                       // [room, obj, corrupt]
STAGE2 <- [[1, 3, true], [2, 1, true], [3, 2, true], [4, 0, false], [5, 4, false]];
SOCKET <- Vector(40, 30, 26);     // half extents of a room socket around its marker (x = house depth)
COUNTER <- Vector(44, 24, 30);    // half extents of the returns counter

prefix <- "";
objs <- [];
rooms <- [];
counter <- null;
corrupt <- [false, false, false, false, false];
objRoom <- [0, 0, 0, 0, 0];       // room each object currently sits in (0 = none)
stage <- 0;                       // 0 = stage I, 1 = stage II, 2 = solved
wrong <- 0;                       // wrong placements (object or state)
wrongState <- 0;                  // ... of which: right object, wrong state
ok <- 0;                          // valid placements

function Fire(suffix, input)
{
	EntFire(prefix + suffix, input, "", 0.0);
}

function OnPostSpawn()
{
	local n = self.GetName();
	prefix = n.slice(0, n.len() - 6);
	foreach (nm in NAMES) objs.append(Entities.FindByName(null, prefix + nm));
	rooms.append(null);
	for (local r = 1; r <= 5; r++) rooms.append(Entities.FindByName(null, prefix + "room" + r));
	counter = Entities.FindByName(null, prefix + "counter");
	local ok = counter != null;
	foreach (o in objs) ok = ok && o != null;
	for (local r = 1; r <= 5; r++) ok = ok && rooms[r] != null;
	printl("DH_READY " + prefix + " entities=" + ok);
}

function Abs(v) { return v < 0 ? -v : v; }

function Inside(pos, centre, half)
{
	local d = pos - centre;
	return Abs(d.x) <= half.x && Abs(d.y) <= half.y && Abs(d.z) <= half.z;
}

function RoomOf(i)
{
	if (objs[i] == null) return 0;
	local p = objs[i].GetOrigin() + Vector(0, 0, 4);
	for (local r = 1; r <= 5; r++)
		if (rooms[r] != null && Inside(p, rooms[r].GetOrigin(), SOCKET)) return r;
	return 0;
}

function Wanted()
{
	return stage == 0 ? STAGE1 : STAGE2;
}

// object i just entered room r: 0 = socket unused this stage, 1 = fits,
// 2 = right object in the wrong state, 3 = wrong object
function Fits(i, r)
{
	foreach (w in Wanted())
		if (w[0] == r)
		{
			if (w[1] != i) return 3;
			return w[2] == corrupt[i] ? 1 : 2;
		}
	return 0;
}

function Complete()
{
	foreach (w in Wanted())
	{
		if (objRoom[w[1]] != w[0] || corrupt[w[1]] != w[2]) return false;
		for (local j = 0; j < 5; j++)              // the room must hold only that object
			if (j != w[1] && objRoom[j] == w[0]) return false;
	}
	return true;
}

function Tick()
{
	if (stage == 2) return;
	for (local i = 0; i < 5; i++)
	{
		local r = RoomOf(i);
		if (r != objRoom[i])
		{
			objRoom[i] = r;
			local f = r > 0 ? Fits(i, r) : 0;
			if (f == 1) { ok++; Fire("relay_ok", "Trigger"); }
			else if (f == 2) { wrong++; wrongState++; Fire("relay_wrongState", "Trigger"); }
			else if (f == 3) { wrong++; Fire("relay_wrong", "Trigger"); }
		}
		// returns counter: a corrupted object left on it comes back normal
		if (corrupt[i] && counter != null && objs[i] != null &&
		    Inside(objs[i].GetOrigin() + Vector(0, 0, 4), counter.GetOrigin(), COUNTER))
		{
			corrupt[i] = false;
			EntFire(prefix + NAMES[i], "Skin", "0", 0.0);
			Fire("relay_restore", "Trigger");
		}
	}
	if (Complete())
	{
		stage++;
		Fire(stage == 1 ? "relay_stage1" : "relay_solved", "Trigger");
		printl("DH_STAGE " + prefix + " stage=" + stage);
	}
}

function Corrupt(i)
{
	if (corrupt[i]) return;
	corrupt[i] = true;
	EntFire(prefix + NAMES[i], "Skin", "1", 0.0);
	Fire("relay_corrupt", "Trigger");
}

// lost & found: objects in no room (and not yet in play: horse/door stay put before stage I)
function Recover()
{
	for (local i = 0; i < 5; i++)
	{
		if (objs[i] == null || objRoom[i] != 0) continue;
		if (i >= 3 && stage == 0) continue;
		local home = Entities.FindByName(null, prefix + "home_" + NAMES[i]);
		if (home == null) continue;
		objs[i].SetVelocity(Vector(0, 0, 0));
		objs[i].SetOrigin(home.GetOrigin());
		EntFire(prefix + NAMES[i], "Wake", "", 0.0);
	}
	Fire("relay_recover", "Trigger");
}

function Report()
{
	local rs = "", cs = "";
	for (local i = 0; i < 5; i++)
	{
		rs += (i ? "," : "") + NAMES[i] + ":" + ROOMS[objRoom[i]];
		cs += corrupt[i] ? "1" : "0";
	}
	printl("DH_STATE " + prefix + " stage=" + stage + " wrong=" + wrong + " wstate=" + wrongState + " ok=" + ok + " corrupt=" + cs + " rooms=" + rs);
}
