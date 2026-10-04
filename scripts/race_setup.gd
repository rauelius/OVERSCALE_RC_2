class_name RaceSetup
extends RefCounted
## What the next race should be, chosen on the main menu.

## "time_trial" (just you and your ghost) or "race" (you against AI racers).
static var mode := "time_trial"
## How many AI racers in a race (up to the number in RaceManager.BOTS).
static var opponents := 5
