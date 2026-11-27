# Overscale RC (was Pocket Racing)

Arcade RC-car racing in Godot 4.7. Current build: **M7: drivers and cars.**
Pick one of **12 drivers** and one of their cars (24 roster cars plus the four
classics), then race the other eleven drivers or run time trials on 25 tracks:
the three originals plus 22 from the Connecticut track bible (parts 1-3).
Weapons, drafting, car sounds, ambience, and the trick test arena. Menus work
fully on a controller.

## Open it
1. Get the project from GitHub, once, in a terminal:
   `git clone https://github.com/rauelius/pocket-racing`
   (later, `git pull` inside that folder picks up every update).
2. Open Godot → **Import** → pick `project.godot` → **Import & Edit**.
3. Press **F5** to play. The game starts at the main menu.

## Controls
| Action | Keyboard | Controller |
|---|---|---|
| Drive / brake / reverse | W / S (or arrows) | Right / left trigger |
| Steer (and balance on rails) | A / D (or arrows) | Left stick |
| Drift (fills boost) | Shift | Either bumper |
| Boost | E or Ctrl | X |
| Use item (races) | F or Q | B |
| Jump; press again in the air and hold to **hover** (uses boost; with no boost it's a plain wobbly jump) | Space | A |
| **Slam** (tap drift in the air): straight down, or steer at a nearby wall to slam onto it and **wall ride** | Shift in the air | Bumper in the air |
| **Fire an item backward** (hold while using it) | K | Left stick down |
| Flip in the air (front / back) | I / K | Left stick up / down |
| **Drop your item** (throw it away to make room for the next box) | X | Y |
| **Look behind** (hold) | C | Right stick click (R3) |
| **Look around** (springs back when you let go) | J / L | Right stick |
| Reset to last checkpoint | Pause menu → **Reset to checkpoint** | Pause menu |
| Pause | Esc or P | Start |
| Menus: move / select / back | Arrows, Enter, Esc | D-pad or stick, A, B |

Off the road for too long (about 2½ seconds on the ground, 6 in the air, a
few metres past the edge) and you're put back at the last checkpoint
automatically; grinding, wall riding, cannons and set pieces don't count.

## On screen
- **Item slot** (top middle): the item you're holding, with a slot-machine
  roll when you pick one up and the use / drop buttons underneath.
- **Mini-map** (bottom right, in place of the speedometer): the roads from
  above, a dot for every car and an arrow for you.
- **Speed lines** and a little camera shake while you're boosting (bigger
  kick when it starts).

## Driving feel
- **Drift**: snappier steering and the tail swings out quicker. Hold a drift
  for half a second or more and let go for a **drift kick** (a short burst of
  speed, three tiers the longer you held it: the HUD says which).
- **In the air** the car flies a bit like a plane: pull the nose up and it
  climbs and floats a little, push it down and it dives, steer and it banks.
- **The camera** sees through anything that gets between it and your car
  (walls fade out) and only pulls in for the road itself.

## Menus
From Rauel's concept screens (`scripts/ui/`, shared look in `scripts/ui/pr_ui.gd`).

- **Main menu**: Race, Time Trial, Garage, Records, Test Arena, Settings,
  Quit. Your car turns in the garage behind; along the bottom, the **Next up**
  track and your **Current driver** (portrait, car, archetype, stats).
  **X** goes to the garage.
- **Race / Time Trial** go **driver → car → track**:
  1. **Character select**: the twelve drivers. The highlighted one shows
     big, with their archetype, skill level, Control / Drift / Boost /
     Speed and a line about them, and their cars along the bottom (**Car
     access**: their five, then the four classics). **A** moves down to the
     cars, **A** again picks that car; **B** goes back up.
  2. **Track select** (below).
- **Garage**: browse your driver's cars on the carousel, **A** to take one,
  **X** to change its paint (twelve colours or the factory paint). Your pick
  and paint are remembered.
- **Records**: best lap and best total on every track (time trials save
  them; races don't).
- **Results**: the winner's victory pose next to the standings.

## Track select
A card for every track (thumbnail, name, stars) on the left; the selected
track fills the screen behind, with its place, laps, song, a line about it
and your best times. **LB / RB** (or Tab) switch between race and time
trial, **A / Enter** starts, **B / Esc** goes back to the driver select. It remembers the last track you picked; "Track select" on the pause and
finish menus brings you back here. The list lives in
`scripts/track_catalog.gd` (a track whose scene doesn't exist yet shows as
"coming soon").

## Settings
Main menu or pause menu → **Settings**: volume sliders (master, music, sound
effects, ambience) and button mapping for every control, keyboard and
controller separately. Saved in `user://settings.cfg`; **Reset controls**
puts the defaults back.

## Tricks and effects
- **Flips**: in the air, push the left stick up (front flip) or down (back
  flip). Land it upright for **+25 boost** per full flip; let go and the car
  rights itself before it lands. Too low to finish? You still land on your wheels.
- **Drift sparks** fly from the rear wheels while you drift. They turn
  **blue when your boost meter is full**, so you know to use it.
- **Boost flame** comes out the back whenever you're boosting: a steady jet
  from the exhaust with a flickering tip.
- **Hover**: second jump press in the air, hold it. Burns 30 boost a second
  and keeps you up (rising gently). Little jets show under the car.
- **Slam / wall ride**: tap drift in the air to slam down. Steering toward a
  wall within ~7 units when you tap it slams you onto the wall: any wall holds
  you for 4 seconds (purple ones for good) while you keep your speed up.
- **Drafting**: tuck in close behind another car (nearly straight behind,
  within ~16 units) and the air gets easier: more top speed, and the boost
  meter slowly fills. The HUD shows **DRAFT**. Pull out to slingshot past.
  Tune in `scripts/car.gd` → *Drafting*.

## Track 2: Dirt Stadium
An indoor RC dirt track at night (from Rauel's concept doc, on a layout of
our own): the road folds back and forth through one arena ringed by
grandstands and floodlights.

1. Start on the south wall: **four rollers**, then a **big tabletop hill**.
2. Up the west wall with a little kink, a U-turn, and a road running **right
   beside** the one you just drove, the other way (dirt berms between).
3. **Two big hills** on a broad bend, then the **mogul field**: a wide stretch
   scattered with bumps. The left edge is smoother; the middle is busy.
4. A tight U-turn, a **three-hill rhythm** section, and a hairpin onto the
5. **long central straight**: six whoops (or jump onto the **grind rail** along
   the left barrier and skip them), then a dip.
6. Round the east and north walls to a ramp aimed straight at the central
   straight: the **crossover jump**. Hit the boost pads on the ramp (or
   boost) to clear it; come up short and you drop onto the central straight
   and have to go round again.
7. Land on the deck, an S-bend, and the U-turn onto the start straight.

The road is dirt (gravel sounds). Built by `tools/build_stadium.gd`
(`godot --headless --path . --script res://tools/build_stadium.gd`); it also
prints checks: road length, closest passes between stretches, and whether the
jump clears at 32 / 40 / 48 speed.

## Track 3: Hubbard Park
Meriden, CT, from Rauel's design doc (`design/hubbard-park-track-design.md`
in the project). One long journey per lap, 3 laps, about 75 seconds a lap:

1. **Park entrance**: a wide start past **Moar's Ice Cream**, the **Tony's
   Lunar Pizza** corner, lampposts, benches and picnic tables (knock them flying).
2. **Daffodil festival**: a fast left-right-left through drifts of daffodils,
   tents, the stage, the **NEWS 18 · LIVE** booth and football practice (a
   ball sometimes bounces across the road).
3. **Cracked asphalt → dirt → gravel**: the **boulder climb** up the mountain
   in switchbacks. Rocks rumble before they come down; small ones make you
   slip, big ones spin you out, and the biggest can sit on the road for a bit.
   More of them each lap.
4. **Three rope bridges**: the first shakes, the second has weak planks that
   drop out just after you cross (they grow back), and from **lap 2 the third
   bridge collapses** in the middle: the planks before the hole tilt into a
   ramp, so keep your speed and jump it. Fall in and you go back to the last
   checkpoint.
5. **Volcano country**: **steam vents** hiss and then blast you upward, and
   the **volcano** lobs lava bombs at the road. A glowing ring and a growing
   shadow show where each one lands. It gets angrier each lap.
6. **Castle Craig**: the stone plaza, in through the door and up the **spiral
   ramp inside the tower** (echoes inside), out through the wall onto the
   launcher, and the **summit launch**: a 4½-second flight across the park to
   the island. There's a boost ring at the top of the arc.
7. **The island**: a tight grass trail with a hairpin, a narrow tree gap and a
   rocky chicane. Little **snakes** slither across (run one over and you slip).
   The fallen log is a grind shortcut; the music goes muffled out here.
8. **Return launch**: a low, fast shot back across the lake, landing above
   the park for the **downhill sprint** home.

Built by `tools/build_park.gd`. It prints the road length, the closest passes,
both launcher arcs and the height at each landmark. Song: "No Brakes, Basic".

## The Connecticut tracks
22 tracks from Rauel's **Track Design Bible** (part 1 is saved in the project
as `design/connecticut-track-bible.md`, parts 2 and 3 as
`design/connecticut-track-bible-part-2.md` / `-part-3.md`), each with its own
song by Rauel Crespo.
Built by the `tools/build_*.gd` scripts on the shared track kit
(`tools/track_kit.gd`). Race times are from the automated test (3 laps,
autopilot vs. five AI racers).

| Track | Song | What it's about | Race |
|---|---|---|---|
| **Cheshire Cliffs** (Cheshire) | "Broken Like We're Human" | Suburbs, the orchard and farm stand, the canal trail bridge, a five-leg climb with three rope bridges over a ravine, cliff roads with real drops, the quarry with a shortcut behind the waterfall, back through town. | ~4:00 |
| **Elm City Spiral** (New Haven) | "Just Smile for the Heathens" | **Point to point** (one run, no laps): harbor and the blue bridge, downtown, the Green, the food district, campus, up an atrium spiral and a parking helix to the rooftops, then the long descent. | ~1:50 |
| **Meriden Square** (Meriden) | "Beautiful Trade" | Indoors: the parking lot, the department store, the concourse (electronics shortcut), center court with the fountain ramp, the food court, the escalators (slow steel steps), the upper level and the service spiral down to the loading dock. | ~3:10 |
| **Meriden City Hall** (Meriden) | "Flower in the Wrong Garden" | Brick plaza, slick marble lobby, a ramp round the inside of the hollow clock tower (or the **catwalk** straight across the void), the roof, a glass connector into the carpeted library, the alley, through the donut shop, the cemetery. | ~1:50 |
| **Hammonasset Beach** (Madison) | "Aquarium Hell" | The surface track: **wet sand by the water is fast, dry sand is slow** (the line is drawn on the beach), the salt marsh on plank bridges, the Meigs Point boulder slalom, the boardwalk with a **drop to the beach** shortcut, the campground, Route 1's clam shack and ice-cream cone, the entrance-road sprint. | ~4:30 |
| **Gillette Castle** (East Haddam) | "Sanctuary Closed" | River Road with the ferry, three switchbacks over the estate railway, the castle reveal, the **Grand Hall's swinging hammers and fire arm**, a tight tower spiral, the rooftop terrace, the glass conservatory (more fire), the **dark railway tunnel** with a wet drainage shortcut, the cliff descent. | ~4:15 |
| **Dudleytown** (Cornwall) | "Bury the Bright One" | Fog and canopy: the forest road between stone walls, village foundations and cellar holes, the well, the marsh boardwalk (or down through the **mud**), the manor ruins (**falling beams**, a swinging timber, round the hearth), the cellar (dry ramp, or the **flooded tunnel**), the graveyard. A black dog watches. | ~3:30 |
| **Jester's Courtyard 2001** (Meriden) | "Where Is My Head" | The abandoned family fun centre: the arcade, the ball-pit room, then the **giant pinball machine** (tilted playfield, flippers that launch you, bumpers, rolling balls), the animatronic stage, back through the arcade. | ~2:00 |
| **Falcon Field** (Meriden) | "Paper Lies" | The runway launch onto a flying drone, rotor wash and crosswinds, suspended connectors, through a moving **airliner's cabin**, out of its tail, onto the racing and medical drones, the hangar roof. | ~4:00 |
| **I-84 Waterbury** | "Tricks Are for Kids" | The elevated interstate with patterned traffic, Exit 21 into the tight downtown grid, the burning mall (fire jets, a hot route through a store), up the garage to the roof and back onto I-84. | ~3:10 |
| **Jeremy Swamp Road** (Southbury) | "Daemons" | Flooded road, mud, rope and pontoon bridges that bob and tilt, the old mill, swamp crossings. | ~2:30 |
| **Foxwood Casino** (Mashantucket) | "Sparks for Stars" | The resort approach, the slots floor, the **roulette wheel**, falling chips, bingo hall, up the hotel atrium spiral, the rooftop, down through the garage. | ~3:40 |
| **Mystic Aquarium** (Mystic) | "Upgraded Kicks" | Through the tanks and tunnels, the sea-lion arena, the riverwalk, the **drawbridge** (it rises: ramp it), the **whale breach**, the lighthouse rocks. | ~2:30 |
| **Wadsworth Museum of Art** (Hartford) | "Read Past Commas" | The Grand Hall, the European wing's rolling partitions, the sculpture court, the modern wing and mirror room, then an old door that opens onto **the void**: a ribbon road through stars, planets, gravity wells and asteroids, and back out through the bright opening. | ~4:00 |
| **67 Berlin Turnpike** (Berlin) | "You Gotta Believe" | The beginner speed course: the commercial strip (learn to draft), light traffic, the shopping-centre loop round the supermarket's dancing characters, the big boxes, the **cloverleaf** (the one braking test), the long return, the jughandle. | ~3:55 |
| **Zen Leaf Shop** (Meriden) | "Small Things & Hard Lessons" | The tidy store, the tiny waiting room, the retail floor where the leaves keep growing, **giant springy leaves** you launch between (fall off and the floor below carries on), the glowing cave, the **rippling product room** (the road never moves), the very normal hallway. | ~2:45 |
| **Meriden-Wallingford Hospital** (Meriden) | "They Didn't Come With Me" | The ER (ceiling beams that warn, then drop), the wards and the sagging corridor, the dark operating wing, the flooded basement (steam), a spiral up the gutted service core, the roof (round the hole or jump it), four flights of fire escape. Damage grows each lap. | ~4:00 |
| **Powder Ridge** (Middlefield) | "Want You Toxic" | The barrel fires you to the summit, then downhill: the snow tunnel, the **half-pipe**, the terrain park (kicker, rail), groomed trails (powder and ice), the village, **night skiing**, the long descent. | ~3:40 |
| **The International Silver Company** (Meriden) | "Life on Pause" | The rail yard, a cross belt, the **conveyor floor** (fast belt with you, slow one against), **three stamping presses** in a green wave, the foundry's pours, the slick polishing wing, the dock ramp. | ~2:30 |
| **Captain Kidd's Treasure Lane** (Milford) | "Physics Won" | Out along the tombolo (or the shallow-water short cut), boulders on the east shore, the ruins, the treasure cave, aboard the **galleon** (the fort's cannons), down through the hold and out of the broken hull, waves on the west shore, back as **the tide rises each lap**. | ~3:30 |
| **Greenwich Pantheon** (Greenwich) | "Hero in a Box" | Greenwich Avenue, the hedge-lined backcountry, polo grounds, the club, the glass towers and garage, the marina boardwalk, then up the rotunda wall, round the **oculus**, and the marble spiral down. | ~4:30 |
| **Clinton's Crossing** (Clinton) | "Salt & Honey" | The relaxed momentum course: the town green, the shoreline curves along the seawall, the outlet lot, the tree-canopied historic streets, the harbour, the beach. | ~3:00 |

**Surfaces that change the driving** (grip, top speed): tile 0.5/1.0, marble
0.38/1.0, carpet 1.15/0.9, escalator steel 0.8/0.82, wet sand 1.0/1.04, soft
sand 0.75/0.7, mud 0.55/0.68, shallow water 0.65/0.78, pinball playfield
0.7/1.04, glass 0.85/1.0, leaf 0.85/0.98, groomed snow 0.78/0.97, ice
0.42/1.03, powder 0.7/0.82, metal dust 0.5/0.98. Tune in `scripts/car.gd` →
`SURFACE_FEEL`.

**Timed hazards** always warn you first: the castle hammers stop at the top
of each swing while a lamp lights and the ratchet clanks; the fire arms turn
at a steady speed; the manor beams creak, shake and drop dust for over a
second before they fall. The AI reads the same rhythm and waits for the gap.

**Dark places** (the castle tunnel, the Dudleytown cellar) fade the sky light
right down while you're inside; on those tracks every car has headlights.

**Set pieces from the first playtest**
- **Meriden Square**: the escalator handrails are grind rails. Two **glass
  walls** (the corner at the top of the escalators, and the open side of the
  service area after the spiral) crack a little more with every hard knock
  and **break on the fifth**: through the top one you drop into the fountain
  below and start again at the foot of the escalator; through the service one
  you land in the building site's **wet tar**, stick, sink, and go back to
  the checkpoint. The glass is put back four seconds later.
- **Dudleytown**: the flooded tunnel is now the **cursed passage**: pitch
  black (only your car and its headlights), whispers, a child laughing, a man
  sobbing, a dog barking, and a drill that gets louder as you near the way
  out at the boost pad. A wall and chevrons mark the turn after the village.
  The **mud** slows you right down, and seven seconds in it brings a giant
  hand down on you.
- **Jeremy Swamp Road**: the mud has a head in it. Sit there 4½ seconds and
  it eats you.
- **Captain Kidd's**: miss the right turn after the landing and you're in mud
  with a **hook** that drags you out after 4 seconds. The day goes from
  morning (lap 1) to late afternoon (lap 2) to night (lap 3). On lap 2 a
  **UFO** arrives over the long straight; on lap 3 it chases cars with its
  **tractor beam**: caught, you slow and float, and if the meter fills it
  takes you. **Boost and jump** to break free.
- **International Silver**: the two belts swap every 8-16 seconds (a klaxon
  and a blink first): **green is fast, red is slow**, and the sign says so.
- **Jester's Courtyard**: the pinball **bumpers** pop up and drop in a cycle
  (open, one side, both sides with a small gap, the other side), blinking
  before they rise; and three **loop-the-loops** on the way to the stage.

## Snakes (Backyard Canyon)
- **Snake holes** in the low wash, just before the bucket tunnel: nine holes in
  staggered rows. A hole rattles (dust puffs up) for a moment, then a snake
  tail whips out and sweeps across. Get caught and you spin out (a shield
  blocks it). Set on RaceManager → *Hazards and Show → Snake Fields*.
- **The giant snake**: when you start lap 3 it bursts out of the sand beside
  the climb, rears up, hisses at the cars and dives back in. Then, for the
  rest of the lap, it **keeps hopping across the road just ahead of you**
  (every four seconds, 45-65 m in front) and drops **eggs** as it passes
  over. An egg lands, wobbles and blinks faster and faster, then pops: a
  small blast that spins out anyone within about 3 m (drive into one and it
  goes off at once; a shield blocks it). The snake itself never touches the
  cars. RaceManager → *Giant Snake Lap* (0 turns it off) and *Giant Snake
  Hop Ahead / Every / Eggs*; egg fuse and blast size in `scripts/snake_egg.gd`.

## Race mode
**Race** on the menu (then pick a track): you against five AI racers over 3
laps (one run on point-to-point tracks), from a two-wide grid (you start 5th). Your place shows top right; the
results panel fills in as the others cross the line. **Time Trial** is still
there for records and your ghost (races don't save records).

**The AI racers are the other drivers** (shuffled each race), each in one
of their own five cars, with the same driver tune you'd get (below). They
use the same buttons you do (no cheating speed): they follow the road, slow for sharp bends, drift through long ones to
fill boost, boost on straights, steer around props and cars, back up when they
hit something and reset if they're really stuck. Each has a route:

| Grid slot | Route |
|---|---|
| 1 | main road |
| 2 | crest kicker to the high road |
| 3 | main road, a touch slower |
| 4 | rail kicker to the grind cable (risky!) |
| 5 | main road, slowest |

After a crash they take the main road for the rest of that lap. Racers that get
far ahead of you ease off a little (never on a stunt line). In tests with an
autopilot that never boosts or drifts, the field finished within about 15
seconds of each other, so drifting and boosting well should win it.

**Tuning**: `BOTS` at the top of `scripts/race_manager.gd` (name, car, color,
route, skill = how much throttle, lane = which side of the road). Number of
racers: `opponents` in `scripts/race_setup.gd`. Driving behavior:
`scripts/ai_driver.gd`.

## Weapons (races)
Rows of floating **?** boxes sit across the main road (none on the high road
or the rail: the risky routes are faster but unarmed). Drive through one to
get an item; the further back you are, the better your odds of a good one.
Every car can take from a box, so the pack ahead can't empty a row on you.

| Item | What it does |
|---|---|
| **Foam Dart** | Fires straight ahead, hugging the road. Spins out the car it hits, and knocks grinders off the rail. |
| **Water Balloon** | Lobbed forward (lands about 20 car-lengths ahead). Soaks a car it lands on, or leaves a slippery puddle for 12 seconds. |
| **Shield** | A bubble that blocks the next dart, balloon or puddle. Lasts 10 seconds; it flickers when it's about to run out. |
| **Gum Drops** | Three sugared gum drops (red, green, yellow) pop out and trail behind you. Trailing, they stop a dart or balloon from behind (one drop each) and gum up a car that runs into them. Use again to throw one ahead onto the road (a trap for the car in front, and for you if you drive into it), or hold down to drop one behind. A gummed car crawls for 1.4 s with no boost. Spun out, the trailing ones fall where they are. (Replaced the Magnet, Oct 8.) |
| **Battery Surge** | A fresh battery: 3.5 seconds faster than boost, a full boost meter, no puddle slides, nothing can spin you out, and any car you touch gets zapped. Brake to cancel. |

Hold **down** (left stick down / K) while using a dart, balloon or gum drop to
use it behind you: the dart flies backward, the balloon or gum drop drops
right behind you (you get a moment to drive clear of it).

A hit spins you out for about a second and costs most of your speed. The AI
racers pick up and use items too: darts when someone's lined up ahead,
balloons when someone's about 12 to 26 units ahead, shields right away,
gum drops out at once then lobbed at whoever's ahead or dropped on whoever's
close behind, surges on a straight (and they steer round gum drops on the road
most of the time). Battery Surge is a catch-up item: the leader never gets it.

**Tuning**: odds per place in `scripts/weapons.gd` (`roll`); dart speed and
hit size in `scripts/foam_dart.gd`; balloon arc in `scripts/water_balloon.gd`; gum drops in `scripts/gum_drop.gd`;
puddle size and time in `scripts/puddle.gd`; spin, slip and shield times on
the Car (Inspector, *Weapons* group); box rows in RaceManager (`item_rows`).

## Backyard Canyon
Rauel's canyon design, at 1/18 scale: the "canyon" is somebody's backyard
(fence and house on the horizon), the mesas are sandstone rocks, and the
landmarks are things a backyard would have.

**One lap, in order**
1. **Start straight**: wide road, bleachers, gantry. The road you'll drive
   at the end of the lap passes right over the start line.
2. **The climb**: a long uphill to a crest beside a **balloon cluster**.
3. **The crest**: three choices.
   - **Main road**: wide and safe, drops into the lower canyon.
   - **High road**: hit the orange kicker on the right side of the crest,
     fly through two boost rings, and land on the narrow wooden plank road
     that runs rock to rock above the pond.
   - **Grind cable**: just past the crest on the right, a small kicker
     launches you onto a long rail that climbs over the canyon and drops you
     onto the far end of the high road. Fastest if you can balance it.
4. **Merge**, then a big **sweeping bend under the rock arch**.
5. **Race Day Party**: decks, cardboard-box "buildings", tents, bunting,
   balloons, spectators, and a **giant birthday cake**.
6. **S-curves down** past the **red toolbox**.
7. **Low wash**: through the **orange bucket tunnel**, past the kiddie pool
   and power tower.
8. **The climb back up** onto a bridge that crosses **above the start line**
   (the blimp floats overhead).
9. **Big jump** over a gap (with a boost ring), landing in a wide zone, then
   the **final sweeping turn under the patio fan** back to the line.

Route times to the merge, from autopilot tests: grind cable about 15.1s,
high road about 15.3s, main road about 17.1s.

**Race features**: 3 laps, 3-2-1-GO countdown, lap and total timers,
split times at each checkpoint (green = faster than your best lap, red =
slower), WRONG WAY warning, reset to the last checkpoint with some speed
(from the pause menu, or automatically when you're off the road),
**ghost car** replaying your best lap, finish screen, pause menu, and best
lap / best total saved between sessions (shown on the main menu).

**Boost pads** (glowing orange chevrons): free boost speed, no meter
needed. **Boost rings** (floating gold rings): fly through for a push and
some boost meter.

## Sound
Most sounds are synthesized (`tools/make_sfx.py`). Ones made from your own
sounds start in `tools/sfx_sources/` and are built by
`tools/make_recorded_sfx.py` (it loops them and sets their level). All of
them live in `assets/sfx/`. To use a better recording, **replace the file with one of
the same name** (keep it a .wav). Looping sounds end in `_loop`.

| Sound | File | When |
|---|---|---|
| Engine (Ford Mustang V8 recordings) | `engine_idle_loop.wav`, `engine_low_loop.wav`, `engine_mid_loop.wav` (a `_high_loop` and `_off_loop` are used if added) | Always. A 6-speed gearbox turns speed into RPM; the recordings nearest that RPM are blended and pitched to match. Revs free in the air, rev limiter at redline. Tune in CarAudio → *Engine* (recording RPMs, redline, shift points, gear speeds). |
| Gear shifts | `gear_shift.wav` (a `backfire.wav` is used if added) | Every gear change. |
| Finish fireworks, car picker door, can't-use buzz | `fireworks.wav`, `car_select.wav`, `deny.wav` | Crossing the line; switching cars in the menu; Drone Attack with no one to send it at. |
| Tires on the road | `road_loop.wav` | Rolling on the ground |
| Drift squeal | `skid_loop.wav` | Drifting or sliding sideways |
| Boost rush / whoosh | `boost_loop.wav`, `boost_start.wav` | Boosting (meter, pad or ring). From ChatGPT (see `assets/sfx/SOURCES.md`). |
| Rail scrape | `grind_loop.wav` | Grinding; harsher as you lean |
| Hop, landing, crash | `jump.wav`, `land.wav`, `bail.wav` | Jumps, landings (louder for big drops), falling off a rail |
| Pad zap, ring chime | `pad.wav`, `ring.wav` | Boost pads and rings |
| Wind rushing past | `wind_rush_loop.wav` | Grows with speed; louder and brighter in the air |
| Rolling on wood / sand / magnetic | `wood_roll_loop.wav`, `sand_roll_loop.wav`, `magnet_roll_loop.wav` | Crossfades with the asphalt roll by surface |
| Sliding in sand | `dirt_skid_loop.wav` | Drifting on sand (instead of the squeal) |
| Desert wind | `wind_loop.wav` | Whole track |
| Crowd murmur | `crowd_murmur_loop.wav` | Near the bleachers and the party zone |
| Crowd roar | `crowd_cheer.wav`, `crowd_cheer_big.wav` | Every lap; the big one at the finish (music dips under it) |
| Menu clicks | `ui_move.wav`, `ui_confirm.wav` | Menus |
| Surf, gulls | `waves_loop.wav`, `gulls_loop.wav` | Hammonasset Beach (`tools/make_coast_sfx.py`) |
| River, tunnel drips | `river_loop.wav`, `drips_loop.wav` | Gillette Castle, Dudleytown cellar (`tools/make_castle_sfx.py`) |
| Hammer ratchet and swing, fire roar and burst | `hammer_wind.wav`, `hammer_swing.wav`, `fire_loop.wav`, `fire_burst.wav` | Castle and manor hazards |
| Items | `item_pickup.wav`, `dart_fire.wav`, `balloon_throw.wav`, `splash.wav`, `shield_up.wav`, `shield_pop.wav`, `spin_out.wav` | Picking up and using items, getting hit |

**Volume balance**: open the **Audio** tab at the bottom of the Godot editor.
There are buses for **Music**, **SFX** and **Ambience**, each with its own
slider. Per-sound levels are in `scripts/car_audio.gd` and
`scripts/track_ambience.gd`.

## Drivers
Rauel's launch twelve (`scripts/roster.gd`, from the Character Roster Matrix
and the car assignments), each with five cars of their own:

| Driver | Archetype | Skill | Ctrl | Drift | Boost | Speed | Cars |
|---|---|---|---|---|---|---|---|
| Anthony Viento | Technical Tuner | Advanced | 10 | 6 | 8 | 8 | Anterra Breah, Charffer Grexler, Luminal Vanta, Needle Breaker, Tillsdale 472E |
| Olivia Studebaker | Precision / Engineering | Expert | 10 | 7 | 7 | 9 | Dedrat 3ZO, Luminal Vanta, Ultruis Extremis, Sophus Titan, Time-Car T88 |
| Samantha Springer | Balanced Athlete | Beginner | 8 | 8 | 8 | 8 | Anchor Bango, Fight 607, Giradzu Colif, Tillsdale 472E, Sophus Titan |
| Tyrone Barrens | Flow / Drift | Beginner | 7 | 10 | 7 | 8 | Frumpline Boo, Needle Breaker, Speedies Satin 7, Venoms Strike, Charffer Grexler |
| Tabitha Summers | Defensive Grip | Intermediate | 10 | 5 | 6 | 7 | Aes Suvern, Filther Freinhert, Stunter 150-Van, Grande Galaria, Monstru Demoth |
| Casandra Estlewood | Knife-Edge Burst | Expert | 7 | 9 | 10 | 8 | Dedrat 3ZO, Speedies Satin 7, Ultruis Extremis, Venoms Strike, Anterra Breah |
| Chase Wright | Adaptable / Recovery | Beginner | 8 | 7 | 7 | 7 | Anchor Bango, Fight 607, Struggle Bug, Giradzu Colif, Sophus Titan |
| Amelia Winters | Lightweight / Nimble | Beginner | 8 | 8 | 6 | 7 | Frumpline Boo, Struggle Bug, Anchor Bango, Needle Breaker, Fight 607 |
| Vincenzo Viento | Aggressive Speed | Advanced | 7 | 7 | 9 | 10 | Luminal Vanta, Ultruis Extremis, Venoms Strike, Anterra Breah, Necklect Puhh |
| Snakes | Trickster / Unorthodox | Advanced | 6 | 9 | 8 | 7 | Rock Creeper, Speedies Satin 7, Frumpline Boo, Needle Breaker, Monstru Demoth |
| Wilson Firestone | Strategist / Momentum | Intermediate | 8 | 6 | 8 | 7 | Filther Freinhert, Grande Galaria, Tillsdale 472E, Time-Car T88, Dedrat 3ZO |
| Noah Winters | Heavy / Honest Power | Beginner | 8 | 4 | 8 | 7 | Aes Suvern, Rock Creeper, Stunter 150-Van, Time-Van 2000, Monstru Demoth |

**The driver tunes the car** (`scripts/driver_tune.gd`, "noticeable but
fair"): a 7-8 in a stat drives like the cars always have; each point away
moves it a bit. Control = grip and steering response (about ±12% across the
roster); Drift = how readily it rotates and slides and how fast drifting
fills boost; Boost = boost push, meter fill and the drift kick; Speed = top
speed (about ±4%). Each driver's signature bias adds one small extra (Noah
and Tabitha are harder to shove, Wilson's boost lasts longer, Chase and
Amelia shake off spin-outs quicker, and so on). The AI gets exactly the same.

**Cars have a hidden class** (light / medium / heavy; never shown in the
menus): light cars pick up speed and turn in quicker but get knocked about;
heavy ones are slower off the line, grippier and hard to push around. Cars
now **shove each other by mass** when they touch. The four classics count as
medium.

Art: portraits, selected portraits, name plates and victory poses in
`assets/ui/drivers/` (cut from Rauel's sheets).

## The cars
**24 roster cars** (Rauel's models, `assets/cars/roster/`) and **the four
classics** (Slice Runner, Coda Highspirit, Bolla Coveil, Sirius Venom), which
any driver can take. The list, classes and default paint live in
`scripts/garage.gd`; card pictures in `assets/ui/cars/` (re-render them with
`xvfb-run godot --path . --script res://tools/car_thumbs.gd`).

The roster cars are built by `tools/cars/roster/build_roster.py` (settings
per car in `tools/cars/roster/cars.json`, glass outlines in
`<car>_regions.json`) on `tools/convert_car.py`: 11 of them still had their
wheels in the body, which are cut out so they spin and steer; the other 13
had empty arches and get the modular wheel models. The models came
untextured, so glass, lights and trim are worked out from the shape (glass
from a side-view outline per car). Anchor Bango, Anterra Breah, Frumpline
Boo, Needle Breaker and Speedies Satin 7 lost body around the wheels when
their wheels were stripped; the originals would convert cleaner.

### How the cars were made (Slice Runner as the example)
`assets/cars/slice_runner.glb`, converted from your Tripo .glb by
`tools/convert_car.py`: about 500k triangles reduced to 40k, wheels cut out so
they spin and steer, and colors painted on by region (paint, glass, trim,
headlights, taillights, tires, rims). The textures Godot pulls out of it are
`slice_runner_0/1/2.png` next to it; keep them.

**To recolor**: open `scenes/car.tscn`, click **Car**, and change
**Model → Paint Color**. Only the paint changes; glass, trim and lights stay.
(The AI racers will use this to get their own colors.) If you open the .glb
on its own it shows the default orange.

**Converting more cars** (send the model to Claude, or run it yourself with
`pip install trimesh fast-simplification xatlas scipy pillow matplotlib`):
```
python3 tools/convert_car.py my_car.glb assets/cars/my_car.glb up=y front=+z
```
`up=` / `front=` say which way the input faces (Tripo .glb: `up=y front=+z`;
the old STL was `up=z front=-y`). Other options: `target_tris=`, `regions=`
(a file of hand-placed boxes saying where the windows and lights are, like the ones in
`tools/cars/`; without one it guesses),
`wheel_r=`, `smooth=`.

**Best results**: export from Tripo **with textures** (PBR / base color). The
model you sent had shape only, so the colors here are painted on by position.
With the original texture the windows, lights and details would be exact.

After a new car is imported once, open its `<name>_0.png` in the FileSystem
dock, turn **off** Process → *Fix Alpha Border* in the Import tab, and click
Reimport (otherwise paint color shows thin orange edges).

## Your car models
The car is ready for real 3D models. Save a model (`.glb` is best) into
`assets/cars/`, open `scenes/car.tscn`, click **Car**, and in the Inspector
under **Model**:
- drag the file into **Model**
- if it faces the wrong way, set **Model Turn Deg** (90, 180 or -90)
- if it floats or sinks, nudge **Model Lift**
- turn off **Model Has Wheels** if the model has no wheels (the placeholder
  wheels then stay)

It's scaled automatically to the car's size (Model Length, 1.9) and centered,
so models from any tool work. The ghost car copies it too.

## Test Arena
Still there from the menu: number keys **1–7** / D-pad warp between the
loop, tunnel, wall ride and rails. **Esc** returns to the menu.

## Tuning
- **Car feel**: open `scenes/car.tscn`, click **Car**. Changes apply in both
  the track and the arena.
- **Jumping mid-turn**: Car → *Air*. **Air Carve** (how much your path keeps
  curving with the car in the air; 1 = follows the nose, 0 = flies straight),
  **Air Turn Response** (lower = the spin of your turn lasts longer after you
  let go), **Landing Soften Time** / **Landing Grip** (how gently grip comes
  back when you land). Drifts now carry through jumps if you keep holding drift.
  **Air Pitch Speed** (how fast flips spin) and **Flip Boost** (reward per flip).
- **Rail difficulty**: Car → *Grinding → Balance*. Each GrindRail also has a
  **Min Speed** (the canyon cable is set to 60, which is what makes it fast).
- **Respawn speed**: RaceManager → *Respawn Speed*. **Laps**: RaceManager →
  *Laps*.
- **Music**: `scripts/music.gd`. `TRACKS` lists the songs (menu, and one per track: each track's RaceManager → *Music Track* picks its song), `BASE_DB` sets the volume. The menu plays its song; races and the test arena play the race song (they crossfade, and restarting a race doesn't restart the song).

## Building your own tracks
- **RoadPath** node: draw a curve and you get a road with lane markings,
  barriers and collision. Fill in **Point Widths**, **Point Barriers**
  (0 none, 1 left, 2 right, 3 both) and **Point Fill** (1 solid ground, 0
  bridge) with one value per curve point. Surface can be asphalt, wooden
  plank, or magnetic.
- **BoostPad**, **BoostRing**, **GrindRail**: add the node and place it.
  Pads and rings push in their **-Z** direction (the blue arrow).
- **Checkpoints**: Area3D children of *Race/Checkpoints*, in order. The
  first is the start/finish. Each one's position and facing is also the
  respawn point.
- **Magnetic surface**: add any StaticBody3D to the `magnetic` group.
- **Surface sounds**: give any StaticBody3D a metadata entry `surface` =
  `wood`, `sand`, `asphalt` (default) or `magnetic`. RoadPath surfaces are
  detected automatically.
- **Road styles** (Point Styles, one per curve point): 0 asphalt, 1 planks,
  4/5 dirt, 6 cracked asphalt, 7 gravel, 8 stone, 9 grass trail, 10 tile,
  11 marble, 12 carpet, 13 concrete, 14 wet sand, 15 soft sand, 16 mud,
  17 escalator steel, 18 shallow water, 19/20 beach (wet sand on the
  left / right side, dry inland).
- **Point to point**: set the RaceManager's laps to 0; the last checkpoint is
  the finish.
- **Hazards**: SwingHammer (`hammer.gd`), FireArm (`fire_arm.gd`),
  FallingBeam (`falling_beam.gd`), Pothole, Mover, RumbleZone, CatchZone
  (falls back to the last checkpoint), DarkZone. Put a `headlights` metadata
  entry on a track's root node to give every car headlights.
- **Shortcuts the AI should follow**: tick **AI Follow** on a side RoadPath and
  bots that end up on it drive it to the end.

## Where things live
```
scenes/menu.tscn                     Main menu (the game starts here)
scenes/tracks/backyard_canyon.tscn   Track 1 (hand-tuned; tools/build_track.gd)
scenes/tracks/dirt_stadium.tscn      Track 2 (made by tools/build_stadium.gd)
scenes/tracks/hubbard_park.tscn      Track 3 (made by tools/build_park.gd)
scenes/tracks/<id>.tscn               The other 22 tracks (tools/build_<id>.gd; ids
                                     are in scripts/track_catalog.gd), e.g.
scenes/tracks/cheshire_cliffs.tscn, elm_city_spiral.tscn, meriden_square.tscn,
  meriden_city_hall.tscn, hammonasset_beach.tscn, gillette_castle.tscn,
  dudleytown.tscn                    The Connecticut tracks (tools/build_*.gd)
scenes/level_select.tscn             Track select (scripts/level_select.gd)
scenes/test_arena.tscn               Trick test arena
scenes/car.tscn, hud.tscn            Shared car and speed/boost HUD
scripts/car.gd                       Car: driving, magnets, grinding, pads
scripts/race_manager.gd              Countdown, checkpoints, laps, records,
                                     grid, AI racers, positions
scripts/ai_driver.gd                 How the AI racers drive (and use items)
scripts/weapons.gd                   Items: odds, using them
scripts/foam_dart.gd, water_balloon.gd, puddle.gd, item_box.gd
scripts/race_setup.gd, garage.gd     Race/time trial choice; car list + pick
scripts/race_hud.gd                  Timers, splits, finish and pause menus
scripts/ghost_car.gd, records.gd     Ghost replay and saved times
scripts/road_path.gd                 Road builder
scripts/boost_pad.gd, boost_ring.gd  Boost pads and rings
scripts/car_effects.gd               Drift sparks and boost flame
scripts/grind_rail.gd                Grind rails
scripts/snake_hole.gd, giant_snake.gd  Backyard Canyon snakes
scripts/launcher.gd                  Hubbard Park launchers (fire the car on an arc)
scripts/rope_bridge.gd               Shaking / breaking / collapsing bridges
scripts/boulder_run.gd, steam_vent.gd, volcano.gd  Mountain hazards
scripts/snake_critter.gd, football_toss.gd, breakable_prop.gd  Park life
scripts/audio_zone.gd                Tower echo, island hush
scripts/track_catalog.gd             The track list for the track select
scripts/hammer.gd, fire_arm.gd, falling_beam.gd  Timed castle/manor hazards
scripts/dark_zone.gd, dog_watch.gd   Dark tunnels and cellars; the black dog
scripts/pothole.gd, mover.gd, rumble_zone.gd, catch_zone.gd  Road hazards
scripts/scatter_mesh.gd              Trees, flowers, rocks, crowds (many copies)
scripts/music.gd                     Music + menu clicks (autoload "Music")
scripts/car_audio.gd                 All car sounds
scripts/track_ambience.gd            Wind, crowd murmur, lap roar
assets/music/good_disasters.mp3      "Good Disasters" by Rauel Crespo (races)
assets/music/clipped_riff.mp3        "Clipped Riff" by Rauel Crespo (menu)
assets/music/off_script_hoedown.mp3  "Off-Script Hoedown" by Rauel Crespo (Dirt Stadium)
assets/music/no_brakes_basic.mp3     "No Brakes, Basic" by Rauel Crespo (Hubbard Park)
assets/music/ (22 more)              The Connecticut tracks' songs by Rauel Crespo
assets/ui/tracks/                    Track select thumbnails
assets/sfx/                          All sound effects (see Sound)
assets/cars/                         Put your car models here
tools/                               Claude's scene, sound and car converters,
                                     plus automated tests in tools/tests/
                                     (ignored by Godot; see the note below)
```

**About `tools/`**: Claude builds the scenes with these scripts. If you
edit `backyard_canyon.tscn` by hand in the editor, tell Claude before asking
for track changes, so your edits get folded in instead of overwritten.

## Demo builds
The Windows demo is built on GitHub, not on your PC: open the repo's
**Actions** tab → **Windows demo** → **Run workflow**. About two minutes later
a new entry appears under **Releases** with **PocketRacing_Demo_Windows.zip**
(the game, `HOW TO PLAY.txt` and the compatibility-mode launcher from
`demo/`). Demo builds show "POCKET RACING — DEMO", the window title "Pocket
Racing - Demo" and a working-title note on the menu (the export preset's
`demo` feature; run with `-- --demo` to preview it in the editor).

## Saving your work with Git
The project lives at **github.com/rauelius/pocket-racing**; Claude pushes its
changes there. Before you start: `git pull`. If you change things yourself:
`git add . && git commit -m "what I did" && git push`, and tell Claude, so it
pulls your changes before making its own.
