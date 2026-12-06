//============================================================================
// Mall of PhiLambda - Z09 Theater / The Last Screening (spec v1.0 section 5, T03).
// Attached to the logic_script "th_script".
//
//   circuits   Breaker(13) THEATER 1-3   Breaker(45) THEATER 4-5 (= projectionPowered4)   Breaker(99) LOBBY AUX
//              reversible until the correct projector runs; then TH 4-5 stays on (theaterSolved)
//   stations   Station(n), n = 1..4 (5 is boarded): no power -> NO POWER; powered wrong room -> a
//              brief flicker in that scenic chamber, no progress; powered 4 -> Solve()
//   Solve()    latches theaterSolved: beam, lens, screen light, under-screen passage, ending trigger;
//              the impact (shake + sting toward the barricade) plays once (impactPlayed).
// The lobby keeps its own lights whatever the breaker does. State lives in this scope (save/load).
// Inputs: Breaker(c) Station(n) Report()
//============================================================================
circ13 <- false;
projectionPowered4 <- false;
lobbyAux <- true;
theaterSolved <- false;
impactPlayed <- false;

function OnPostSpawn()
{
	printl("TH_READY beam=" + (Entities.FindByName(null, "th_beam") != null));
}

function Lamp(name, on)
{
	EntFire(name, on ? "Enable" : "Disable", "", 0.0);
}

function Breaker(c)
{
	EntFire("th_snd_breaker", "PlaySound", "", 0.0);
	if (c == 13)
	{
		circ13 = !circ13;
		Lamp("th_breakerLamp13", circ13);
		for (local n = 1; n <= 3; n++) Lamp("th_standby" + n, circ13);
	}
	else if (c == 45)
	{
		if (theaterSolved) { printl("TH_BREAKER_LOCKED"); return; }   // the film keeps its power
		projectionPowered4 = !projectionPowered4;
		Lamp("th_breakerLamp45", projectionPowered4);
		Lamp("th_standby4", projectionPowered4);
		EntFire("th_snd_hum", projectionPowered4 ? "PlaySound" : "StopSound", "", 0.0);
	}
	else
	{
		lobbyAux = !lobbyAux;                // labelled, harmless: the lobby is on its own supply
		Lamp("th_breakerLamp99", lobbyAux);
	}
	printl("TH_BREAKER " + c + " c13=" + circ13 + " c45=" + projectionPowered4);
}

function Station(n)
{
	local powered = (n == 4) ? projectionPowered4 : circ13;
	if (!powered)
	{
		EntFire("th_snd_noPower", "PlaySound", "", 0.0);
		EntFire("th_text_noPower", "Display", "", 0.0);
		printl("TH_NOPOWER " + n);
		return;
	}
	if (n != 4)
	{
		EntFire("th_snd_wrong", "PlaySound", "", 0.0);
		EntFire("th_text_wrong", "Display", "", 0.0);
		EntFire("th_flicker" + n, "TurnOn", "", 0.0);
		EntFire("th_flicker" + n, "TurnOff", "", 1.5);
		printl("TH_WRONG " + n);
		return;
	}
	if (theaterSolved) return;
	theaterSolved = true;
	EntFire("th_relay_solved", "Trigger", "", 0.0);
	if (!impactPlayed)
	{
		impactPlayed = true;
		EntFire("th_relay_impact", "Trigger", "", 0.0);
	}
	printl("TH_SOLVED");
}

function Report()
{
	printl("TH_STATE c13=" + circ13 + " c45=" + projectionPowered4 + " lobby=" + lobbyAux
		+ " solved=" + theaterSolved + " impact=" + impactPlayed);
}
