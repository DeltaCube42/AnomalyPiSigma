
DESTROY_DELAY <- 3.0;
pending <- {};

printl("Loaded new script for arcade");
function StartCountdown(block)
{
    if (block == null || !block.IsValid())
        return;

    pending[block] <- Time() + DESTROY_DELAY;
}

function CancelCountdown(block)
{
    if (block in pending)
        delete pending[block];
}

function CheckCountdowns()
{
    local expired = [];

    foreach (block, deadline in pending)
    {
        if (!block.IsValid())
        {
            expired.append(block);
            continue;
        }

        if (Time() >= deadline)
        {
            printl("Destroying block: " + block.GetName());
            EntFireByHandle(block, "Break", "",0.0, null, null);

            expired.append(block);
        }
    }

    foreach (block in expired)
    {
        delete pending[block];
    }
}
