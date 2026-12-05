//============================================================================
// Mall of PhiLambda - Z07 Grand Food Court "The Last Broadcast" (shared ending).
// Spec: docs/active/Z07_Food_Court/ (v1.0 section 5 state contract, addendum v1.1 section 4).
// Attached to the logic_script "fc_script".
//
// State (script scope, so it survives save/load; entity states - portals, gate, lamps - persist on
// their own, so nothing is re-applied or replayed on load):
//   radioFound       first pickup of fc_radio in the hidden playroom R (latched once)
//                    -> the yellow slide swaps FC04 (loop) for FC05 (green bubble)
//   radioCorrupt     fc_radio burned by the PRETZELS field X-FC (latched once, after radioFound)
//   foodCourtSolved  the corrupted radio set down on the PA dock (latched once)
//                    -> the final tube gate opens for good, the field ending trigger is enabled
//   broadcastPlayed  the one-shot broadcast has played
//   Ending 2 itself latches in mall_progress (fires once, on crossing the field trigger).
//
//   radioFound radioCorrupt solved | slide  dock               final tube
//       0          0          0    | FC04   no solve           closed
//       1          0          0    | FC05   reject (removable) closed
//       1          1          0    | FC05   accept             closed
//       1          1          1    | FC05   latched            open; Ending 2 on crossing
//
// Inputs (RunScriptCode): Pickup() Corrupted() Dock() Recover() Report()
//============================================================================
radioFound <- false;
radioCorrupt <- false;
foodCourtSolved <- false;
broadcastPlayed <- false;

DOCK_MIN <- Vector(-40, -40, -16);      // around fc_dockPos (the pad top), with a little slack
DOCK_MAX <- Vector(40, 40, 56);

function OnPostSpawn()
{
	printl("FC_READY radio=" + (Entities.FindByName(null, "fc_radio") != null)
		+ " dock=" + (Entities.FindByName(null, "fc_dockPos") != null));
}

function Radio()
{
	return Entities.FindByName(null, "fc_radio");
}

function InDock(e)
{
	local s = Entities.FindByName(null, "fc_dockPos");
	if (e == null || s == null) return false;
	local d = e.GetOrigin() - s.GetOrigin();
	return d.x >= DOCK_MIN.x && d.x <= DOCK_MAX.x && d.y >= DOCK_MIN.y && d.y <= DOCK_MAX.y
		&& d.z >= DOCK_MIN.z && d.z <= DOCK_MAX.z;
}

function Pickup()
{
	if (radioFound) return;                 // repeated pickups are idempotent
	radioFound = true;
	EntFire("fc_relay_found", "Trigger", "", 0.0);
	printl("FC_FOUND");
}

function Corrupted()
{
	if (radioCorrupt) return;
	if (!radioFound) return;                // cannot happen (the radio starts in R), but never out of order
	radioCorrupt = true;
	EntFire("fc_relay_corrupt", "Trigger", "", 0.0);
	printl("FC_CORRUPT");
}

function Dock()
{
	// called 0.8 s after the player drops / throws the radio or another prop
	if (foodCourtSolved) return;
	local radio = Radio();
	if (!InDock(radio))
	{
		// something else set down on the pad?
		local s = Entities.FindByName(null, "fc_dockPos");
		if (s == null) return;
		local e = null;
		while ((e = Entities.FindInSphere(e, s.GetOrigin(), 56)) != null)
		{
			local c = e.GetClassname();
			if (e != radio && (c == "prop_physics" || c == "prop_physics_override"))
			{
				EntFire("fc_relay_wrong", "Trigger", "", 0.0);
				printl("FC_DOCK_WRONG");
				return;
			}
		}
		return;
	}
	if (!radioCorrupt)
	{
		EntFire("fc_relay_reject", "Trigger", "", 0.0);   // stays removable
		printl("FC_DOCK_REJECT normal");
		return;
	}
	foodCourtSolved = true;
	local s = Entities.FindByName(null, "fc_dockPos");
	radio.SetVelocity(Vector(0, 0, 0));
	radio.SetOrigin(s.GetOrigin());
	EntFire("fc_radio", "DisableMotion", "", 0.0);
	if (!broadcastPlayed)
	{
		broadcastPlayed = true;
		EntFire("fc_relay_solved", "Trigger", "", 0.0);
	}
	printl("FC_SOLVED");
}

function Recover()
{
	// equipment returns: one radio, never duplicated; keeps radioFound and its corruption state
	if (foodCourtSolved || !radioFound) { printl("FC_RECOVER_NONE"); return; }
	local radio = Radio();
	local home = Entities.FindByName(null, "fc_radioReturn");
	if (radio == null || home == null) return;
	if ((radio.GetOrigin() - GetPlayer().EyePosition()).Length() < 120)
	{
		EntFire("fc_relay_recoverSkip", "Trigger", "", 0.0);   // already in hand / at the player's feet
		printl("FC_RECOVER_SKIP");
		return;
	}
	radio.SetVelocity(Vector(0, 0, 0));
	radio.SetOrigin(home.GetOrigin());
	EntFire("fc_radio", "Wake", "", 0.0);
	printl("FC_RECOVER corrupt=" + radioCorrupt);
}

function Report()
{
	printl("FC_STATE found=" + radioFound + " corrupt=" + radioCorrupt + " solved=" + foodCourtSolved
		+ " broadcast=" + broadcastPlayed);
}
