/*
*             Loose Functions   -    These are for individual parts
*/

// DEV
printl("Arcade Level Script was Loaded");
function changeSpeed(speed) {
    printl("Changing player speed to: " + speed.tostring());
    EntFire("player_speed", "ModifySpeed", speed.tostring(), 0);
}

// NOT DEV

function loopStairs(player) {
    // This grabs players velocity and position then changes them based on the target. Thus creating an infinate loop.
    if (player == null) {
        return;
    }

    local pos = player.GetOrigin();
    local v = player.GetVelocity();

    player.SetOrigin(pos + Vector(0, 128, -60));

    player.SetVelocity(v);
}

function change_spawn(target, entity){
    // changes the target into the entity from their corrdinates and angles
}

function flip_tetramino(target){
    //flips the tetra mino 90 degrees
}


// building Portal Maze
portalColors <- [
    "lime",
    "blue",
    "orange",
    "yellow",
    "purple",
    "cyan",
    "red"
];

// Open every portal
function OpenAllPortals()
{
    foreach (color in portalColors)
    {
        EntFire(color + "A", "Open", "", 0, null);
        EntFire(color + "B", "Open", "", 0, null);
    }
}

// Close every portal
function CloseAllPortals()
{
    foreach (color in portalColors)
    {
        EntFire(color + "A", "Close", "", 0, null);
        EntFire(color + "B", "Close", "", 0, null);
    }
}


/*
*     Flags and Variables
*/

active_M <- 0; // which Machine

key1 <- false; // player found key1 after climbing minos
key2 <- false; // player found key2 after decorrupting a block

s1Done <- false; // free flag
s2Done <- false; // free flag
A4 <- false; // player completed A4 -- MAY CUT

// Machine Color codes

codes <- [
    "47 47 47",    // Offline - Grays
    "0 255 0",     // Arcade 1 - Green
    "0 100 255",   // Arcade 2 - Blue
    "255 128 0"    // Arcade 3 - Orange
]

/*
*                Main Logic - Handles / Deals with Script Manager
*
*/

// Control room

function cycle() {

    active_M++;
    if (active_M > 3) {
        active_M = 1;
    }

    updatePower();
}

function updatePower() {
    // Close every portal pair.
    printl("Updating Arcade Power, Active Machine: " + active_M.tostring());
    for (local i = 1; i <= 3; i++) {
        EntFire("A" + i + "_linkA", "Close", "", 0);
        EntFire("A" + i + "_linkB", "Close", "", 0);
    }

    // Update the TV screen.
    EntFire("c_screen", "Color", codes[active_M], 0);

    // Open the selected arcade portal pair.
    if (active_M != 0) {
        EntFire("A" + active_M + "_linkA", "Open", "", 0.1);

        EntFire("A" + active_M + "_linkB", "Open", "", 0.1);
    }

    printl(format("Update complete, Arcade %d is on.", active_M));
}
