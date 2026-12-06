//============================================================================
// Mall of PhiLambda - Z07 descending escalator loop (SM02/SM03, spec v1.0 section 4 U02).
// Attached to the logic_script "el_script".
//
//   el_upper  threshold near the top of the ramp     el_lower  flat run at the bottom
//   A completed descent = crossing el_lower moving down (-y) after el_upper. Counted to a cap of 2,
//   once per pass (standing in a volume or save/load never re-counts: OnStartTouch + lastZone).
//   Once eligible, crossing el_upper moving UP (+y) reveals the bathroom door in the top opening
//   (loop closed, door opened 0.1 s later). Descending again hides it and restores the loop, so the
//   player may keep descending forever and reverse whenever they like. Early reversal does nothing.
//
// State lives in this scope (survives save/load). Inputs: Upper() Lower() Report()
//============================================================================
loops <- 0;
eligible <- false;
revealed <- false;
lastZone <- "U";

function OnPostSpawn()
{
	printl("EL_READY");
}

function PlayerVy()
{
	local p = GetPlayer();
	return (p == null) ? 0 : p.GetVelocity().y;
}

function Upper()
{
	if (PlayerVy() > 10 && eligible && !revealed)
	{
		revealed = true;
		EntFire("el_relay_reveal", "Trigger", "", 0.0);
		printl("EL_REVEAL");
	}
	lastZone = "U";
}

function Lower()
{
	if (lastZone == "U" && PlayerVy() < -10)
	{
		if (loops < 2) loops++;
		if (loops >= 2 && !eligible)
		{
			eligible = true;
			EntFire("el_clue", "Enable", "", 0.0);
			EntFire("el_clueArrow", "Enable", "", 0.0);
		}
		if (revealed)
		{
			revealed = false;
			EntFire("el_relay_hide", "Trigger", "", 0.0);
			printl("EL_HIDE");
		}
		printl("EL_DESCENT " + loops);
	}
	lastZone = "L";
}

function Report()
{
	printl("EL_STATE loops=" + loops + " eligible=" + eligible + " revealed=" + revealed + " last=" + lastZone);
}
