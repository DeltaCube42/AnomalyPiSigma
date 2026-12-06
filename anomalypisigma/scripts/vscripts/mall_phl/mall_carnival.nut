//============================================================================
// Mall of PhiLambda - Carnival (zone 04): girl doll, blackout, breaker, exits.
// Spec: docs/active/MALL_Z04_Z05_Z06_Z09_GAMEPLAY_IMPLEMENTATION_SPEC_v1_0.md section 1 (C02).
// Attached to the logic_script "ca_script".
//
// Separate flags (all in this scope, so they survive save/load):
//   blackoutTriggered  the main lights tripped once (never again, never after the breaker)
//   dollCorrupt        the unique girl doll ca_doll has been burned in X1 or X2
//   dollSolved         the corrupted doll sat in the carousel seat (latched once)
//   powerRestored      the breaker restored main power (one-way for the run)
//   routeCommitted     0 none, 1 shared (crossed the MALL / FOOD COURT doors), 2 aquarium lift
//
//   dollSolved  powerRestored | Jewelry (C-J)  Aquarium lift (C-A)
//       0           0 / 1     |   locked          locked
//       1             0       |   open            open
//       1             1       |   open            locked
//
// Inputs (RunScriptCode): Blackout() DollCorrupted() Seat() Recover() Breaker() Commit(n) Report()
//============================================================================
blackoutTriggered <- false;
dollCorrupt <- false;
dollSolved <- false;
powerRestored <- false;
routeCommitted <- 0;
breakerArmed <- false;
jOpen <- false;
liftOpen <- false;

SEAT_MIN <- Vector(-36, -36, -12);      // around ca_seatPos: the seat pad plus a little slack
SEAT_MAX <- Vector(36, 36, 60);

function OnPostSpawn()
{
	printl("CA_READY doll=" + (Entities.FindByName(null, "ca_doll") != null)
		+ " seat=" + (Entities.FindByName(null, "ca_seatPos") != null));
}

function Blackout()
{
	if (blackoutTriggered) return;
	blackoutTriggered = true;
	if (powerRestored) return;              // breaker first: no later blackout
	EntFire("ca_relay_blackout", "Trigger", "", 0.0);
	printl("CA_BLACKOUT");
}

function DollCorrupted()
{
	if (dollCorrupt) return;
	dollCorrupt = true;
	EntFire("ca_relay_dollCorrupt", "Trigger", "", 0.0);
	printl("CA_DOLL_CORRUPT");
}

function InSeat(e)
{
	local s = Entities.FindByName(null, "ca_seatPos");
	if (e == null || s == null) return false;
	local d = e.GetOrigin() - s.GetOrigin();
	return d.x >= SEAT_MIN.x && d.x <= SEAT_MAX.x && d.y >= SEAT_MIN.y && d.y <= SEAT_MAX.y
		&& d.z >= SEAT_MIN.z && d.z <= SEAT_MAX.z;
}

function Seat()
{
	if (dollSolved) return;
	local doll = Entities.FindByName(null, "ca_doll");
	if (!InSeat(doll)) return;              // something else touched the seat
	if (!dollCorrupt)
	{
		EntFire("ca_relay_seatWrong", "Trigger", "", 0.0);   // stays removable
		printl("CA_SEAT_WRONG");
		return;
	}
	dollSolved = true;
	local s = Entities.FindByName(null, "ca_seatPos");
	doll.SetVelocity(Vector(0, 0, 0));
	doll.SetOrigin(s.GetOrigin());
	EntFire("ca_doll", "DisableMotion", "", 0.0);
	EntFire("ca_relay_solved", "Trigger", "", 0.0);
	printl("CA_SOLVED");
	UpdateExits();
}

function Recover()
{
	// lost & found: the doll goes back to its prize shelf, keeping its state; no duplicates
	if (dollSolved) return;
	local doll = Entities.FindByName(null, "ca_doll");
	local home = Entities.FindByName(null, "ca_dollHome");
	if (doll == null || home == null) return;
	doll.SetVelocity(Vector(0, 0, 0));
	doll.SetOrigin(home.GetOrigin());
	EntFire("ca_doll", "Wake", "", 0.0);
	printl("CA_RECOVER corrupt=" + dollCorrupt);
}

function Breaker()
{
	if (powerRestored)
	{
		EntFire("ca_text_powerDone", "Display", "", 0.0);
		return;
	}
	if (!breakerArmed)
	{
		breakerArmed = true;                 // first use only warns
		EntFire("ca_text_confirm", "Display", "", 0.0);
		return;
	}
	powerRestored = true;
	EntFire("ca_relay_power", "Trigger", "", 0.0);
	printl("CA_POWER");
	UpdateExits();
}

function UpdateExits()
{
	if (dollSolved && !jOpen)
	{
		jOpen = true;
		EntFire("ca_relay_openJ", "Trigger", "", 0.0);
	}
	if (dollSolved && !powerRestored && !liftOpen && routeCommitted == 0)
	{
		liftOpen = true;
		EntFire("ca_relay_openLift", "Trigger", "", 0.0);
	}
	if (powerRestored && liftOpen && routeCommitted == 0)
	{
		liftOpen = false;                    // the breaker is in the office: nobody is in the lift
		EntFire("ca_relay_closeLift", "Trigger", "", 0.0);
	}
}

function Commit(n)
{
	if (routeCommitted != 0) return;
	routeCommitted = n;
	printl("CA_COMMIT " + (n == 1 ? "shared" : "aquarium"));
}

function Report()
{
	printl("CA_STATE blackout=" + blackoutTriggered + " corrupt=" + dollCorrupt + " solved=" + dollSolved
		+ " power=" + powerRestored + " route=" + routeCommitted + " jopen=" + jOpen + " lift=" + liftOpen);
}
