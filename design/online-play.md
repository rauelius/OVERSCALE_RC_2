# Online play (Oct 16)

Racing against other people, each on their own computer with their own
screen. Today it runs over a home network (LAN). Steam can replace the
connection later; the race code doesn't change.

## For players

Racing > **Online Race** > pick a driver and car > lobby.

- **Host a race**: this computer runs the race. Pick the track and how many
  AI racers fill the grid (up to 8 cars, up to 4 players), then **Start race**.
  The lobby shows this computer's address in case the others can't see the game.
- **Join a race**: games on the network show up in a list. If one doesn't,
  type the host's address.
- After the race the host picks **Race again** (same track, everyone) or
  **Back to lobby** (to change track). Players can **Leave game**.
- Pause opens the menu but doesn't stop the race (the others keep driving).
- Everyone needs the same build (and Demo only plays with Demo).
- Windows asks the first time whether Pocket Racing may use the network:
  allow it on private networks (UDP ports 24680 and 24681).

## How it works (scripts/net/)

- `net.gd` (autoload `Net`): ENet host/join on UDP 24680; a once-a-second
  broadcast on UDP 24681 so joiners find games; the lobby (players, track,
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
- Untouched offline: solo races, split screen, Grand Prix, time trials. Every
  online branch checks `Net.racing()` / `car.net_puppet`.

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
  All passed on Oct 16 (Backyard Canyon and Dirt Stadium).
- `tools/tests/net_lobby_shots.gd`: lobby screenshots.
- `tools/tests/net_puppet_shots.gd`: a remote car on a joiner's screen (made-up
  messages, no second computer).

## Not yet

- Steam (lobbies, invites, relay servers for play outside the house): needs
  the Steamworks app and the GodotSteam add-on. Swap `host()`/`join()` for
  Steam's and keep the rest.
- Battlesville, WheelBall and Basher Park online.
- Split screen plus online on one computer (one player per computer for now).
- Lag compensation for far-away players: fine on a LAN; over the internet,
  contact between cars will want prediction.
