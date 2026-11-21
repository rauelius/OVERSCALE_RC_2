# Nov 21 batch (Rauel's 40 answers)

- **Race traffic ghosts** (I-84, Berlin Turnpike, every race type):
  `TrafficCar.GHOST_TIME` 10 s after GO (from the countdown): no collision,
  no bumps, same look; the AI still steers round it. A racer inside one when
  it turns solid passes through it until clear. Test: `traffic_ghost_test.gd`.
- **Basher Park landings:** Y tricks take 0.45 s (`car.air_trick_time`), and a
  trick 60% round at touchdown counts in full (`air_trick_land_ok`); flips
  and specials are sloppy only 135+ degrees off (was 110). A real sloppy
  landing still loses the combo.
- **Basher Park HUD:** racing's boost gauge; the S C A L E letters bigger on
  a panel (found ones glow); the laptops count in racing's digits; the
  driver's portrait bottom left (racing's frame): a trick pose for 1.5 s on
  each clean landing (a different one each time; happy / laughing until
  the pose sheets `pose_1..5` arrive: `claude/orc-art-request-nov21-basher-poses.md`),
  worried on a sloppy landing, hit on a bail. The HUD is 1600 x 900.
- **Wheel-Ball:** an opponent who scores says their victory line (lowest
  priority). Story opponents who aren't drivers speak as `wb_<name>`
  (`SocManager.voice_id`); lines requested in
  `claude/story-request-wheelball-goal-lines-nov21.md`.
