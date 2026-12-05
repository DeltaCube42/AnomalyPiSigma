//============================================================================
// Mall of PhiLambda - recording L (Carnival security office, zone 04).
// Attached to a logic_script named <prefix>recScript (e.g. ca_recScript).
// Entities: <prefix>recorder (prop), <prefix>recorderHome (info_target).
// Inputs:  Corrupted()  Recover() (lost & found: back on the desk, state kept)  Report()
//============================================================================
prefix <- "";
corrupted <- false;

function OnPostSpawn()
{
	local n = self.GetName();
	prefix = n.slice(0, n.len() - 9);            // strip "recScript"
	printl("REC_READY " + prefix + " recorder=" + (Entities.FindByName(null, prefix + "recorder") != null));
}

function Corrupted()
{
	if (corrupted) return;
	corrupted = true;
	printl("REC_CORRUPT " + prefix);
}

function Recover()
{
	local it = Entities.FindByName(null, prefix + "recorder");
	local home = Entities.FindByName(null, prefix + "recorderHome");
	if (it == null || home == null) return;
	it.SetVelocity(Vector(0, 0, 0));
	it.SetOrigin(home.GetOrigin());
	EntFire(prefix + "recorder", "Wake", "", 0.0);
}

function Report()
{
	printl("REC_STATE " + prefix + " corrupted=" + corrupted);
}
