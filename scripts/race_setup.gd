class_name RaceSetup
extends RefCounted
## What the next race should be, chosen on the main menu.

## "time_trial" (just you and your ghost) or "race" (you against AI racers).
static var mode := "time_trial"
## How many AI racers in a race (up to the number in RaceManager.BOTS).
## (Dec 7, Rauel Q1: 8 racers in Arcade, so 7; the 2 past the old six are
## fodder, see GrandPrix.FODDER.)
const DEFAULT_OPPONENTS := 7
static var opponents := DEFAULT_OPPONENTS
## (Dec 7, Rauel Q21-Q38) Mirror Mode, as picked on the track or cup select
## (MirrorView decides whether a race really is mirrored).
static var mirror := false
