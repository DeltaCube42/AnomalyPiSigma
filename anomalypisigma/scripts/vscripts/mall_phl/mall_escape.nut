//============================================================================
// Mall of PhiLambda - "Mall Escape" trilogy demo kiosk (Video Game Store, zone 03B)
//
// Design: Art Direction & Asset Register v1.0, section 4 (03B - Mall Escape trilogy).
// Attached to a logic_script named  <prefix>script  (e.g. gs_mg_script).
// Map entities used (all <prefix>...):
//   avatar                     func_brush moved over the board (built on cell 0,0)
//   b1_walls b1_marks b1_hints func_brush layers of board n (b2_, b3_ likewise)
//   b1_wallsC (b2_, b3_)       corrupted-palette (magenta) walls of board n
//   bgC uiC                    corrupted-palette screen background and bezel
//   b3_kOn b3_xOn              cartridge III switch / relinked-doorway indicators
//   b3_kSealed                 cartridge III switch shown SEALED until II is complete
//   lamp1 lamp2 lamp3          per-cartridge "complete" lamps (func_brush)
//   cart1 cart2 cart3          cartridge props; cartShelf1..3 info_targets (lost & found)
//   relay_load relay_solved1..3 relay_switch relay_missing relay_tp  logic_relays
//   relay_damaged              credential damaged on leaving the store (II+III corrupt)
//   relay_cartCorrupt          corruption sting when cartridge II or III corrupts
//   pinkLight                  on while a corrupted cartridge is loaded
//   snd_move snd_bump snd_reset  one-shots
//
// Inputs from the map (RunScriptCode):
//   Move(dx,dy)  Reset()  Dock(n)  CartCorrupted(n)  Recover()  KeycardTaken()
//   Commit()     (G01 crossing: final corruption states are committed on leaving)
//   Report()     prints MG_STATE ... (used by tools/ingame_test.py)
//   DebugPlace(x,y)  TEST HOOK ONLY (tools/ingame_test.py gateway audit): puts the avatar on a
//                    floor cell without any event; no map entity calls it.
//
// Cells:  # wall   . floor   * landmark (floor)   S start   G goal (exit)
//         K switch (III: works only once II is complete, otherwise "missing connection")
//         x doorway: -> y (repeating room D) while the switch is off, -> z (room E) when on
//         y z  return to x
//         lowercase letter with a twin  = two-way gateway pair
//         uppercase letter (not S G K)  = one-way gateway to the first (row-major) cell of its
//                                         lowercase pair
// Every marked cell except S G K * teleports: there are no inert gateway tiles (spec v1.1).
// Teleports happen only when ENTERING a cell by a move (never on arrival), so one move makes
// at most one transition and the avatar can always step off the arrival cell.
// Palette: a corrupted cartridge shows the whole board magenta (walls, screen, bezel) with the
// pair hints; a normal cartridge shows the clean green-on-black board.
// Boards MUST stay identical to mall_branch.BOARDS (validate_layout.py checks them,
// replays the documented solutions and proves III is unreachable before II).
//============================================================================

BOARDS <- [
	[	"#############",
		"#S..#.....#.#",
		"#.#.#.###.#.#",
		"#.#...#...#.#",
		"#.#####.###.#",
		"#.....#.....#",
		"#####.#.###.#",
		"#.....#...#G#",
		"#############" ],
	[	"#############",
		"#S..#..c#c..#",
		"#.#.#.#.#.#.#",
		"#.#a#.#.#.#G#",
		"#...#...#####",
		"##.##.#.#b#d#",
		"#b..#.#.#e#.#",
		"#.#e#a.d#####",
		"#############" ],
	[	"#############",
		"#...#..j#..j#",
		"#S.......K..#",
		"#..h#.x.#...#",
		"#############",
		"#y..#z.H#f..#",
		"#.#.#...#.#.#",
		"#whw#J*f#*.G#",
		"#############" ]
];
TILE <- 12;            // HU per cell; board +x = world +x, board +y = world -z

prefix <- "";
avatar <- null;
avatarBase <- null;    // avatar origin at spawn = centre of cell (0,0)

loaded <- 0;           // 0 = no cartridge, 1..3
ax <- 0; ay <- 0;
moves <- 0;
switchOn <- false;     // III switch (latched)
solved <- [false, false, false];
cartCorrupt <- [false, false, false];
hasCard <- false;
committed <- false;
damaged <- false;

function Board() { return BOARDS[loaded - 1]; }

function Cell(x, y)
{
	local b = Board();
	if (y < 0 || y >= b.len() || x < 0 || x >= b[y].len()) return '#';
	return b[y][x];
}

function Find(ch)
{
	local b = Board();
	for (local y = 0; y < b.len(); y++)
		for (local x = 0; x < b[y].len(); x++)
			if (b[y][x] == ch) return [x, y];
	return null;
}

function Fire(suffix, input)
{
	EntFire(prefix + suffix, input, "", 0.0);
}

function PlaceAvatar()
{
	if (avatar == null) return;
	avatar.SetOrigin(avatarBase + Vector(ax * TILE, 0, -ay * TILE));
}

function OnPostSpawn()
{
	local n = self.GetName();
	prefix = n.slice(0, n.len() - 6);           // strip "script"
	avatar = Entities.FindByName(null, prefix + "avatar");
	if (avatar != null) avatarBase = avatar.GetOrigin();
	printl("MG_READY " + prefix + " avatar=" + (avatar != null) + " boards=" + BOARDS.len());
}

// where entering cell c at (x,y) teleports to, or null
function Destination(c, x, y)
{
	if (c == 'x') return Find(switchOn ? 'z' : 'y');
	if ((c == 'y' || c == 'z') && Find('x') != null) return Find('x');
	if (c >= 'a' && c <= 'z')
	{
		local b = Board();
		for (local yy = 0; yy < b.len(); yy++)
			for (local xx = 0; xx < b[yy].len(); xx++)
				if (b[yy][xx] == c && (xx != x || yy != y)) return [xx, yy];
		return null;                             // unpaired lowercase: rejected by validate_layout.py
	}
	if (c >= 'A' && c <= 'Z' && c != 'S' && c != 'G' && c != 'K') return Find(c + 32);
	return null;
}

function Move(dx, dy)
{
	if (loaded == 0) { Fire("snd_bump", "PlaySound"); return; }
	local nx = ax + dx, ny = ay + dy;
	local c = Cell(nx, ny);
	if (c == '#') { Fire("snd_bump", "PlaySound"); return; }
	ax = nx; ay = ny; moves++;
	Fire("snd_move", "PlaySound");
	if (c == 'K' && loaded == 3)
	{
		if (solved[1])
		{
			if (!switchOn) { switchOn = true; Fire("relay_switch", "Trigger"); }
		}
		else Fire("relay_missing", "Trigger");   // III before II: clear missing-connection feedback
	}
	local d = Destination(c, ax, ay);
	if (d != null) { ax = d[0]; ay = d[1]; Fire("relay_tp", "Trigger"); }
	PlaceAvatar();
	if (Cell(ax, ay) == 'G' && !solved[loaded - 1])
	{
		solved[loaded - 1] = true;               // persistent per cartridge, independent of skin
		Fire("relay_solved" + loaded, "Trigger");
		ShowLayers();                            // II solved: III's switch is no longer sealed
	}
}

// TEST HOOK ONLY (gateway audit in tools/ingame_test.py): avatar onto a floor cell, no events
function DebugPlace(x, y)
{
	if (loaded == 0 || Cell(x, y) == '#') return;
	ax = x; ay = y;
	PlaceAvatar();
}

function Reset()
{
	if (loaded == 0) return;
	local s = Find('S');
	ax = s[0]; ay = s[1];
	PlaceAvatar();
	Fire("snd_reset", "PlaySound");               // never erases earned progress
}

function Corrupted() { return loaded > 0 && cartCorrupt[loaded - 1]; }
function Sealed() { return loaded == 3 && !solved[1]; }

function ShowLayers()
{
	local bad = Corrupted();
	for (local n = 1; n <= 3; n++)
	{
		local mine = n == loaded;
		Fire("b" + n + "_walls", (mine && !bad) ? "Enable" : "Disable");
		Fire("b" + n + "_wallsC", (mine && bad) ? "Enable" : "Disable");
		Fire("b" + n + "_marks", mine ? "Enable" : "Disable");
		Fire("b" + n + "_hints", (mine && bad) ? "Enable" : "Disable");
	}
	Fire("bgC", bad ? "Enable" : "Disable");
	Fire("uiC", bad ? "Enable" : "Disable");
	Fire("b3_kSealed", Sealed() ? "Enable" : "Disable");
	Fire("b3_kOn", (loaded == 3 && switchOn) ? "Enable" : "Disable");
	Fire("b3_xOn", (loaded == 3 && switchOn) ? "Enable" : "Disable");
	Fire("avatar", loaded > 0 ? "Enable" : "Disable");
	Fire("pinkLight", (loaded > 0 && cartCorrupt[loaded - 1]) ? "TurnOn" : "TurnOff");
}

function Dock(n)
{
	loaded = n;
	ShowLayers();
	Reset();
	Fire("relay_load", "Trigger");
}

function CartCorrupted(n)
{
	if (n == 1 || cartCorrupt[n - 1]) return;    // cartridge I stays ordinary
	cartCorrupt[n - 1] = true;
	EntFire(prefix + "cart" + n, "Skin", "" + (2 * (n - 1) + 1), 0.0);
	Fire("relay_cartCorrupt", "Trigger");
	if (loaded == n) ShowLayers();
}

// lost & found: every cartridge back on its shelf, keeping its state
function Recover()
{
	for (local n = 1; n <= 3; n++)
	{
		local cart = Entities.FindByName(null, prefix + "cart" + n);
		local shelf = Entities.FindByName(null, prefix + "cartShelf" + n);
		if (cart == null || shelf == null) continue;
		cart.SetVelocity(Vector(0, 0, 0));
		cart.SetOrigin(shelf.GetOrigin());
		EntFire(prefix + "cart" + n, "Wake", "", 0.0);
	}
}

function UpdateCredential()
{
	EntFire("mall_securityCredential", "SetValue", (hasCard && !damaged) ? "1" : "0", 0.0);
}

function KeycardTaken()
{
	hasCard = true;
	UpdateCredential();
}

// G01 crossing: the cartridge states are final from here on
function Commit()
{
	if (committed) return;
	committed = true;
	damaged = cartCorrupt[1] && cartCorrupt[2];
	UpdateCredential();
	if (damaged) Fire("relay_damaged", "Trigger");
	printl("MG_COMMIT " + prefix + " damaged=" + damaged + " card=" + hasCard);
}

function B(a) { return (a[0] ? "1" : "0") + (a[1] ? "1" : "0") + (a[2] ? "1" : "0"); }

function Report()
{
	printl("MG_STATE " + prefix + " loaded=" + loaded + " pos=" + ax + "," + ay + " switch=" + switchOn +
	       " solved=" + B(solved) + " corrupt=" + B(cartCorrupt) + " card=" + hasCard +
	       " committed=" + committed + " damaged=" + damaged + " moves=" + moves +
	       " palette=" + (Corrupted() ? "corrupt" : "normal") + " sealed=" + Sealed());
}
