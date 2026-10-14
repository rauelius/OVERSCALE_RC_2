# Story Mode open world: handoff for the session that builds it

Written Oct 14, 2026 by the asset session, from Rauel's notes. It's also in the Claude project as `claude/open-world-handoff.md`, and the story notes are in `claude/story-mode-ideas.md`. Read `AGENTS.md` first.

**Status:** an idea Rauel is exploring, not a commitment.
- Work on the branch **`open-world`**.
- Nothing goes to `main` without Rauel's OK.
- Ask him before changing game rules, physics feel, saves, names or scope.
- When a job is done, the asset session will check it for Rauel.

---

## 1. What Rauel decided

**Story (his own, still being written; the old Nutmeg Circuit story in the project is only a placeholder):**
- Ernesto Viento, Anthony's father, wants Anthony to prove he can run a complex tournament before he lets him run a Cannonball-style race across the United States.
- So Anthony runs one in a **1/18-scale Connecticut**.
- Every racer is invited and offered **$1 billion** to win, except **Snakes**, who just shows up.

**The world:**
- **Scale:** a 1/18-scale Connecticut. It is not the full state at real size.
- **Levels:** each level is reached in the town it's based on. Neo Canada goes in an obscure part of the state; the Quiet Corner in the northeast was suggested.
- **Driving:** it should feel like the Racing section.
- **Loading:** between cities you drive through **underground spirals and loop-de-loops** while the next city loads (for example with `ResourceLoader.load_threaded_request`).
- **Map data:** use free data and credit its makers.
  - Public domain: USGS elevation (3DEP) and water (NHD), and the US Census road and town-boundary files (TIGER/Line).
  - OpenStreetMap is ODbL, which isn't on Rauel's licence list (CC0, public domain, CC BY, CC BY-SA), so ask him first.

**Breaking up long drives:**
- **Night events.** For example, UFOs flying over and trying to abduct drivers, using the existing UFO (`scripts/ufo.gd`, from Captain Kidd; test: `tools/tests/ufo_test.gd`). Rauel will think of more.
- **NPC challengers.** Other drivers challenge you while you drive, as a **point-to-point race**. This is meant to become the **online mode** later, with the NPCs replaced by real players, so keep the challenge logic separate from who the opponent is.
  - `RaceManager`, `AIDriver` and `RoadPath` are the place to start. Check how far they already support point-to-point races; Elm City Spiral used to be one.

**Destruction (from Constructive Destruction):**
- Buildings and objects should **take a few hits** before they break.
- **No destructible environments in Battlesville**, at least for now.
- Rauel may bring the **Battlesville combat engine into Story Mode for boss fights**.

**Names:**
- The collectible called "RDUs" in Constructive Destruction becomes **Cresponium**.
- Constructive Destruction's levels were only a place to test the physics. Nothing of the game it resembles is to be copied.

**Flying (from Sky High):**
- Rauel wants **the plane movement he tested** carried over, so he can build on it.
- That is the shooter test's ship: `scripts/shooter/rail_ship.gd` and its controls in `shooter_input.gd`, in `rauelius/sky-high`.

---

## 2. What was checked (Oct 14)

### Sky High (`rauelius/sky-high`, public; read access only from here)
- It is a copy of Pocket Racing's code from Oct 12 (commit 9414bbb), so its scripts fit this project.
- **The plane is a rail ship.** It moves inside a box around a rail, and the level carries it forward. It can't turn, climb freely or land. The feel numbers are at the top of `rail_ship.gd`:
  - slide speeds `MAX_V`, `ACCEL`, `BANK_X`
  - roll `ROLL_TIME`, `DOUBLE_TAP`
  - lasers and bombs
  - the boost/brake meter
- **For the open world it needs a free-flight version** that keeps that feel and the same buttons, but adds steering. Ask Rauel how it should turn and climb, because the rail did that for him in the test. Sky High's own plan has a free-flight plane prototype (job 2b) that hasn't been built yet.
- **Assets:** the ship model `assets/aircraft/gasb_four.glb` is CC BY 4.0 (Carletto73, Thingiverse); keep its credit.
- **Not for release:** Sky High's notes mark the shooter test as private. Carry over the movement and controls only, not its level or enemy designs.

### Constructive Destruction (`rauelius/Constructive_Destruction`, private)
- **Instructions:** its `INTEGRATION.md` was written for exactly this: which scripts are the engine, the callbacks the game must provide, collision layers, and tuning knobs.
- **The engine** is `fracture_structure.gd`, `fracture_chunk.gd` and `cannon_ball.gd`. `rigid_vehicle.gd` and the mechs are its own vehicles. Pocket Racing's car (`RCCar`, a CharacterBody3D) stays as it is.
- **Physics engine.** It was built on **Jolt** at 120 physics ticks. Pocket Racing uses **Godot's own physics** at the default 60. Its own tests, run headless in copies of the project, gave:

  | Run | Jolt | Godot physics |
  |---|---|---|
  | Self-test | 104/104 | **102/104** |
  | Level validation | 48/48 | 48/48 |

  - The two failures are the bulldozer pushing a TNT crate, not buildings breaking. So **Pocket Racing should not need to change physics engine.** Changing it would change the feel of every mode, so don't, without Rauel.
  - **Not tested yet:** 60 ticks instead of 120, the frame rate, and split screen.
- **Scale:** it works in real metres (3 m a floor). Next to Pocket Racing's 1.9-unit car at 1/18, buildings need shrinking to about **0.42**, and then the strength and energy numbers retuned. Its notes warn that scale changes suspension, reach and demolition energy together.
- **"A few hits":** that's tuning in `queue_vehicle_impact`, and the strength or energy in `apply_energy`. Decide with Rauel what counts as a hit: a ram at speed, a weapon, or both.
- **Its asset files have no recorded source:**
  - 7 vehicle GLBs and 16 WAVs.
  - One model is named `atv_assault_benchy`. If it's based on 3DBenchy, that model is (I believe) no-derivatives licensed, which Rauel's rules don't allow.
  - **Don't bring any of these files over** until Rauel says where they came from. The destruction code doesn't need them.
- **Names:** its machine names follow another game closely, which is fine inside a test project only. Rename anything that comes over, and use **Cresponium** for the pickups.

### Not accepted
- The **video animation package** (Oct 14) was **not added**. Its dances were captured from YouTube compilations of another company's game emotes, and its face clips from someone else's face-rig demo. Its tools are CC0 and fine to reuse on footage Rauel owns.

---

## 3. Scale: the numbers

The car is 1.9 units long with a top speed of 32 units/s. A 1/18 car in a 1/18 state drives the true distances. At flat-out top speed, without stops:

| Trip | Time |
|---|---|
| Meriden to Hartford | about 7 min |
| Meriden to Mystic | about 19 min |
| Greenwich to the northeast corner | about 40 min |

That ground is about 100 times all the current tracks put together. The option raised with Rauel was to keep roads, buildings and trees at 1/18 but **shorten the gaps between towns** (for example ×10, about 4–5 minutes corner to corner).

Beyond about 10,000 units from the origin, floating-point precision starts to show (jitter). A full-distance map would need the world moved back under the car, or a double-precision engine build.

**Build the test map so both versions can be driven, and let Rauel choose.**

---

## 4. Suggested jobs (one per session; weights as in AGENTS.md)

1. **Rough test map (medium).**
   - Real terrain, coast, rivers and the highways (I-95, I-91, I-84, Route 8, the Merritt Parkway) from the public-domain data.
   - A rough Meriden.
   - The car driving as in Racing.
   - One loading tunnel (spiral or loop) that loads the next area in the background.
   - Timed drives between towns at the two scales.
   - Credits for the data.
2. **Destruction (medium).**
   - The engine scripts, shrunk to RC size.
   - A few breakable buildings in test Meriden that take a few hits.
   - Frame rate measured with 1–4 players in split screen.
3. **Flying (medium).** A free-flight version of the Sky High plane's movement and controls, after Rauel says how it should turn and climb.
4. **Drive breakers (light to medium each).**
   - The night UFO event.
   - One NPC point-to-point challenge, with the challenge logic separate from who the opponent is.

**At the end of each job,** tell Rauel:
- what you checked
- what you couldn't check (playing with a controller)
- what you changed outside the open-world folders
