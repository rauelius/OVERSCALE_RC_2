# Nov 19: the charged-launch animation (Rauel's 40 answers)

Rauel: "Keep the RC car anchored to the starting grid while the engine makes it tremble and rock in small, tight movements. Let the body follow that vibration so the vehicle feels like it's holding back its true power. At GO, transition sharply into forward acceleration, with the exhaust burst emphasizing the release."

**Looks and sound only for the player: the reward (full meter, 85% top speed, the long boost) is unchanged.** Races only (Grand Prix, Arcade, Story, online). Not the Finale's Ernesto. Code: `scripts/launch_fx.gd` (a child of each car), `CarEffects`, `ChaseCamera`, `RaceManager`.

## While charging (gas at "3" and held)
- **The old tail swing is replaced** by a tight tremble. The wheels stay on the ground; only the body moves.
- **Steady rear squat:** the rear sinks 1–2% of the car's height, about 0.5–1° nose-up. It eases in as charging starts, and the rocking happens around it.
- **The motion layers**, each building from the low end to the high end through the charge:
  - **Front-to-back rocking (pitch):** ±1–2° at 2.5 Hz. The nose lifts as the rear settles, then dips as the rear rebounds.
  - **Vertical tremble:** ±0.25–0.5% of the car's height at 10 Hz, rising slightly with the charge.
  - **Side-to-side (roll):** ±0.3–0.7°, weaker and less regular than the pitch.
  - **Left/right (yaw):** 0–0.2°, almost invisible.
- **Rear wheels:** they keep spinning in place.
- **Effects:**
  - Hot spots around the exhaust with a subtle pulse.
  - Short, intermittent exhaust flickers.
  - Only occasional tiny sparks near the rear tyres.
  - All of these build slightly, leaving a clear jump at GO.
- **Sound:**
  - A rising rev from the engine idle → low → mid loops, crossfaded, driven by the charge (not by speed).
  - Pitch and volume rise modestly, with headroom left for the launch.
  - Near full charge (the last 20%), a ±1% pitch flutter at 6–8 Hz, a little irregular.
- **Camera (local players only):**
  - None early in the charge.
  - At full charge, about ±0.5–1 px vertical at 8–12 Hz, blended in with the charge.
  - No camera roll.

## Letting go before GO
- The gameplay charge drops at once. Then:
  - the tremble fades over 0.1–0.15 s;
  - the rev falls to idle over 0.2–0.3 s;
  - the squat relaxes over 0.2–0.25 s with one tiny rebound;
  - the wheelspin stops over 0.15–0.25 s;
  - the flickers stop spawning.
- Pressing again during the settle blends back in.

## Gas too late to charge ("2" or "1")
- A brief rev, then a tiny body shudder easing into a light vibration while held. A faint exhaust puff.
- No squat, no wheelspin, no charge flames, no burst.
- At GO: a normal start, unless it lands in the perfect-start window.

## At GO, charged
- **Body:**
  - In the first 3–5 frames, a 2–3° nose lift and the deepest rear squat.
  - Over the next 8–12 frames, it returns toward the driving pose.
  - Over the last 5–7 frames, one tiny rebound.
  - About 0.3–0.4 s in all, with no hold at the peak. Acceleration starts at once.
- **Exhaust burst:**
  - Frames 2–3: a bright flash at each exhaust, white-yellow core, orange edges.
  - Frames 6–10: a pointed flame 2–3× the length of the charge flickers, base attached and tip fluttering, breaking into a few embers.
  - Frames 10–15: narrowing into the normal boost flame for the rest of the boost.
  - Orange-yellow throughout.
- **Smoke:**
  - A short grey exhaust puff that fades.
  - Pale rear-tyre smoke from both rear contact points during the wheelspin, continuing briefly after GO and stopping when the tyres grip. It's left in world space, rises a little, and fades over 0.4–0.7 s. Dust on dirt.
- **Sound:**
  - The boost-start sound carries the impact.
  - The rev ends its flutter and goes into acceleration, with a tiny pitch dip then a rise.
  - A short exhaust bark (made in code if none fits).
  - A faint tyre chirp 0.05–0.12 s after GO (soft scuff on dirt).
  - The engine ducks under the boost sound.
- **Camera (local players only):** stops the charging shake. A 5–10 cm backward kick, out in 0.04–0.06 s and back in 0.15–0.2 s, with no bounce.

## Perfect start (gas within 0.3 s of GO, no charge)
- A crisp pop: half the flame length, a bright core and minimal glow, 0.1–0.15 s.
- A 1° nose lift that settles in 0.15–0.2 s.
- A lighter boost-start sound.
- A camera kick at half the distance.
- No tremble, no sustained squat, no tyre smoke.

## Bots
- **Mix:**
  - EZPZ: 20% charge, 30% perfect start, the rest ordinary.
  - Tuff-E: 40% / 30%.
  - Freakin Hard: 60% / 30%.
  - Random each race. Chargers get the charged-launch boost.
- **Bosses** (Story boss races, St. Germain) always charge and get the boost. Ernesto doesn't.
- **Timing:** each charger starts at a different moment with a different intensity, so they aren't in sync.
- **Shared rules:** the same animation as the player, with fewer particles far away. No camera effects.
- **Perfect starts:** bots that get one show the same small pop.

## Distance (from the camera; blended, not switched)

| Distance | Particles | Body |
|---|---|---|
| Under 25 m | full | full |
| 25–50 m | down toward 50% | squat kept, tremble reduced |
| 50–80 m | only the GO flame/pop | launch pitch kept, tremble fades out |
| Beyond 80 m | no charging particles; a simple launch flash | normal |

Phone-Class and Entry Phone get the same animation, with fewer particles as usual.

## Online and split screen
- **Online:** the charge state and the launch result are sent (flags plus a "launch" event). Each computer animates them itself. Remote engines are softer. The camera effects are only for the local player.
- **Split screen:** every car shows it in every view.

## Other
- **Replays:** only what's already recorded.
- **Builds:** all six, together with the unlocks change (8c3fdee).
