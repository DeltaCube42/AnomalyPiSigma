//============================================================================
// Mall of PhiLambda - global progress tracker (logic_script "mall_progress").
//
// Records the committed store branch and the ending reached, and prints them so the
// automated tests (tools/ingame_test.py) and playtesters can read the run's state.
// Gameplay gating itself stays in map I/O (portals, logic_branch mall_securityCredential).
//
//   Branch(n)  1 = Children's Store (Kid route), 2 = Video Game Store (game route).
//              First call wins: the branch can never change afterwards.
//   Ending(n)  1 = Kid Store exclusive (Aquarium outfall -> altered entrance front doors)
//              2 = Shared Food Court
//              3 = Video Game Store exclusive (Theater fire escape)
//   Commit(n)  v1.2 FIX-05: a major-zone boundary latched (the map I/O closed its return portals).
//              n = boundary code (see COMMITS); idempotent; kept in saves as a bit mask.
//   Report()   prints PROG_STATE branch= ending= commits=
//============================================================================

branch <- 0;
ending <- 0;
ENDINGS <- ["none", "KID_STORE_EXCLUSIVE", "SHARED_FOOD_COURT", "GAME_STORE_EXCLUSIVE_THEATER"];
commits <- 0;
COMMITS <- ["none", "Z01_Z02", "Z02_Z03", "Z03_STORE", "Z03A_Z04", "Z04_Z05", "Z04_Z06", "Z03B_Z06",
            "Z05_Z01E", "Z06_Z07", "Z06_Z08", "Z08_Z09", "Z01E_FIELD", "Z07_FIELD", "Z09_FIELD"];

function OnPostSpawn()
{
	printl("PROG_READY");
}

function Branch(n)
{
	if (branch != 0) return;
	branch = n;
	printl("PROG_BRANCH " + (n == 1 ? "kids" : "games"));
}

function Ending(n)
{
	if (ending != 0) return;
	ending = n;
	printl("PROG_ENDING " + n + " " + ENDINGS[n] + " branch=" + branch);
}

function Commit(n)
{
	if ((commits & (1 << n)) != 0) return;
	commits = commits | (1 << n);
	printl("PROG_COMMIT " + n + " " + COMMITS[n]);
}

function Report()
{
	printl("PROG_STATE branch=" + branch + " ending=" + ending + " commits=" + commits);
}
