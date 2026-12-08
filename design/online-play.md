# Online play (Oct 16)

Racing against other people, each on their own computer with their own
screen. Today it runs over a home network (LAN). Steam can replace the
connection later; the race code doesn't change.

## For players

Main menu > **Online** > pick a driver and car > lobby. (Oct 17, Rauel:
online moved out of Racing to the main menu, so everyone is connected
before a mode is picked; the host picks the mode. Only Racing plays online
so far; the lobby's MODE row says the others are coming.)

- **Host a game**: this computer runs it. Pick the mode (Racing), the track
  and how many AI racers fill the grid (up to 8 cars, up to 4 players), then
  **Start race**. The lobby shows this computer's address in case the others
  can't see the game.
- **Join a game**: games on the network show up in a list. If one doesn't,
  type the host's address. After 6 s with nothing found, the screen shows
  the Windows Firewall steps.
- After the race the host picks **Race again** (same track, everyone) or
  **Back to lobby** (to change track). Players can **Leave game**.
- Over the line before the others (Oct 18, Rauel): after 3 s the camera
  goes to the ones still racing, TV style (the replay's cameras: chase, low
  beside, leading, trackside, two-shot). Other players first, then the AI.
  Left / right changes racer; the right stick swings the chase camera. When
  the racer you're watching finishes, it moves on. The results come up when
  the host calls the race.
- Pause opens the menu but doesn't stop the race (the others keep driving).
- Everyone needs the same build (and Demo only plays with Demo).
- Windows asks the first time whether Pocket Racing may use the network:
  allow it, on **Private and Public** (Windows often marks home Wi-Fi as
  Public; allowing Private only blocks it). UDP ports 24690-24692. Already
  answered? Windows Security > Firewall & network protection > Allow an app
  through firewall > Pocket Racing: tick both.

## How it works (scripts/net/)

- `net.gd` (autoload `Net`): ENet host/join on UDP 24690. Finding games,
  two ways (Oct 17, after Rauel's wife's computer saw nothing): the host's
  once-a-second beacon on UDP 24691, sent to 255.255.255.255 AND to each of
  its networks (x.y.z.255; Windows sends the general broadcast out of one
  network card only, often a VPN's or a virtual machine's); and the joiner
  asking "overscale-rc-2?" on UDP 24692, which the host answers directly
  (Windows lets a reply in even when it blocks the beacons). Test:
  `tools/tests/net_discovery_test.gd` (ROLE=host / ROLE=join); the lobby (players, track,
  AI count); the host's clock (clients ping it to line up the start); the
  version check. All messages go through the host. Its RPCs live there
  because every computer has `/root/Net`.
- `net_race.gd` (`NetRace`, added by the RaceManager in an online race):
  - Each car has an id: its grid slot in `Net.roster`, which the host sends at
    the start. Each computer builds the same grid.
  - Each computer drives its own car; the host also drives the AI racers.
    Owned cars are sent 30 times a second (23 floats each: position, rotation,
    body tilt, speed, steering, flags, velocity, lap progress, finish time).
  - The other cars are puppets (`RCCar.net_puppet`: physics off). They are
    shown 85 ms behind, sliding between messages, and carried on along their
    velocity for up to 0.25 s if a message is late.
  - Lap counting: each computer counts its own car's checkpoints and laps.
    Places come from the progress each computer reports.
  - Items: using one sends an event; every computer launches the same thing
    from the same spot (`Weapons.use(car, aim)`). A drone or top goes for the
    target the user's computer picked (`Weapons.forced_target`).
  - Hits: each computer decides what hits its own car. A hit on a puppet does
    nothing (`take_hit`, `slip`, `beam_hold`, `get_gummed`, `get_repelled`
    return early). A puppet's Track-Sus or Battery Surge still knocks the
    local car, through `net_puppet_tick`.
  - Bumps: you get your own shove; the other car's shove is sent to its
    computer (`NetRace.send_bump`).
  - Start: each computer finishes its intro and says it's ready. The host then
    sends GO as a moment on its own clock, so everyone's countdown ends
    together. If someone isn't ready after 30 s, it starts anyway.
  - End: the host calls it. That's when every player is over the line, or 30 s
    after the first player finishes once every AI racer is in. A player who
    leaves drops out of the race (but stays in the results if the race is
    already over).
- `net_lobby.gd` / `scenes/net_lobby.tscn`: the lobby screen.
- `scripts/race_spectate.gd` (RaceSpectate, Oct 18): watching the others after
  you finish. Live, so only shots that don't need to know what's next; the
  trackside camera goes down the road along the track's route. RaceManager
  starts it SPECTATE_AFTER (3 s) after your finish (`NO_SPECTATE=1` turns it
  off) and stops it in `_finish()`.
- Untouched offline: solo races, split screen, Grand Prix, time trials. Every
  online branch checks `Net.racing()` / `car.net_puppet`.

## BattlesVille online (Nov 7, part 1 of 3)

- The lobby's MODE switches between Racing and BattlesVille (`Net.settings`:
  mode, arena, bots); BattlesVille > Online opens the lobby on it
  (`Net.next_mode`). `Net._make_battle_roster()`: the players, then computer
  cars, four at most (one per corner).
- `scripts/net/net_battle.gd` (NetBattle), added by `BattleManager._build_online()`:
  the same snapshot pattern as NetRace (each computer sends its own cars,
  the host its computer cars, with health and the special meter); puppets
  slide DELAY behind. Puppet rigs take no damage, stuns or falls here
  (`BattleRig` checks `car.net_puppet`).
- Wrecks and comebacks: the owner decides and sends "wrecked" (lives, out)
  and "revived" (where); the others call `BattleRig.net_wreck()` / `revive()`.
  Only the host calls the end ("over" with the cars left; `_check_over()`).
- Start: everyone's arena in, then the host's "countdown" (as in a race).
  Results: host Rematch (`Net.start_race()`) or Lobby; the others wait or
  leave. Pause opens a small menu (Resume, Back on your wheels, Leave); the
  game doesn't stop. Online wins don't count toward records or Demo unlocks.
- Part 2 (Nov 7, built): every shot, missile and mine a car fires goes out
  ("shot": kind, where, velocity, damage, turn rate, homing target;
  "mine": where; `BattleShot.fire()` / `BattleRig.fire_weapon()` send them)
  and the other computers fly a copy from that car. Each computer hurts only
  its own cars (puppets take no damage), so the copy that hits a car on its
  own computer is what counts: the victim's computer decides, as for racing
  items. Damage dealt is shared twice a second ("dealt") so the results
  agree; kills come with "wrecked". Rams: each side hurts its own car.
- Part 3a (Nov 8, built): specials. The owner sends "special" (car, which
  special) and every computer runs `BattleSpecials.fire()` from that car
  (`BattleRig.net_special()`); each lets it hurt, stun, slow, confuse or
  drain only its own cars (the rig ignores all of these on a puppet), so
  again the car's own computer decides. Shots a special fires itself (Mr.
  E's missiles, Vincenzo's turret) aren't sent (`BattleShot.net_quiet`):
  every copy fires its own. Noah's giant landings go as "landing". A car's
  status (stun kind and time, invincible, slowed, confused, homing, giant,
  size) rides in the snapshot (STRIDE 30) and shows on the puppet
  (`BattleRig._puppet_status`).
- Part 3b (Nov 8, built): crates and hazards. Crates: the host decides
  (`BattlePickup._on_body` asks through `NetBattle.ask_pickup()`: "want" to
  the host, which checks it's still there and sends "took" with the car and
  a weapon crate's weapon; every computer hides it for the same time, and
  only the car's own computer gives it the goods). Crates are matched by
  position. Timed hazards (Flurry Ridge's avalanches, the Fire Walk and
  fires, the firework rack, the teacups, the mudslide; group
  `battle_net_sync`) hold still while the arena loads
  (`BattleManager.hazards_hold`, set by Net) and all start at GO, the random
  ones from the host's seed (`Net.settings.seed`), so they go off within a
  frame or two of each other. Hazards set off by a car nearby (fuel cars,
  weak floors) go off on each computer from the cars it shows; each hurts
  only its own cars, as always. Hartford's lightning is only for show, on
  each computer's own dice.

## Basher Park Online Hang-Out (Nov 8)

- Rauel's rules (the same as the local Hang-Out, `scripts/stunt/stunt_hang.gd`):
  any park, five minutes, Free Play scoring, letters and laptops off, ghost
  cars, results ranked by score, nothing saved. Up to 4 players, no
  computer players. MODE "BASHER HANG-OUT" in the lobby (`Net.settings`:
  mode "basher", park); Basher Park > Online Hang-Out opens it there.
- Each computer runs its own player's run with its own StuntManager (the
  same code as solo: tricks, score, clock, the park's edge). `scripts/net/
  net_hang.gd` (NetHang, added by StuntHang) sends where its car is with its
  score and combo; the others' cars are ghosts (collision layer and mask 0,
  physics off) slid DELAY behind, with name tags. The host's "countdown"
  starts every run; each clock runs from the host's GO. At the end each
  sends "final" (score, best combo); the results wait for everyone's (or
  FINAL_WAIT s). Host: Rematch or Lobby; pause is a small menu (Resume,
  Reset the car, Leave) and the game goes on.

## Wheel-Ball online (Nov 8-9: 1v1, teams, then contact)

- MODE "WHEELBALL" in the lobby (`Net.settings`: mode "soccar", wb_arena,
  wb_size 1-3, wb_skill 0-2); Wheel-Ball > Online opens it there. Up to 6
  players (`Net.WB_MAX_PLAYERS`; the other modes 4). Each player picks their
  team in the lobby (YOUR TEAM: `Net.want_team`, the host checks it fits);
  a new player joins the smaller team; a smaller match moves players over
  where there's room (`_fit_teams`). Start needs 2+ players and every team
  within its size. `_make_wb_roster`: each team's players, then computer
  players (peer 0) for its spots left. Nothing is saved.
- Part 2: the host's SocManager drives the computer players (SocAI at the
  lobby's level) and NetSoc sends them in its snapshots; they're puppets on
  the joiners. The host relays each joiner's car to the others.
- `scripts/net/net_soc.gd` (NetSoc, added by SocManager): each computer
  drives its own car and sends it every physics tick (with the rig's dodge,
  supersonic, carry and static charge, and its boost); the other's car is a
  puppet (no AI, rig quiet) shown DELAY (0.035 s) behind. The HOST runs the
  ball, the clock and the score: its snapshots carry the ball (BALL_ID 99:
  where, velocity, spin, carrier, last touch, the clock, zero ball,
  overtime, frozen). The joiner's ball is frozen and follows the host's,
  run forward along its motion to now (BALL_DELAY 0). The host's events:
  "kickoff" (GO at a host time, the score), "goal" (team, points, scorer,
  score), "time_up", "overtime", "over"; the joiner's SocManager plays them
  (net_kickoff, net_goal...) and never decides any itself. Start: everyone
  "ready", then the host's first kickoff. Someone leaving a 1v1 ends it.
- Part 3 (Nov 9): contact. Whoever's computer drives the hitting car
  decides (a car only bumps into things on the computer that drives it).
  - Supersonic tackles: SocManager._check_demos as offline, then "car_tackle"
    (victim, by) to the others; the victim's computer slows it; elsewhere
    its doors open and smoke from its snapshots (rig bit 8, tackled).
  - Tackling the ball's carrier: the roll is the hitter's computer's. A
    joiner sends "fumble_ask" to the host, which knocks the host's ball
    loose (if that car still has it) and sends "fumble" (the message and the
    crowd everywhere). The host's own hits send "fumble" straight away.
  - Carrying: the host's ball decides; its record's carrier tells each
    joiner (`NetSoc.carrier_id`, `SocManager.carrier_car()`); their own car
    carries while it says so and loses its charge when it lets go. The host
    no longer takes a joiner's "carrying" from its snapshots.
  - A joiner's pass ("fling") and sonic boom ("boom") go to the host's ball
    (SocBall.fling / shockwave ask `NetSoc.ball_action`); a boom's gust
    pushes each computer's own cars.
  - Bumps: a car hitting another computer's car sends "bump" (NetRace's);
    NetSoc now shoves its own car with it.

## Online Music Battle (Nov 9)

Music Lounge > Music Battles > Online Music Battle (or MODE in the lobby).
The host picks the SONG (those open in Music Battles on the host), the
DIFFICULTY and COMPUTER PLAYERS; 2-4 seats in all (`Net._make_music_roster`).
`Net._load_track` sets RhythmSession (battle_mode, song, difficulty, the
seats in roster order) and loads Music Battles' scene; `RhythmBattle` adds
`NetRhythm` (scripts/net/net_rhythm.gd) when `Net.music_battling()`.
- **Your screen:** your highway full size; every other seat a panel down the
  right (`RhythmBattle.NetPanel`). Their highways exist but are hidden, with
  their viewports off; attacks still land on them, so every screen agrees
  who's under attack (the spotlight skips them).
- **Who plays what:** each computer judges its own player's notes; the host
  plays the computer players. Each sends its seats' numbers ten times a
  second (score, combo, boost meter, boost on, picking a target and whom,
  accuracy; `NetRhythm.STRIDE`).
- **Start:** "ready" when loaded; the host sends "start" (host time,
  1 s ahead); each starts its count-in then, shortened by however late its
  frame came, so every song's first beat lands at the same moment.
- **Attacks:** "attack" [target, by, level] from the attacker's computer;
  every computer plays it on its copy of the target (the target's own on
  their highway).
- **The end:** each computer's song ends on its own; "final" [seat, score,
  accuracy] for its seats; the results wait for everyone's (6 s at most).
  The host picks Rematch or Lobby. Pause only opens a menu. Nothing is saved.

## Tests

- `tools/tests/net_race_test.sh`: a host and joiners (copies of the game on
  one computer) race on autopilot. It compares every copy's finish times and
  places, checks the puppets move smoothly, and fails on script errors.
  Options:
  - `JOINERS=2`: three players.
  - `FORCE_ITEM=dart,balloon,gum,top,drone,slam,tornado,surge,sus,shield`: every item.
  - `LEAVER=1`: a joiner quits at 15 s.
  - `AGAIN=1`: the host picks Race again.
  - `NET_LAG_MS=30 NET_JITTER_MS=30 NET_LOSS=0.05`: a bad Wi-Fi connection.
  - `JOIN_PACE=0.3 LAPS=2`: the joiners drive slowly, so the host finishes
    first and spectates (its results JSON lists the cameras used,
    "spectate"). Run a copy with a display and `SHOTS=<folder>` for pictures.
  A joiner now waits for every car's time (up to 10 s) before quitting, and
  the host 14 s (Oct 18: one left at 2 s and missed an AI car's time).
  All passed on Oct 16 (Backyard Canyon and Dirt Stadium).
- `tools/tests/net_battle_test.sh` (Nov 7): an online BattlesVille match
  (`ARENA=rooftop BOTS=2 JOINERS=1`). Each copy wrecks its own cars on a
  timer until only the host's is left; every copy must agree on the winner
  and every car's lives, and the puppets must move smoothly. `FIGHT=1
  LIVES=2` (part 2): no timer, the cars fight it out across computers; every
  copy must agree on the winner, lives, kills and damage. Passed Nov 7 with
  two and three players (about 4 minutes each).
  `SPECIALS=1 LIVES=20 WRECK_AT=95` (part 3a): each copy's car drives up to
  another and fires all 21 specials, 4 s apart; every special must go off on
  the other copies, some must hurt cars across computers, and a status must
  show on another computer's car. Passed Nov 8.
  Part 3b: every run also compares crates taken and, for each timed hazard,
  the moments it changed state (host time). Passed Nov 8 on Daffodil (worst
  0.02 s apart), Flurry Ridge (0.02 s), Trailer Park and Hightmein Museum
  (0.07 s), with `FIGHT=1 LIVES=2 ARENA=<id>`.
- `tools/tests/net_hang_test.sh` (Nov 8): an online Hang-Out (`PARK=airport
  RUN_SECONDS=40 JOINERS=1`); each copy drives about and banks combos; every
  copy must start and end together, agree on every score and the order, and
  see the others' cars as smooth ghosts. Passed with 2 and 3 players.
- `tools/tests/net_soc_test.sh` (Nov 8): an online Wheel-Ball 1v1
  (`ARENA=trinity_stadium`). Both drive at the ball; the host shoots it into
  Orange's goal twice, then cuts the clock. Both must start together and
  agree on the score and goals; the puppets must be smooth with no AI; the
  joiner's car must touch the host's ball; and the joiner's ball must stay
  near the host's at the same moment. Passed Nov 8: median 0.19 m, 95%
  0.70 m apart (0.10 / 0.59 m with `NET_LAG_MS=20 NET_JITTER_MS=10`).
  Part 2: `SIZE=2 TEAMS=0,0` (two players on Blue, two computers on Orange),
  `SIZE=3 JOINERS=2 TEAMS=0,1,1` and `SIZE=2 JOINERS=3 TEAMS=0,1,0,1`; every
  copy must have the same line-up, each team full, the host's computer
  players puppets elsewhere. All passed Nov 9.
  Part 3: in every run the host hands the first joiner's car the ball, the
  joiner passes it on (its powerslide button), the host carries it, the
  joiner hits the carrier (a sure knock-loose), then the joiner's
  supersonic hit tackles the host's car. Required in a 1v1; with computer
  players on the field they're only reported (they tackle and poke the ball
  loose too). Passed Nov 9: 1v1 (twice), 2v2 with 1 player, 3v3 with 4.
- `tools/tests/net_rhythm_test.sh`: Online Music Battle. A host and joiners
  (JOINERS, CPUS) play the lobby's first song, ended early at CUT seconds;
  each plays its notes (nine in ten), joiner 1 boosts and attacks the host.
  Checks: the songs start together (0.1 s), every screen's results are the
  same, the attack reaches the host's highway and the other screens, one
  panel per other seat. SHOT=1 draws the host's screen (xvfb) and saves it
  (then the start isn't timed: software drawing runs a few frames a second).
  Passed Nov 9: 1 joiner + 1 CPU, 2 joiners + 1 CPU, 3 joiners.
- `tools/tests/music_battle_split_test.gd`: split-screen Music Battles still
  play (columns, computer players scoring and attacking).
- `tools/tests/net_lobby_shots.gd`: lobby screenshots (racing, BattlesVille, Hang-Out, Wheel-Ball, Music Battle).
- `tools/tests/net_puppet_shots.gd`: a remote car on a joiner's screen (made-up
  messages, no second computer).

## Not yet

- Steam (lobbies, invites, relay servers for play outside the house): needs
  the Steamworks app and the GodotSteam add-on. Swap `host()`/`join()` for
  Steam's and keep the rest.
- Split screen plus online on one computer (one player per computer for now).
- Lag compensation for far-away players: fine on a LAN; over the internet,
  contact between cars will want prediction.
