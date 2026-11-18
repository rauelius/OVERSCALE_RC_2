# Gameplay upgrades (Rauel, Nov 17)

Rauel's list, with his answers. Racing only (Story, Grand Prix, Arcade);
other modes unchanged. Never name other companies' games in code, docs or
store text: describe the idea instead.

## Phases (each ends with a build he tests; OK'd Nov 17)
1. **Feel:** drift colors, charged launch, item roll sound, item box
   top-left (lap/time box moves just below it), driver heads on the
   minimap (his own circled white), closer camera with a slight fisheye
   (the current camera stays as option 2 in Settings).
2. **Track additions:** countdown drone with a tablet, lap drone, honeycombs.
3. **Air tricks on Y.**
4. **Three difficulties.**
5. **New weapons**, in batches of 3-4 (art prompts first).
Online races: test the new things later (offline first).

## Details and answers
- **Countdown drone:** at the start a drone holds a tablet with the
  countdown; it flashes GO and flies away. It **replaces** the big numbers
  on screen (the announcer stays). It comes back every lap with the tablet
  to show the laps done.
- **Honeycombs:** golden polygonal combs along the track, like coins in
  other kart games. Each adds **+1% top speed**, max **10** (+10%). Count
  shown bottom-left above the driver portrait. One item-box result gives
  **5 combs**. Falling out (rescue drone) costs 3; being hit by an item
  costs 3, and those 3 **drop on the road for anyone to grab**. **AI
  collect them too.**
- **Charged launch:** gas pressed at "3" and held: the rear wheels spin and
  glow; at GO, flames shoot from the sides. It's a **bigger reward** than
  the current perfect start (gas right on GO), which stays.
- **Drift:** stage 1 deep red, stage 2 yellow, stage 3 blue (max).
- **Item box:** a little sound while it rolls through items; moved to the
  upper left.
- **Minimap:** tiny heads of every racer moving along it; the player's
  circled in white.
- **Air tricks:** Y (unused in races) does tricks in the air for as long
  as the car is airborne, with lights and glow, building boost. Long jumps
  (Falcon Field, Hubbard Park) are the place for them. **Safe: landing
  mid-trick costs nothing.**
- **Camera:** closer to the car, slight fisheye for speed; the current
  camera is the second option.
- **Difficulty** for Story, Grand Prix and Arcade: EZPZ (about as now),
  Tuff-E (AI keep up and use weapons well), Freakin Hard (the rival races
  almost like Ernesto in the final race and uses items wisely; the others
  are toned-down versions). **Arcade gets a rival on Freakin Hard. The
  Finale race stays as it is.**

## New weapons
- **Triple Foam Dart:** 3 darts circle the car; shoot them one by one; the
  unshot ones block incoming shots.
- **Triple Top of Doom:** same idea, tops 1/3 size while circling.
- **Cold Shot:** a snowball that flies like the dart; a hit freezes the
  racer in an ice cube for 1.2 s.
- **Espresso Shot x1:** maxes the boost meter and gives a speed-pad boost.
- **Espresso Shot x3:** 3 small cups circle the car, used one at a time.
- **Spotlight Shy:** a big bright bulb: every other racer shrinks to 1/3
  size and speed for 2.75 s.
- **Springy:** a spring for a very high jump.
- **Seismic Slam:** unchanged, except a well-timed slam makes an incoming
  enemy drone go away.
- **Hammer of Tyrone:** Tyrone's BattlesVille hammer (a bit smaller) sends
  a wave ahead of the car, knocking out racers in front.
- **Wrenching It:** 2 seconds to throw as many wrenches as you can, in an
  arc ahead; a hit works like a Foam Dart hit.
- **Bees Knees:** you become a giant bee and fly down the track on your
  own, knocking out racers you hit (Amelia's BattlesVille bee model).
- **Da Bomb:** drop a round mortar-style bomb behind; 0.75 s later a big
  blast takes out racers nearby.
- **Oh Rob-E:** a mini Rob-E flies to a racer holding an item and steals
  it for you.
- **Black-Coffee:** shoot a black coffee at a racer; a hit covers their
  screen with a dark see-through coffee splotch.

## Models
- Have: Tyrone's hammer and Amelia's bee (`assets/models/weapons`), the
  drones (`assets/models/drones`), Rob-E's car (`assets/models/vehicles/mr_e.glb`,
  shrink it for mini Rob-E), the coffee mug (`assets/models/weapons/coffee_mug.glb`,
  from Rauel, Nov 17), the top and dart (built in code).
- Make in-game: honeycomb, tablet, ice cube, the bulb (try a 3D one),
  snowball (an orb with a snow texture), and if easy the spring, bomb and
  wrench; otherwise another session makes those from prompts.

## Phase 4: difficulties (Rauel's 40 answers, Nov 18)
- Picked **before each cup / race** (3 big buttons, its own step), Story
  racing (cups and boss races), Grand Prix, Arcade. Remembered; default
  EZPZ; locked for the whole cup. Lines: EZPZ "Chill race", TUFF-E "They
  fight back", FREAKIN HARD "A rival is out for you". Colours blue /
  orange / red. No announcer line. Demo: all three. Split screen: player 1
  picks. Online: the host picks (later). The Finale is unchanged.
- **EZPZ:** the AI exactly as before.
- **Tuff-E:** the AI stay in a pack near you (catch up when behind, ease off
  when far ahead); smarter items (hold attacks for a good shot, save
  shields for someone on their tail); more drifting, short cuts, tricks.
- **Freakin Hard:** the others as Tuff-E; one rival races like Ernesto
  (a few car lengths ahead or right behind you; catch-up capped on the last
  stretch). GP/Story: the nemesis and Story's boss; Arcade: a random AI.
  Its attacks are for you; charged launch most of the time. Marked: red
  "RIVAL" tag over the car, red ring on the minimap, "(RIVAL)" on results.
- AI only: same player car, item odds, records. Results show the
  difficulty. Badge: winning a cup (1st overall) on Freakin Hard puts a red
  FREAKIN HARD badge on that cup in the cup list (Story cups count).
- Code: `scripts/race_difficulty.gd`, `scripts/ui/difficulty_picker.gd`,
  `scenes/difficulty_select.tscn`, race_manager (`_diff`, `_update_rival`),
  ai_driver (`level`, `rival`). Test: `tools/tests/difficulty_test.gd`.

## Phase 5, batch 1 (Rauel's 40 answers, Nov 18)
- **Triple Foam Dart** (`dart3`), **Triple Top of Doom** (`top3`),
  **Espresso Shot** (`espresso`), **Espresso Shot x3** (`espresso3`).
  All racing modes (Arcade, GP, Story), Demo too; offline only for now; not
  in Battlesville / Basher Park / Soc-Car; not in the Test Arena.
- The triples and the x3: all three circle the car together, close, about
  one turn a second, from when the roll lands (`OrbitItems`). Each use fires
  one (forward, or back with the stick). The slot shows how many are left.
- Darts and tops guard you: an incoming dart, balloon or top that reaches
  the ring is stopped (that one is used up); bumping a racer hits them
  (that one is used up). Mugs don't block or hit.
- Any spin-out loses all of them; the dump button drops all of them.
- A fired top grows to full size and hunts like the normal Top of Doom.
- Espresso: full boost meter + a speed-pad boost, flames, a brown steam
  puff, a quick mug popping up over the car, a sip made in code. Each x3
  mug is a full shot.
- Odds: Triple Dart mid-pack, uncommon (less than the single dart);
  Triple Top rare, back of the pack; Espresso and x3 like Battery Surge.
  Singles unchanged.
- AI: triples kept as a guard, one fired when someone's close ahead (or
  right behind); espresso on a straight.
- Stand-in icons (to be replaced by the art session): the dart and top
  icons with "x3"; a snapshot of the mug model (+ "x3").
- Code: `scripts/orbit_items.gd`, `Weapons.espresso_shot`, `RCCar.espresso`,
  `RCCar.orbit`, `item_count_changed`, `TopOfDoom.build_model`. Test:
  `tools/tests/weapons_batch1_test.gd`.

## Item odds for testing (Rauel, Nov 18)
- Every item the same chance, whatever your place (`Weapons.EQUAL_ODDS`);
  the new Phase 5 items (batch 1 and 2) twice as likely (`NEW_ITEMS`). The
  place-based table stays in the code for later.

## Phase 5, batch 2 (Rauel's 40 answers, Nov 18)
- **COLD SHOT** (`cold`): a snowball (sphere, snow noise texture) flying
  like the Foam Dart, forward or back; shields, gum drops and guarding rings
  stop it. A hit: frozen in an ice cube 1.2 s, sliding on with no control,
  3 honeycombs dropped; then the ice shatters (pieces + glass crack).
  `RCCar.ice_up`, `scripts/cold_shot.gd`.
- **BLACK-COFFEE** (`coffee`): a blob of black coffee, forward only, homes
  in on the racer ahead; nothing stops it. A hit: a short wobble (no
  spin-out, no combs lost) and a dark see-through splotch over that
  player's screen for 3 s, fading (`RaceHUD.coffee_splotch`); a bot steers
  worse for 3 s. `RCCar.coffee_hit`, `scripts/coffee_blob.gd`.
- **DA BOMB** (`bomb`): only the model of Tabitha's Black Heart (none of
  Battlesville's effects). Dropped behind, or lobbed about 20 m ahead with
  the stick forward. Blinks red over a red ring showing its 15 m reach for
  0.75 s, then a big orange fireball, smoke and a boom (camera shake if
  near). Everyone within 15 m but you spins out (3 combs); nothing stops
  it. `scripts/da_bomb.gd`.
- **WRENCHING IT** (`wrench`): 2 s from the first throw; each tap throws a
  chrome wrench (made in code), up to about 8 a second, in an arc about
  25 m ahead with a small random spray. A hit is like a dart hit; shields,
  gum drops and rings don't stop them. `RCCar.throw_wrench`,
  `scripts/wrench_toss.gd`.
- AI: like the dart (Cold Shot / Coffee / Wrench at someone ahead; the bomb
  when someone's close behind, or lobbed at someone just ahead).
- Races only, offline only for now, Demo too. Stand-in icons (snowball,
  coffee splash, the heart, the wrench). Test:
  `tools/tests/weapons_batch2_test.gd`.

## Phase 5, batch 3 (Rauel's 40 answers, Nov 18)
- **HAMMER OF TYRONE** (`hammer`): Tyrone's hammer (only the model, a bit
  smaller) over your car slams the road just ahead; a ground shock (cracks
  + a dust wall) rolls ~80 m in 2 s along the route, the whole road wide.
  Racers it reaches are tossed up (a short launcher-style hop,
  `RCCar.toss_up`), then spin out (3 combs). A shield stops it (popped).
  Your car keeps driving. `scripts/hammer_wave.gd`.
- **BEES KNEES** (`bee`): you become Amelia's bee (model only), ~3x a car,
  for 6 s at about Battery Surge speed, at car height, on autopilot along
  the route; the stick moves you a little side to side. Racers hit spin
  out (3 combs; a shield stops it). Untouchable meanwhile (`RCCar.bee`).
  Then the car pops back where the bee is, keeping its speed. Buzz made in
  code. `scripts/bee_ride.gd`.
- **OH ROB-E** (`robe`): a mini Rob-E (his car model, half a car) flies fast
  over everything to the nearest racer ahead holding an item and steals it;
  you get it at once (lost if your slot is full). Rolling items and
  circling threes are taken as they are. Nobody ahead with an item: 3 combs
  from the nearest racer ahead, given to you. Shields don't stop him.
  `scripts/rob_e.gd`.
- **SEISMIC SLAM** change: a slam knocks away a Drone Attack or Rob-E coming
  for you if it's within the slam's reach (sparks, flies off). Otherwise
  unchanged.
- AI: hammer at someone ahead in reach; bee on a straight; Rob-E when
  someone ahead holds an item; slam also when a drone / Rob-E is near.
- Races only, offline only for now, Demo too; twice as likely as old items.
  Stand-in icons from the models. Test: `tools/tests/weapons_batch3_test.gd`.
- Left: Spotlight Shy, Springy.

## Phase 5 batch 3 fixes (Rauel's 40 answers, Nov 18 afternoon)
- **Hammer of Tyrone:** the dust and cracks are gone. The road itself rolls:
  one big hump (~3 m high, ~12 m long) rises fast, rolls ~80 m in 2 s along
  the track edge to edge (fitted to each road's width, hugging bridges and
  ramps, skipping gaps) and sinks at the end. It's the track's own road
  surface (same material and lane lines; a plain road colour where the route
  isn't a built road). Solid for everyone: racers it rolls into on the road
  ride up, are thrown and spin (once each; shield stops it); a car catching
  it from behind (yours too) bumps over with a little air; cars in the air
  are left alone. A deep rumble travels with it; cameras near it shake.
- **Bees Knees:** soft, gently pulsing gold glow over the bee plus a gold
  light; ~12 m of gold and honey-orange sparkle dust from its wings; a gold
  burst on start, end and each hit; leans into the stick; follows the
  road's slope; louder buzz. Still 2x a car.

## Phase 5, last batch (Rauel's 40 answers, Nov 18)
- **SPOTLIGHT SHY** (`spot`): a sky-wide white flash (every player's screen
  flashes and fades) with a huge light-switch click and hum (made in code).
  Every other racer, anywhere, shrinks to 1/3 size and 1/3 speed (top and
  boost) for 2.75 s: their item (and any circling three) is lost; steer
  and drift only, no items; grinding racers fall off; airborne / titan-jump
  racers shrink too (same path). Safe: the bee, Battery Surge, Track-Sus.
  Nothing else stops it. A full-size car driving over a small one squashes
  its model flat (stopped, 3 combs dropped, a squish made in code) until it
  pops back to size (with a pop). `RCCar.shrink_down`, `Weapons.spotlight`.
- **SPRINGY** (`spring`): only from the ground. A big metal coil pops out
  under the car (made in code) with a cartoon boing (made in code), and the
  car jumps about 20 m up and forward with a speed-pad boost. Normal air
  control and tricks; shortcuts over walls are the fun. While in a Springy
  jump the ground attacks miss: Top of Doom, Da Bomb's blast, the hammer's
  road roll, gum drops, Seismic Slam. Landing: only the trick burst (if
  tricks). `RCCar.spring_jump`, `Weapons.spring_coil`.
- AI: Spotlight Shy when not in the top 3 (else after 25 s); Springy to dodge
  a ground attack coming (top closing in, bomb about to blow, road roll
  coming), else on a straight after ~15 s.
- Twice as likely as old items. Stand-in icons drawn in code (bulb, coil).
  Test: `tools/tests/weapons_batch4_test.gd`.
- All 14 new weapons are in. Rauel: more changes before the six builds.

## QOL and HUD (Rauel's 40 answers, Nov 18 evening)
- **Spotlight Shy:** 5 s; a squashed racer is flat ~1.5 s, then small again;
  growing back comes in three little steps (0.55, 0.78, full).
- **Hammer of Tyrone:** the road roll starts ~20 m ahead, only ever rolls
  forward (the race's way round), at ~80 m/s for 17% of a lap. Racers it
  rolls into: thrown + spin; anyone catching it from behind bumps over it.
- **Countdown drone:** one for everyone, over the middle of the road above
  the start line (same size as before), flies up and away at GO.
- **Lap drone:** shows the lap you're starting ("LAP 2/3", then "FINAL LAP"
  with 3/3), matching the HUD.
- **HUD (races):** "LAP 1/3" just above the boost meter; the times box only
  in Time Trial; the place big (96 px) in the lower right, left of the
  minimap, bottoms lined up. The driver portrait stays.
- **Two item slots (players and bots):** small 2nd slot in the top-left
  corner, big 1st slot to its right. Fire uses the big one; when it's used
  up the 2nd moves up (still rolling if it was; a circling three starts
  circling then). A box: big slot if empty, else the small one (replacing
  what's there). Circling threes in the big slot don't block boxes. The 2nd
  slot rolls too. Dump drops the big one. Spotlight Shy empties both. Never
  the same strong item in both slots. Rob-E's loot goes to a free slot.
- **Item odds** (`scripts/item_odds.gd`; online keeps the older table):
  tiers by share of the field (six racers: 1st, 2nd, 3rd, 4th, 5th-6th);
  gap to 1st blends CLOSE (<=15 m), MID (120 m) and FAR (>=250 m) rows;
  strong items (Drone, Track-Sus, Surge, Bees Knees, Spotlight, Rob-E,
  Golden Espresso) only after 30 s; Triple Top, Cold Shot, Wrenching It
  after 20 s; one Drone Attack at a time + 20 s between; one Spotlight per
  25 s. "A or B" lines split evenly. Rauel gave every CLOSE row and the
  5th-6th FAR row; the other rows are filled in following his rules and
  are in the file for him to tweak. The unfinished plant and eight-item
  entries are left out (their share re-spreads).
- **New items:** GUMDROP (`gum1`, a single gum drop: trails you, then throw
  it ahead or drop it behind) and GOLDEN ESPRESSO SHOT (`gold`: ~7.5 s of
  unlimited espresso boosts from the first use, a glowing gold mug on the
  roof). Stand-in icons drawn in code.
- Test: `tools/tests/item_slots_test.gd`.
