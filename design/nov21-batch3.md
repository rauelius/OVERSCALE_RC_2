# Nov 21, batch 3: Rauel's 40 answers (plus the BattlesVille HUD's last 16)

## Racing: the rescue drone (CONFIRMED loop on Backyard Canyon: the road dips to 2.4 m above the kill height and the batch-2 "falling within 4 m of the kill height" check grabbed cars on the road)
- That check applies only when the car is also off the road.
- On the ground off the road: 1.5 s before the drone (was 0.5). Off the road = 8 m past its edge (was 4). Falling away 3 m below the road: 0.5 s (was 0.2). In the air off the road: 5 s (was 3.5).
- Every track. Loop guard: the drone fetching the same car 3 times in 20 s puts it back at the previous checkpoint.
- Tests: the off-road rescue test on all 25 tracks, and the autopilot driving each main road with no rescue allowed.

## Falcon Field's sky end
- Falls from 1,960 m on (the climb, the ramp, the jump to the hangar): put back at the bottom of the climb (~1,960 m), facing the ramp, standstill, boost unchanged. Falls from 1,780-1,960 m: the normal rule (35 m behind).
- The narrow road (1,800-2,110 m, 7-8 m) widened to about 11 m; the ramp at the top to match.
- Test: autopilot from that spot from a standstill makes the jump. Check every track's jumps for the same trap (report before changing).

## Basher Park
- Ground boost only: the camera pulls back racing's 1.4 m (out ~1 s, back ~1.3 s), the whole boost; lifting off eases it back in; a slight shake as in racing's boost.
- A landed 25,000+ combo: the orange ring is replaced by a quake: the ground's own look rises in a ring-shaped hump (1 m high), rolling out 15 m in about 1 s, one big then two smaller 0.2 s apart; it follows the ground (skips drops); a little dust; the quake weapon's rumble and a camera shake; look only.

## BattlesVille HUD (with nov21-battle-hud-questions.md)
- LIVES about 4 px above the portrait's frame; nothing new when a life goes. The low-health pulse: bright red; straight back to green above 25. Yours only. Wording unchanged. Right side and portrait unchanged. A clash: LIVES stays and I report it. Split screen the same, scaled. The 10 px nudge for Shen's box (Tour only). Results screen unchanged.
- Check: a test measuring every HUD rect for overlaps; stills of the Tour with Shen and a normal match with low health.

## Then
- Stills of the quake, the Falcon Field spot and road, and the HUD to Rauel first; then Windows and Linux EA. Manuals note updated.

## After the stills (Rauel)
- Shen's box: 14 px up (10 px left it touching the meter), a 4 px gap. The amber step (50-25) stays; under 25 pulsing red.
- Jump report (AI from a standstill at the checkpoint before each gap): every jump made except Falcon Field's launch from the airliner tail (1,384 m) and Wadsworth Museum's gaps at 464 m (fell) and 4,738 m (not reached in 30 s). Rauel: leave them.
- Built: Windows and Linux EA.
