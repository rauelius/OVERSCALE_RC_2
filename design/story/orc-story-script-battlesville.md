# Overscale RC: BattlesVille Story Mode script

Same rules and format as `claude/orc-story-script.md`: one still per scene, lines as
`SPEAKER (mood): line`, 110 characters at most, drafts until Rauel approves them.

**How it plays.** Story Mode is the Connecticut Tour as it is in the game, with story panels
added before and after it. The tour's own voiced lines and boss lines stay as they are
(Rauel, Oct 31). The prize is Shen's chair: one year at the head of El Viento Technics.

1. **Shared opening:** `bv_open_01` to `03`, Shen and Eliza announce the tournament.
2. **Driver opening:** `bv_<id>_01` (and `_02`): why they enter, and what they'd do with Technics.
3. The eight levels, as in the game. Before Levels 1, 3, 5 and 7, a group vignette also plays (`bvg_<set>_<n>`).
4. **Shared:** `bv_shen_final`, Shen holding out the keys. One still, reused for every driver,
   under the game's existing voiced lines (`shen_ending_01` to `03`). No new lines.
5. The game's ending as it is: Lord Shen takes over and drives off with the winner's car.
6. **Driver epilogue:** `bv_end_<id>_01` to `03`: how their year at Technics goes.

## Status

| Part | Scenes | Status |
|---|---|---|
| Shared opening | bv_open_01 to 03 | draft |
| Group vignettes (Nov 24) | bvg_study / high / vientos / goofy / uncanny / stgermain, _1 to _4 | in game (Nov 24) |
| Shared keys still | bv_shen_final | draft (no new lines) |
| Chase | bv_chase_01 · bv_end_chase_01 to 03 | format approved (Oct 31) |
| Amelia, Tabitha, Noah, Tyrone, Anthony, Vincenzo | bv_<id>_01 · bv_end_<id>_01 to 03 | draft |
| Samantha, Olivia, Casandra, Wilson, Snakes, St. Germain | bv_<id>_01 · bv_end_<id>_01 to 03 | draft |
| Shen, Eliza, T-Henny, Vice Dean, Lucius & Jozi | bv_<id>_01 · bv_end_<id>_01 to 03 | draft |

---

## Shared opening

### bv_open_01: The prize
- **When it plays:** story opening, scene 1
- **The still:** Shen on a giant screen above a wrecked mall-rooftop arena, arms wide, armored RC cars below.
- **Status:** draft
- **Lines:**
  - SHEN (happy): Connecticut! My brothers are racing toy cars around the state. Adorable.
  - SHEN (smug): I'm offering something better. BattlesVille. Eight arenas. Armored RC cars. Very few rules.
  - SHEN (talking): The prize? My chair. One year at the head of El Viento Technics.
  - SHEN (laughing): Every server. Every satellite. Every studio. The keys to the whole kingdom.

### bv_open_02: The enforcer
- **When it plays:** story opening, scene 2
- **The still:** Eliza beside Shen with a giant iced coffee, leaning on Mr. Lumpy.
- **Status:** draft
- **Lines:**
  - ELIZA (smug): And if you think you'll just stroll through, meet me. Eliza Viento.
  - SHEN (talking): My sister handles... complaints.
  - ELIZA (happy): Shen's paying me in donuts to help. Beating you is just a bonus.

### bv_open_03: Bring your best
- **When it plays:** story opening, scene 3 (last), then the driver opening
- **The still:** Shen alone, smiling, with a much darker shadow of himself stretched across the wall behind him.
- **Status:** draft
- **Lines:**
  - SHEN (smug): Sign-ups are open. Bring your best car.
  - SHEN (laughing): You may not get it back.

---

---

## Interludes

Eliza and Shen between the levels of BattlesVille **Story Mode** (requested Nov 22). One interlude after each of Levels 1 to 7, two scenes each (copied from the project's `claude/orc-story-script-battlesville.md`).

### bv_interlude_1_01: Where are my donuts
- **When it plays:** Story Mode, after Level 1, scene 1
- **The still:** Shen in the BattlesVille control room with his feet up, the smoking mall rooftop on his monitors, as Eliza holds out an empty donut box and taps her foot.
- **Status:** draft (Rauel's choices, Nov 22)
- **Lines:**
  - ELIZA (smug): One level down, Shen. Where are my donuts?
  - SHEN (talking): Your donuts, dear sister, are "in transit."
  - ELIZA (angry): In transit from WHERE? I can see the bakery from here!
  - SHEN (smug): Logistics, Eliza. Four hundred pounds of donuts doesn't fly itself.

### bv_interlude_1_02: Mostly
- **When it plays:** Story Mode, after Level 1, scene 2
- **The still:** Shen pointing at a big wall map of Connecticut with a missile marker on it, as Eliza sips a giant iced latte and squints at him.
- **Status:** draft (Rauel's choices, Nov 22)
- **Lines:**
  - SHEN (happy): Next stop: an old missile site. Abandoned. Mostly.
  - ELIZA (worried): "Mostly"?
  - SHEN (laughing): The military always leaves something behind. That's what makes it fun.
  - ELIZA (smug): Fine. But the lattes come first. Eighteen barrels. I'm counting.
  - SHEN (defeat): ...Of course you are.

### bv_interlude_2_01: The down payment
- **When it plays:** Story Mode, after Level 2, scene 1
- **The still:** Shen proudly presenting a single plain donut on a silver tray, as Eliza stares at it with one eye twitching.
- **Status:** draft (Rauel's choices, Nov 22)
- **Lines:**
  - SHEN (happy): As promised. Your first payment.
  - ELIZA (angry): That's one donut. ONE.
  - SHEN (talking): A down payment. Three hundred and ninety-nine pounds to go. And some ounces.
  - ELIZA (angry): It's not even glazed, Shen. Are you trying to start a war?

### bv_interlude_2_02: A little culture
- **When it plays:** Story Mode, after Level 2, scene 2
- **The still:** Shen holding up a postcard of a park with a tall red-and-white tower, as Eliza leans in, nervous, still holding the plain donut.
- **Status:** draft (Rauel's choices, Nov 22)
- **Lines:**
  - SHEN (smug): Next, a little culture. A park with a lovely tower. A gift from overseas.
  - ELIZA (worried): Shen. Father will be furious if anything happens to that tower.
  - SHEN (laughing): Then Father had better not watch my stream.
  - ELIZA (smug): Oh, I'll make sure he watches. Unless my lattes show up.

### bv_interlude_3_01: Your turn
- **When it plays:** Story Mode, after Level 3, scene 1
- **The still:** The wrecked tower on the control-room monitors, Eliza cackling and hugging her RC car Mr. Lumpy, Shen calm with his hands folded.
- **Status:** draft (Rauel's choices, Nov 22)
- **Lines:**
  - ELIZA (laughing): The tower's in pieces! Father is going to have kittens.
  - SHEN (smug): Which is why you're up next, sister. Groton. A family barbecue.
  - ELIZA (happy): Finally. Mr. Lumpy's been SO bored.
  - SHEN (talking): Beat them, and you get all four hundred pounds. Every donut. That's a promise.

### bv_interlude_3_02: Just a feeling
- **When it plays:** Story Mode, after Level 3, scene 2
- **The still:** Eliza marching out of the control room with Mr. Lumpy under her arm, while Shen, behind her back, whispers into his phone.
- **Status:** draft (Rauel's choices, Nov 22)
- **Lines:**
  - ELIZA (smug): And when I win, you're paying. Every pound. Every barrel.
  - SHEN (happy): Of course. Go get them, Eliza.
  - SHEN (talking): Bakery? Yes, about that order. Hold it. ...Just a feeling.

### bv_interlude_4_01: Your fault
- **When it plays:** Story Mode, after Level 4, scene 1
- **The still:** Eliza in the control room covered in bandages and soot, her hair singed, holding the wrecked Mr. Lumpy, as Shen holds up a tiny new barbecue grill.
- **Status:** draft (Rauel's choices, Nov 22)
- **Lines:**
  - ELIZA (hit): My hair. My suit. MR. LUMPY.
  - ELIZA (angry): This is your fault, Shen!
  - SHEN (talking): I bought the trailer park a new barbecue. Wasn't that nice of me?
  - ELIZA (angry): Buy ME something! Four hundred pounds of something!

### bv_interlude_4_02: The fine print
- **When it plays:** Story Mode, after Level 4, scene 2
- **The still:** Shen calmly unrolling a long contract with a pen, as bandaged Eliza stares at it, her mouth hanging open.
- **Status:** draft (Rauel's choices, Nov 22)
- **Lines:**
  - SHEN (smug): The deal was donuts if you beat them. You didn't.
  - ELIZA (defeat): ...You wrote that down?
  - ELIZA (angry): Fine. Then I'm staying. And I'm going to make you MISERABLE.
  - SHEN (worried): You were already doing that.
  - ELIZA (smug): Watch me get better at it.

### bv_interlude_5_01: Payment collected
- **When it plays:** Story Mode, after Level 5, scene 1
- **The still:** Bandaged Eliza grinning on her phone at the control-room window, as Shen looks down in horror at a delivery truck stuffed with donut boxes parked outside his tower.
- **Status:** draft (Rauel's choices, Nov 22)
- **Lines:**
  - ELIZA (smug): Hello, bakery? Four hundred pounds. Put it on Shen's company card.
  - SHEN (worried): Eliza. Why is there a truck full of donuts outside my tower?
  - ELIZA (happy): Payment. Collected.
  - SHEN (smug): I cancelled that card the day I hired you. I know you, sister.

### bv_interlude_5_02: Thin ice
- **When it plays:** Story Mode, after Level 5, scene 2
- **The still:** The donut truck driving away outside, Shen smirking at a frozen lake on his monitors, and Eliza chewing one stale donut, glaring at him.
- **Status:** draft (Rauel's choices, Nov 22)
- **Lines:**
  - SHEN (talking): Next, Flurry Ridge. Snow. Ice. Very thin patience.
  - ELIZA (smug): I hope the ice breaks under YOU.
  - SHEN (laughing): I don't go out on the ice, Eliza. I'm the host.
  - ELIZA (normal): ...For now.

### bv_interlude_6_01: Personally
- **When it plays:** Story Mode, after Level 6, scene 1
- **The still:** Shen at night in the control room polishing a dark, spiked RC car of his own, as bandaged Eliza leans in the doorway with a donut.
- **Status:** draft (Rauel's choices, Nov 22)
- **Lines:**
  - ELIZA (worried): You're racing them yourself? Since when do you get your hands dirty?
  - SHEN (smug): Since they turned out to be worth it.
  - ELIZA (smug): Great. When they wreck you too, I'm taking your donut budget.
  - SHEN (laughing): I don't have a donut budget.
  - ELIZA (angry): THAT'S THE PROBLEM!

### bv_interlude_6_02: It's chewing
- **When it plays:** Story Mode, after Level 6, scene 2
- **The still:** Shen walking out of the control room while his shadow stays behind on the wall, grinning, and takes the donut right out of Eliza's hand; Eliza frozen.
- **Status:** draft (Rauel's choices, Nov 22)
- **Lines:**
  - ELIZA (worried): Shen. Your shadow just took my donut.
  - SHEN (normal): Don't be ridiculous. Shadows don't eat.
  - ELIZA (worried): It's chewing, Shen.
  - SHEN (worried): ...Get some sleep, Eliza.

### bv_interlude_7_01: Paid in full
- **When it plays:** Story Mode, after Level 7, scene 1
- **The still:** A mountain of donut boxes and eighteen huge latte barrels filling the control room, bandaged Eliza on top of the pile, overjoyed, and Shen beside it, baffled.
- **Status:** draft (Rauel's choices, Nov 22)
- **Lines:**
  - ELIZA (happy): Four hundred pounds! Eighteen barrels! Shen, you actually paid!
  - SHEN (worried): I didn't order these.
  - ELIZA (laughing): Then who did? ...Never mind. Don't care. MINE.
  - SHEN (worried): The receipt's signed... Lord Shen?

### bv_interlude_7_02: Lord Shen
- **When it plays:** Story Mode, after Level 7, scene 2
- **The still:** Shen facing the dark control-room window, where his reflection, darker and smirking, holds up the receipt; Eliza behind him mid-bite, staring.
- **Status:** draft (Rauel's choices, Nov 22)
- **Lines:**
  - SHEN (worried): Who is Lord Shen?
  - LORD SHEN (smug): Lord Shen keeps what he likes. And Lord Shen pays his debts.
  - ELIZA (worried): Shen... your reflection is talking.
  - SHEN (smug): The museum is ready. Go home, Eliza. The rest of this is personal.

---
## Group vignettes

Comic-page scenes for the same driver groups as the Racing pre-cup vignettes (Rauel, Nov 24). There are **4 per group**, before Levels 1, 3, 5 and 7: 6 groups x 4 = **24 pages**.

**In the game (Rauel, Nov 24):** fade + swipe between panels, as in the Racing vignettes (the page is never shown whole).

**How they play (Rauel, Nov 24):**
- The same format as the Racing vignettes: **one 3840 x 2160 comic page with 4 panels** (2 x 2), and the camera pans panel to panel.
- **12 lines, 3 per panel:** lines 1-3 go with panel 1 (top-left), 4-6 with panel 2 (top-right), 7-9 with panel 3 (bottom-left), and 10-12 with panel 4 (bottom-right).
- **Order:** each one plays **after** the Eliza & Shen interlude for that gap, right before the level:
  - `_1`: after the driver opening, before Level 1
  - `_2`: after interlude 2, before Level 3
  - `_3`: after interlude 4, before Level 5
  - `_4`: after interlude 6, before Level 7
- The vignettes follow the interludes: the tower (Level 3), Eliza bandaged after her Level 4 loss, and Shen's shadow acting on its own before Level 7.

| Set | Ids | Drivers who see it |
|---|---|---|
| Orangeside Study Crew | `bvg_study_1` to `_4` | Chase, Amelia, Tyrone, Wilson, Grey, Vice Dean, Noah, T-Henny |
| Orangeside High Crew | `bvg_high_1` to `_4` | Samantha, Vincenzo |
| Good/Cool Vientos | `bvg_vientos_1` to `_4` | Anthony, Lucius & Jozi, Olivia |
| Goofy Vientos | `bvg_goofy_1` to `_4` | Shen, Eliza |
| The Uncanny Crew | `bvg_uncanny_1` to `_4` | Casandra, Mr. E, Winona, Snakes, Tabitha |
| St. Germain | `bvg_stgermain_1` to `_4` | St. Germain |

**Rules (as in the Racing set):**
- Every vignette works for every driver in its set.
- In the Study Crew set, Wilson is only ever **OLD MAN** (bucket hat and sunglasses, Wilson's voice).
- The Goofy Vientos set is Shen and Eliza as rival racers in their own tournament, behind the scenes of the interludes.

**(suggestion)** items added here:
- St. Germain at the tower's unveiling with a young Ernesto
- St. Germain helping start an insurance company in Hartford
- Lord Shen speaking to St. Germain before Level 7
- Shen's closet of forty identical turtlenecks

### Set: Orangeside Study Crew

Seen by: Chase, Amelia, Tyrone, Wilson, Grey, Vice Dean, Noah, T-Henny.

### bvg_study_1: Hard hats
- **When it plays:** Story Mode, after the driver opening, right before Level 1 (Merry Den Mall Rooftop, "Condemned"); for Chase, Amelia, Tyrone, Wilson, Grey, Vice Dean, Noah, T-Henny
- **The still:** one comic page, 4 panels: **1.** The crew on the condemned Merry Den Mall rooftop among armored RC cars, everyone in borrowed hard hats, Chase grinning, Amelia staring at a blank "danger" sign. **2.** Noah strapping an oversized helmet onto Amelia that covers her eyes; T-Henny bolting a little rocket launcher onto his minivan RC car. **3.** The old man in a hard hat and sunglasses tinkering with a car stuffed with D batteries, Tyrone leaning over curiously. **4.** Grey reading from his blank tablet with the Vice Dean beside him, Chase pumping a fist, the old man raising one finger.
- **Status:** draft (Rauel's groups, Nov 24)
- **Lines:** (3 per panel, in panel order)
  - CHASE (happy): BattlesVille. Missiles, armor and the keys to Technics. Chat is going to lose it.
  - AMELIA (worried): Chase, that sign says "condemned." The whole roof is condemned.
  - VICE DEAN (smug): So is my theater. I still teach in it. Hard hats on, everyone.
  - NOAH (worried): Ames, helmet. Bigger helmet. Okay, now you can't see. That's fine, I'll steer.
  - AMELIA (angry): NOAH. I can't see the track!
  - T-HENNY (laughing): Chat, I strapped a rocket to the minivan. The FAMILY minivan. We're so cooked!
  - TYRONE (happy): Mister, your car runs on D batteries? Just like my old friend Wilson's!
  - OLD MAN (worried): ...Lots of people use D batteries, son. Very common battery.
  - TYRONE (normal): Huh. Small world.
  - GREY (normal): Rule one: no driving off the roof. Rule two: see rule one.
  - CHASE (talking): One year at Technics. No hats, no microtransactions. Crew, let's blow stuff up.
  - OLD MAN (smug): ...Responsibly.

### bvg_study_2: Big dreams
- **When it plays:** Story Mode, after the interlude that follows Level 2, right before Level 3 (Washington Park, "Monumental Disaster"); for Chase, Amelia, Tyrone, Wilson, Grey, Vice Dean, Noah, T-Henny
- **The still:** one comic page, 4 panels: **1.** A picnic table in Washington Park under the tall red-and-white tower, the crew eating sandwiches. **2.** A dreamy collage panel (no words): Amelia pressing a big delete button, Tyrone with kids at a colorful racing game, Noah on a stage, the Vice Dean's band under lights. **3.** Grey speaking quietly with a faraway look; Chase turned toward him, surprised; the old man at the edge of the panel, listening. **4.** T-Henny's rocket lit and wobbling toward the tower, the Vice Dean lunging, the old man laughing behind his hand.
- **Status:** draft (Rauel's groups, Nov 24)
- **Lines:** (3 per panel, in panel order)
  - AMELIA (happy): Okay, crew. If you win, what's the first thing you do with Technics?
  - CHASE (smug): Every game ships finished. Every hat is free. I've had that speech ready for years.
  - AMELIA (smug): I'm deleting my old review videos. All of them. The finger guns die with me.
  - TYRONE (happy): A racing game that teaches math! Solve the problem, your car goes faster!
  - NOAH (happy): Every studio casts me. In everything. Lead role.
  - VICE DEAN (smug): Lincoln Perk, live, on every screen on Earth. Mandatory viewing.
  - GREY (normal): A room where your favorite place is real. Holograms you can walk right into.
  - CHASE (worried): Grey, that's... actually beautiful. Where did that come from?
  - GREY (normal): Just a thought. Pretty good years make pretty good dreams.
  - T-HENNY (laughing): And I'm adding a pose button to... wait. Chat. Why is my rocket lit?
  - VICE DEAN (angry): HENDERSON! NOT AT THE TOWER!
  - OLD MAN (laughing): ...Some things never change.

### bvg_study_3: Nobody looks down
- **When it plays:** Story Mode, after the interlude that follows Level 4, right before Level 5 (Hartford, "The Big Leap"); for Chase, Amelia, Tyrone, Wilson, Grey, Vice Dean, Noah, T-Henny
- **The still:** one comic page, 4 panels: **1.** The crew on a windy Hartford skyscraper roof, Noah hugging an antenna mast, Amelia laughing at him. **2.** Grey holding up his blank tablet as the crew crowds around it; T-Henny cackling, Chase frowning. **3.** Tyrone pointing at a tall office tower across the skyline; the old man beside him, wistful. **4.** The Vice Dean striding to the roof's edge with his cane, Amelia and Chase behind him, Noah still clinging to the antenna.
- **Status:** draft (Rauel's groups, Nov 24)
- **Lines:** (3 per panel, in panel order)
  - NOAH (worried): Nobody said "rooftop" at sign-up. I'd remember "rooftop."
  - AMELIA (laughing): Big brother's scared of heights? Noah! You climb ladders for a living!
  - NOAH (defeat): Ladders have a bottom, Ames. This has a very long way down.
  - GREY (normal): The trailer park replay. Eliza, three times a car's size, losing.
  - T-HENNY (laughing): She got COOKED, chat! Giant lady, giant L! Absolute cinema!
  - CHASE (worried): Don't celebrate yet. She's bandaged up and furious. That's worse.
  - TYRONE (happy): Hartford! Wilson always said he'd own a building here someday.
  - OLD MAN (normal): He did. The tall one. ...So I've heard.
  - TYRONE (worried): Really? He never told me that.
  - VICE DEAN (smug): "The Big Leap." Whoever wastes my time jumping takes Icelandic Folk Music Theory.
  - AMELIA (happy): Halfway there, crew. Four levels down.
  - CHASE (talking): Four to go. And nobody looks down. Especially Noah.

### bvg_study_4: Field of daffodils
- **When it plays:** Story Mode, after the interlude that follows Level 6, right before Level 7 (Meriden Daffodil Festival, "Field of Screams"); for Chase, Amelia, Tyrone, Wilson, Grey, Vice Dean, Noah, T-Henny
- **The still:** one comic page, 4 panels: **1.** The crew in a sunny field at the Meriden Daffodil Festival: Chase placing a daffodil crown on Amelia, Tyrone mid-sneeze. **2.** T-Henny posing dramatically in the flowers while the Vice Dean points his cane at him, horrified. **3.** A long, dark shadow shaped like Shen stretched across the daffodils, with nobody standing there; Noah, Grey and the old man staring at it. **4.** The crew standing together facing a distant museum on the horizon, the old man and Grey at the back.
- **Status:** draft (Rauel's groups, Nov 24)
- **Lines:** (3 per panel, in panel order)
  - AMELIA (happy): Daffodils! A whole festival of them! Chase, crown me.
  - CHASE (laughing): Queen Bee of BattlesVille. Long may she reign.
  - TYRONE (hit): Achoo! ...I'm allergic. To all of it. ACHOO!
  - T-HENNY (happy): Field of flowers, full aura. This is my album cover, chat.
  - VICE DEAN (normal): Henderson, those are prize-winning daffodils. Do not pose on them.
  - T-HENNY (worried): Too late, Dean. I'm one with the daffodils now.
  - NOAH (worried): Uh, guys? Whose shadow is that? There's nobody standing there.
  - GREY (worried): ...That's Shen's shape. Shen isn't here.
  - OLD MAN (worried): Back in my day, shadows stayed attached to people.
  - CHASE (talking): Shen said he'd meet us personally. Keep an eye on the shadows.
  - AMELIA (normal): Whatever happens, we stick together. Study Crew.
  - OLD MAN (smug): Somebody bring D batteries. Just in case.

### Set: Orangeside High Crew

Seen by: Samantha, Vincenzo.

### bvg_high_1: Bumpers to missiles
- **When it plays:** Story Mode, after the driver opening, right before Level 1 (Merry Den Mall Rooftop, "Condemned"); for Samantha, Vincenzo
- **The still:** one comic page, 4 panels: **1.** Samantha on the condemned mall rooftop beside her purple RC car, now armored, smirking. **2.** Vincenzo in a flashy armored vest, pointing as Grey staggers under a huge stack of armor plates. **3.** Vincenzo looking up at Shen on a giant screen above the arena, jaw set; Samantha beside him, softening. **4.** Samantha and Vincenzo bumping their armored cars together nose to nose, both grinning.
- **Status:** draft (Rauel's groups, Nov 24)
- **Lines:** (3 per panel, in panel order)
  - SAMANTHA (smug): Missiles now, Goldenboy? I beat you with bumpers. This'll be easier.
  - VINCENZO (smug): Bumpers were high school. These are professional-grade explosives.
  - SAMANTHA (laughing): Professional. You put racing stripes on your armor.
  - VINCENZO (happy): Grey, the armor. All of it. The Goldenboy doesn't get scratched.
  - GREY (defeat): All of it, sir. It weighs more than the car.
  - VINCENZO (talking): Then lose the car. Keep the armor.
  - SAMANTHA (talking): Why do you even want this? You've got VIM.
  - VINCENZO (normal): Shen's chair. Father gave it to him. Not me.
  - SAMANTHA (normal): ...Okay. That's a real reason. I hate that it's a real reason.
  - SAMANTHA (happy): Mine's simple. A streaming channel with every sport, all day.
  - VINCENZO (smug): Hosted by me, obviously.
  - SAMANTHA (smug): Hosted by me. You can do the weather.

### bvg_high_2: Save the tower
- **When it plays:** Story Mode, after the interlude that follows Level 2, right before Level 3 (Washington Park, "Monumental Disaster"); for Samantha, Vincenzo
- **The still:** one comic page, 4 panels: **1.** Washington Park: Samantha doing push-ups on the grass while Vincenzo lounges on a picnic blanket under camera drones, the red-and-white tower behind them. **2.** Vincenzo looking up at the tower with a scheming smile, Grey beside him with his tablet. **3.** Samantha on her feet, hands on hips, glaring at Vincenzo; Vincenzo shrinking. **4.** The two shaking hands in front of the tower, Grey between them, unimpressed.
- **Status:** draft (Rauel's groups, Nov 24)
- **Lines:** (3 per panel, in panel order)
  - SAMANTHA (talking): Forty-eight, forty-nine, fifty. Your turn, Goldenboy.
  - VINCENZO (smug): I do my push-ups on camera. Off camera, they don't count.
  - GREY (normal): He hasn't done one on camera either.
  - VINCENZO (talking): That tower was a gift to the city. Father is very fond of it.
  - VINCENZO (smug): If Shen's tournament wrecks it, Father blames Shen. Not me.
  - SAMANTHA (worried): Vincenzo. Are you planning to let a monument blow up?
  - SAMANTHA (angry): Kids play in this park! Nobody's wrecking anything on my watch.
  - VINCENZO (worried): ...You're right. That was a bad plan. Grey, delete that plan.
  - GREY (normal): Deleted, sir. With the other bad plans. It's a big folder.
  - SAMANTHA (smug): Deal: we protect the tower. Whoever saves it more is faster. Officially.
  - VINCENZO (smug): Deal. I'll save it harder.
  - SAMANTHA (laughing): That's not how saving works.

### bvg_high_3: Last one across
- **When it plays:** Story Mode, after the interlude that follows Level 4, right before Level 5 (Hartford, "The Big Leap"); for Samantha, Vincenzo
- **The still:** one comic page, 4 panels: **1.** A windy Hartford skyscraper roof: Samantha stretching at the edge, Vincenzo gripping a railing while filming himself. **2.** Grey holding up his tablet to Vincenzo; Samantha leaning in, smirking. **3.** Chase stepping out onto the roof with his armored car under his arm. **4.** The three of them crouched at a starting line painted on the roof, remotes ready, grinning.
- **Status:** draft (Rauel's groups, Nov 24)
- **Lines:** (3 per panel, in panel order)
  - VINCENZO (happy): Hartford. Insurance capital of the world. Which is lucky. We'll need it.
  - SAMANTHA (laughing): "The Big Leap." Finally, a level with a long jump.
  - GREY (normal): Sir, the stream wants to know if you're scared of heights.
  - VINCENZO (smug): Tell them the Goldenboy fears nothing. ...Don't tell them I'm holding the railing.
  - GREY (normal): I'll tell them you're holding the railing.
  - SAMANTHA (smug): Did you see Eliza after the trailer park? Bandages everywhere.
  - VINCENZO (worried): She's my sister. ...She'll be fine. She'll also want revenge.
  - CHASE (talking): You two, on a roof, arguing. Some things never change.
  - SAMANTHA (happy): Chase! Settle it. Who jumps farther, me or him?
  - CHASE (laughing): Neither of you. Me.
  - VINCENZO (smug): The three Orangeside show-offs, one rooftop.
  - SAMANTHA (smug): Last one across buys dinner. Go!

### bvg_high_4: Shen's shadow
- **When it plays:** Story Mode, after the interlude that follows Level 6, right before Level 7 (Meriden Daffodil Festival, "Field of Screams"); for Samantha, Vincenzo
- **The still:** one comic page, 4 panels: **1.** The Daffodil Festival: Samantha juggling a soccer ball, Vincenzo with a daffodil in his lapel, Grey framing a shot. **2.** Vincenzo on his phone, worried, the call unanswered; Samantha watching him. **3.** A long, dark Shen-shaped shadow sliding across the daffodils with nobody there, toward a museum on the horizon; all three staring. **4.** Samantha and Vincenzo back to back, remotes in hand, ready.
- **Status:** draft (Rauel's groups, Nov 24)
- **Lines:** (3 per panel, in panel order)
  - SAMANTHA (happy): Daffodils! Milford used to have a festival like this. Every spring.
  - VINCENZO (smug): The Goldenboy, among flowers. Grey, get my good angle.
  - GREY (normal): Sir, there's a bee on your good angle.
  - VINCENZO (worried): Shen won't answer. Five calls. He always answers. He loves an audience.
  - SAMANTHA (normal): Maybe he's busy getting ready to lose.
  - VINCENZO (worried): Maybe. He's been... different. Darker. Even for Shen.
  - SAMANTHA (worried): Vincenzo. That shadow. Nobody's standing there.
  - GREY (worried): It's moving toward the museum. On its own.
  - VINCENZO (worried): ...That's my brother's shadow. Without my brother.
  - SAMANTHA (talking): Whatever's going on with him, we finish this. Then you go talk to him.
  - VINCENZO (normal): ...Thanks, Sam.
  - SAMANTHA (smug): Don't thank me. I'm still beating you.

### Set: Good/Cool Vientos

Seen by: Anthony, Lucius & Jozi, Olivia.

### bvg_vientos_1: Classic Shen
- **When it plays:** Story Mode, after the driver opening, right before Level 1 (Merry Den Mall Rooftop, "Condemned"); for Anthony, Lucius & Jozi, Olivia
- **The still:** one comic page, 4 panels: **1.** Anthony on the condemned mall rooftop gripping a wrench, glaring up at Shen on the giant arena screen; Lucius and barefoot Jozi beside him. **2.** Jozi looking at her banded hands; Lucius kneeling beside her, smiling. **3.** Olivia beside her Cresponium truck, now bolted with armor plates and glowing teal; Anthony gaping. **4.** The four of them together, Anthony with a fist raised, Jozi with a sly smile.
- **Status:** draft (Rauel's groups, Nov 24)
- **Lines:** (3 per panel, in panel order)
  - ANTHONY (angry): My little brother copied our race and added missiles. Classic Shen.
  - LUCIUS (smug): At least he's consistent. Every family dinner, something explodes.
  - JOZI (talking): We don't need his chair. We need his engineers. All of them.
  - JOZI (normal): A remote I can use. With my voice. Then I drive, and you navigate.
  - LUCIUS (laughing): I'd be a terrible navigator.
  - JOZI (smug): I know. It'll be wonderful.
  - OLIVIA (normal): Every supercomputer at Technics. One year. A decade of research.
  - ANTHONY (worried): Olivia, you're racing too? Against Shen's missiles?
  - OLIVIA (smug): I armored the Cresponium truck this morning. It glows a little more now. Don't lick it.
  - ANTHONY (happy): Okay, team. We beat Shen in his own house.
  - LUCIUS (talking): And then we go to dinner. As a family. Like civilized people.
  - JOZI (smug): And Shen pays.

### bvg_vientos_2: Protect the tower
- **When it plays:** Story Mode, after the interlude that follows Level 2, right before Level 3 (Washington Park, "Monumental Disaster"); for Anthony, Lucius & Jozi, Olivia
- **The still:** one comic page, 4 panels: **1.** Washington Park: Jozi barefoot on the grass, arms wide, happy; Lucius and Anthony on a picnic blanket, the red-and-white tower behind. **2.** Olivia aiming a small glowing sensor at the tower, frowning; Anthony leaning in. **3.** Lucius drawing a plan in the air with his hands while Anthony stares at him, impressed. **4.** Jozi crouched over a route map she has scratched in the dirt with a stick, the others gathered around.
- **Status:** draft (Rauel's groups, Nov 24)
- **Lines:** (3 per panel, in panel order)
  - JOZI (happy): Grass! Real grass. After a mall roof and a missile site, this is a vacation.
  - LUCIUS (normal): Enjoy it. Father loves that tower. If it falls, someone's in trouble.
  - ANTHONY (smug): Someone named Shen.
  - OLIVIA (worried): My sensor says that tower is held together by paint and good intentions.
  - ANTHONY (worried): So one stray missile and...
  - OLIVIA (normal): And Father gets a very expensive pile of paint.
  - LUCIUS (talking): Then we keep the fight away from the tower. Lure them to the far side.
  - ANTHONY (happy): Lucius, that's actually smart. Who are you?
  - LUCIUS (smug): A man who's been yelled at by Father. Many times.
  - JOZI (smug): Left of the fountain, under the bridge, out by the oak. I drew it in the dirt.
  - OLIVIA (normal): Jozi's map is better than mine. I'm choosing not to be upset.
  - ANTHONY (laughing): Team Viento, protect the tower!

### bvg_vientos_3: A glazed donut
- **When it plays:** Story Mode, after the interlude that follows Level 4, right before Level 5 (Hartford, "The Big Leap"); for Anthony, Lucius & Jozi, Olivia
- **The still:** one comic page, 4 panels: **1.** A Hartford rooftop: Anthony holding a box of donuts, Lucius beside him, arms crossed. **2.** Eliza on a bench, bandaged and sooty, glaring, as barefoot Jozi holds out a single glazed donut. **3.** Eliza taking the donut, grudging; Jozi smiling. **4.** Lucius beaming at Jozi; Olivia writing on her clipboard; Anthony laughing; Eliza glaring at them over her donut.
- **Status:** draft (Rauel's groups, Nov 24)
- **Lines:** (3 per panel, in panel order)
  - ANTHONY (worried): Eliza got flattened at the trailer park. She's our sister. We should check on her.
  - LUCIUS (normal): She called my wife an ugly creature. Twice.
  - JOZI (normal): And now she's hurt. Bring the donuts.
  - ELIZA (angry): What do YOU want? Come to laugh at the bandages?
  - JOZI (normal): No. I brought you a donut. Glazed.
  - ELIZA (worried): ...Glazed?
  - ELIZA (defeat): Fine. Thank you. ...This doesn't mean I like you.
  - JOZI (smug): I know. Eat your donut.
  - LUCIUS (happy): That's my wife. Kinder than all of us.
  - OLIVIA (normal): Sugar lowers Viento hostility by forty percent. I'm writing that down.
  - ANTHONY (laughing): Big jumps next. Let's go before she changes her mind.
  - ELIZA (angry): I heard that!

### bvg_vientos_4: Family first
- **When it plays:** Story Mode, after the interlude that follows Level 6, right before Level 7 (Meriden Daffodil Festival, "Field of Screams"); for Anthony, Lucius & Jozi, Olivia
- **The still:** one comic page, 4 panels: **1.** The Daffodil Festival at dusk: Anthony and Lucius beside an empty folding chair on a small festival stage, worried. **2.** Olivia holding up her sensor, its glow flaring; Anthony looking where it points. **3.** A long Shen-shaped shadow across the daffodils, with a faint, wide smile in it; Jozi gripping Lucius's arm. **4.** The four standing together, facing a distant museum, determined.
- **Status:** draft (Rauel's groups, Nov 24)
- **Lines:** (3 per panel, in panel order)
  - ANTHONY (worried): Shen skipped family dinner. Shen never skips dinner. He loves an audience.
  - LUCIUS (worried): Father says Shen's been talking to himself. Arguing with himself.
  - JOZI (normal): In PahVahl, we'd say his shadow got too big for him.
  - OLIVIA (worried): My sensor's picking something up. Not ether. Not Cresponium. Something cold.
  - ANTHONY (worried): From where?
  - OLIVIA (normal): The shadows. One shadow, specifically.
  - JOZI (worried): Lucius. That shadow is Shen's. And it's smiling.
  - LUCIUS (angry): Shadows don't smile.
  - OLIVIA (normal): This one does. I'm writing that down too.
  - ANTHONY (talking): Whatever's happening to Shen, he's still our brother. We win, then we help him.
  - LUCIUS (talking): Agreed. Family first. Then the chair.
  - JOZI (smug): Left in three, everybody. Let's go save a Viento.

### Set: Goofy Vientos

Seen by: Shen, Eliza.

### bvg_goofy_1: Crossed out
- **When it plays:** Story Mode, after the driver opening, right before Level 1 (Merry Den Mall Rooftop, "Condemned"); for Shen, Eliza
- **The still:** one comic page, 4 panels: **1.** Shen and Eliza on the condemned mall rooftop, each beside their own armored RC car (the Blood Hornet and Mr. Lumpy), glaring at each other. **2.** Shen holding up a thick rulebook (blank pages); Eliza scribbling all over it with a marker. **3.** Mr. Lumpy with a donut loaded into its cannon; Shen pointing at it, outraged. **4.** The two shaking hands with big fake smiles, each with fingers crossed behind their back.
- **Status:** draft (Rauel's groups, Nov 24)
- **Lines:** (3 per panel, in panel order)
  - SHEN (smug): Welcome to my tournament, sister. As a racer, this time. Not as my helper.
  - ELIZA (smug): You pay me in donuts AND I get to beat you for your chair? Best job ever.
  - SHEN (laughing): You won't beat me. I wrote the rules.
  - ELIZA (angry): Rule one says no hosts in their own tournament.
  - SHEN (smug): I crossed that one out.
  - ELIZA (angry): Then I'm crossing out ALL of them!
  - ELIZA (happy): Mr. Lumpy, darling. Load the donut cannon.
  - SHEN (worried): Donut cannon? That's not an approved weapon.
  - ELIZA (smug): It is now. I crossed out the list.
  - SHEN (smug): Fine. A truce for three levels. Then may the best Viento win.
  - ELIZA (smug): Deal.
  - SHEN (normal): ...You're crossing your fingers behind your back.

### bvg_goofy_2: Not in a tunnel
- **When it plays:** Story Mode, after the interlude that follows Level 2, right before Level 3 (Washington Park, "Monumental Disaster"); for Shen, Eliza
- **The still:** one comic page, 4 panels: **1.** Shen and Eliza on a Washington Park bench, both staring in horror at their ringing phones, the red-and-white tower behind them. **2.** Ernesto on a phone's video screen, stern, filling the panel. **3.** Shen and Eliza pointing at each other, shouting. **4.** The phones dark; Shen slumped; Eliza eating a donut and grinning.
- **Status:** draft (Rauel's groups, Nov 24)
- **Lines:** (3 per panel, in panel order)
  - SHEN (worried): Eliza. Your phone's ringing. So is mine. Same number.
  - ELIZA (worried): It's Father. Nobody answer. Pretend we're in a tunnel.
  - ERNESTO (normal): I can see you both on the stream. You are not in a tunnel.
  - ERNESTO (angry): Washington Park. My tower. If one bolt is scratched, someone answers to me.
  - SHEN (worried): Of course, Father. It's a racing event. Very safe. Mostly.
  - ELIZA (smug): Shen's in charge, Father. Blame Shen.
  - SHEN (angry): She's the complaints department! Blame the complaints department!
  - ELIZA (angry): I'm racing, not working! You said so yourself!
  - ERNESTO (normal): Both of you. One bolt.
  - SHEN (defeat): ...He hung up.
  - ELIZA (happy): So. Anyone want to bet the tower survives the level?
  - SHEN (smug): Nobody. That's why it's a good bet.

### bvg_goofy_3: Safety first
- **When it plays:** Story Mode, after the interlude that follows Level 4, right before Level 5 (Hartford, "The Big Leap"); for Shen, Eliza
- **The still:** one comic page, 4 panels: **1.** A Hartford rooftop: Eliza, bandaged and sooty, beside Mr. Lumpy patched together with duct tape. **2.** Shen offering her one tiny adhesive bandage, smug. **3.** Shen in a climbing harness at the roof's edge, a rope from his harness running back to Mr. Lumpy; Eliza smiling sweetly. **4.** Mr. Lumpy rolling away at full speed, the rope snapping tight, Shen yanked off his feet, Eliza waving.
- **Status:** draft (Rauel's groups, Nov 24)
- **Lines:** (3 per panel, in panel order)
  - ELIZA (angry): Mr. Lumpy is held together with duct tape and spite. Like me.
  - SHEN (smug): You look great. Very... mummified.
  - ELIZA (angry): I lost to a toy car, Shen. In front of everyone. On YOUR stream.
  - SHEN (talking): For what it's worth, the ratings were incredible.
  - ELIZA (angry): That's worth NOTHING.
  - SHEN (smug): It's worth a little.
  - ELIZA (smug): Big drops in Hartford. Wear this harness while you check the view, dear brother.
  - SHEN (worried): Why am I wearing a harness?
  - ELIZA (happy): Safety first. Always.
  - SHEN (worried): Eliza. Why is the rope tied to Mr. Lumpy?
  - ELIZA (smug): Mr. Lumpy needs exercise.
  - SHEN (hit): ELIZAAAA!

### bvg_goofy_4: The reflection
- **When it plays:** Story Mode, after the interlude that follows Level 6, right before Level 7 (Meriden Daffodil Festival, "Field of Screams"); for Shen, Eliza
- **The still:** one comic page, 4 panels: **1.** The Daffodil Festival at dusk: Eliza in a daffodil crown holding a donut box, Shen beside her, distracted, listening to nothing. **2.** Shen bending over a puddle, talking to his own reflection. **3.** In the puddle, Shen's reflection winks and grins on its own, its hand reaching out to snatch Eliza's donut; Eliza shrieking. **4.** Eliza holding Shen's sleeve, worried; Shen looking down at her, half his old smile, his shadow behind him darker than it should be.
- **Status:** draft (Rauel's groups, Nov 24)
- **Lines:** (3 per panel, in panel order)
  - ELIZA (happy): Daffodils, donuts, and you haven't insulted me in an hour. Are you sick?
  - SHEN (normal): Hm? Sorry. I was listening to... someone.
  - ELIZA (worried): There's nobody here, Shen.
  - SHEN (talking): Then who keeps telling me to keep the cars?
  - ELIZA (worried): Shen. Who are you talking to?
  - SHEN (smug): Just my reflection. He has excellent ideas.
  - ELIZA (worried): Your reflection just winked. You didn't.
  - ELIZA (hit): It took my donut! AGAIN!
  - SHEN (normal): Don't be ridiculous. Reflections don't eat.
  - ELIZA (worried): Shen. Whatever you're turning into... I'm still your sister. Okay?
  - SHEN (normal): ...Okay. Thanks, Eliza.
  - SHEN (smug): Now go home. The museum is mine.

### Set: The Uncanny Crew

Seen by: Casandra, Mr. E, Winona, Snakes, Tabitha.

### bvg_uncanny_1: Weapons online
- **When it plays:** Story Mode, after the driver opening, right before Level 1 (Merry Den Mall Rooftop, "Condemned"); for Casandra, Mr. E, Winona, Snakes, Tabitha
- **The still:** one comic page, 4 panels: **1.** The condemned mall rooftop: Rob-E with a tiny missile pod on his shoulder, grinning; Mr. E beside him in a cloud of vape smoke. **2.** Casandra and Tabitha side by side, arms crossed, looking up at Shen on the giant arena screen. **3.** Winona pouring tea from the window of the little Brew Bruiser; Snakes calmly mopping the cracked, condemned roof; Tabitha staring at him. **4.** The whole crew in a huddle around their armored cars, Mr. E smirking.
- **Status:** draft (Rauel's groups, Nov 24)
- **Lines:** (3 per panel, in panel order)
  - ROB-E (laughing): Weapons system: online. Finally, a tournament that gets me.
  - MR. E (smug): Try not to shoot the audience. Or me.
  - ROB-E (smug): No promises, meatbag.
  - CASANDRA (normal): Technics keeps files on my people. One year with the keys, and they're gone.
  - TABITHA (smug): And I get to see what the Vientos are hiding. Every locked door.
  - CASANDRA (smug): I like her, Winona.
  - WINONA (happy): Everybody likes Tabitha, dear. She just doesn't let them say so. Tea?
  - SNAKES (normal): Condemned roof. Still deserves a clean floor.
  - TABITHA (worried): Snakes. You're mopping a war zone.
  - SNAKES (smug): I'm not a janitor. ...But I like a war zone tidy.
  - WINONA (talking): And if I win, Technics makes gentle games. Cooking. Breathing. Peace.
  - MR. E (smug): And missiles. Bing Bang Wahzoom.

### bvg_uncanny_2: The beetle under the tower
- **When it plays:** Story Mode, after the interlude that follows Level 2, right before Level 3 (Washington Park, "Monumental Disaster"); for Casandra, Mr. E, Winona, Snakes, Tabitha
- **The still:** one comic page, 4 panels: **1.** Washington Park at dusk: Tabitha with a flashlight, crouched at a small hatch at the base of the red-and-white tower; Snakes leaning on his mop behind her. **2.** Casandra and Winona on a park bench, Winona knitting, both looking amused. **3.** Rob-E aiming his little missile pod at the tower while Mr. E holds him back by the head. **4.** The crew gathered under a lamppost as Snakes tells a story, hands raised like he's describing a tower.
- **Status:** draft (Rauel's groups, Nov 24)
- **Lines:** (3 per panel, in panel order)
  - TABITHA (worried): A gift tower. From the Vientos' friends overseas. And a hatch at the bottom.
  - TABITHA (smug): Nobody puts a hatch on a gift. What are they hiding in there?
  - SNAKES (normal): Spare light bulbs, love. I've changed them.
  - WINONA (happy): Casandra, remember when all this was cornfields?
  - CASANDRA (smug): I remember when it was all ocean. You're a baby, Winona.
  - TABITHA (worried): ...I'm going to pretend I didn't hear that.
  - ROB-E (happy): Target acquired. One big red tower. Permission to blow it up?
  - MR. E (angry): Denied. Ernesto loves that tower. I don't need that kind of attention.
  - ROB-E (defeat): You never let me blow up anything nice.
  - SNAKES (talking): A wasp once built a tower to show off. A beetle lived under it. Guess who's still there.
  - TABITHA (normal): The beetle.
  - SNAKES (smug): The beetle. Lovely beetle. ...Mind the tower.

### bvg_uncanny_3: Forty turtlenecks
- **When it plays:** Story Mode, after the interlude that follows Level 4, right before Level 5 (Hartford, "The Big Leap"); for Casandra, Mr. E, Winona, Snakes, Tabitha
- **The still:** one comic page, 4 panels: **1.** A windy Hartford rooftop: Tabitha clutching her cap, while Winona stands calm, her apron and hair perfectly still. **2.** Casandra and Mr. E watching a replay on a phone (blank screen), Casandra's eyes glowing red with glee; Rob-E cackling. **3.** Tabitha standing at an open rooftop closet full of identical black turtlenecks on hangers, deadpan. **4.** Snakes standing on the roof's very edge, mop over his shoulder, looking down calmly; Tabitha pointing at him, alarmed.
- **Status:** draft (Rauel's groups, Nov 24)
- **Lines:** (3 per panel, in panel order)
  - TABITHA (worried): It's windy enough to blow a car off the roof. Winona, your hair isn't moving.
  - WINONA (smug): Good hairspray, dear.
  - TABITHA (normal): You don't use hairspray.
  - CASANDRA (smug): Eliza Viento, flattened by a toy car. I've watched it eleven times.
  - MR. E (laughing): Twelve. I watched the first one with you.
  - ROB-E (laughing): I made it my wallpaper.
  - TABITHA (smug): Found a locked Technics closet up here. Picked it. Let's see the Vientos' secrets.
  - TABITHA (defeat): ...Forty identical black turtlenecks. That's the secret. Shen owns one outfit.
  - CASANDRA (laughing): Forty of the same one. That's not a secret. That's a cry for help.
  - SNAKES (smug): "The Big Leap," eh? A beetle once jumped off a building. Landed fine. Had wings.
  - TABITHA (worried): Snakes. You don't have wings.
  - SNAKES (smug): Not that you've seen, love.

### bvg_uncanny_4: Something hungry
- **When it plays:** Story Mode, after the interlude that follows Level 6, right before Level 7 (Meriden Daffodil Festival, "Field of Screams"); for Casandra, Mr. E, Winona, Snakes, Tabitha
- **The still:** one comic page, 4 panels: **1.** The Daffodil Festival at dusk: Winona kneeling in the field, where the daffodils wilt along one long, dark, Shen-shaped shadow; Tabitha beside her. **2.** Casandra standing tall, eyes glowing red, staring at the shadow. **3.** Mr. E holding up his gadget, its green light flashing wildly; Rob-E peeking out from behind Mr. E's legs. **4.** The crew walking together toward a distant museum, Snakes in front with his mop held like a staff, Winona holding Tabitha's hand.
- **Status:** draft (Rauel's groups, Nov 24)
- **Lines:** (3 per panel, in panel order)
  - WINONA (worried): The daffodils are wilting. Only along that one shadow.
  - TABITHA (worried): That shadow's shaped like Shen. Shen isn't here.
  - WINONA (normal): Something old has gotten into that boy, dear. Something hungry.
  - CASANDRA (angry): I know that feeling in the air. I haven't felt it in a thousand years.
  - TABITHA (worried): A thousand... You know what, sure. Fine. What is it?
  - CASANDRA (normal): Something that keeps what it likes.
  - MR. E (worried): My gadget says that shadow has more energy than this whole festival.
  - ROB-E (worried): I'm not scared. I'm hiding behind you strategically.
  - MR. E (normal): Strategic hiding. Noted.
  - TABITHA (normal): So we keep going? Into the museum? With the hungry shadow?
  - SNAKES (smug): Every painting has a secret, love. So does every Viento. Let's go see his.
  - WINONA (happy): Together, dears. Nobody walks into the dark alone.

### Set: St. Germain

Seen by: St. Germain.

### bvg_stgermain_1: Not yet
- **When it plays:** Story Mode, after the driver opening, right before Level 1 (Merry Den Mall Rooftop, "Condemned"); for St. Germain
- **The still:** one comic page, 4 panels: **1.** St. Germain standing calmly on the condemned mall rooftop among armored RC cars, his long coat moving in the wind. **2.** Shen striding up with his showman's smile and open arms. **3.** Close on Shen, his smile faltering, glancing over his own shoulder. **4.** St. Germain alone again, holding his car; behind him, far off, Shen's shadow stretching a little longer than it should.
- **Status:** draft (Rauel's groups, Nov 24)
- **Lines:** (3 per panel, in panel order)
  - ST. GERMAIN (normal): A tournament with missiles, on a condemned roof. Humanity never gets bored.
  - ST. GERMAIN (smug): I've seen worse. Rome had lions.
  - SHEN (happy): Welcome, welcome! Every racer gets the full BattlesVille experience. And you are...?
  - ST. GERMAIN (happy): An old friend of your father's.
  - SHEN (worried): Father doesn't have old friends. Father has employees.
  - ST. GERMAIN (smug): Then I'm the exception.
  - SHEN (worried): ...Why do I feel like you're looking past me?
  - ST. GERMAIN (normal): Not past you. Behind you.
  - SHEN (worried): There's nothing behind me.
  - ST. GERMAIN (normal): Not yet.
  - ST. GERMAIN (talking): A company with nobody in the chair. Let's see what it does on its own.
  - ST. GERMAIN (happy): Little car. Let's go make some noise.

### bvg_stgermain_2: A terrible tie
- **When it plays:** Story Mode, after the interlude that follows Level 2, right before Level 3 (Washington Park, "Monumental Disaster"); for St. Germain
- **The still:** one comic page, 4 panels: **1.** St. Germain at the foot of the red-and-white tower in Washington Park, looking up. **2.** Ernesto walking up beside him, both looking at the tower. **3.** A soft, faded memory panel: a ceremony long ago as the tower is unveiled, a young Ernesto in a loud, wide tie, St. Germain (unchanged) in the crowd. **4.** Ernesto walking away down the path; St. Germain watching the tower.
- **Status:** draft (Rauel's groups, Nov 24)
- **Lines:** (3 per panel, in panel order)
  - ERNESTO (normal): I thought I might find you here. You always liked this tower.
  - ST. GERMAIN (happy): Ernesto. You still visit it.
  - ERNESTO (normal): Every year. It reminds me that gifts are meant to be kept.
  - ST. GERMAIN (talking): Your son's tournament runs through this park today. With missiles.
  - ERNESTO (worried): I know. I've called him. I called his sister. Nobody listens.
  - ST. GERMAIN (smug): Children. Every century, the same.
  - ERNESTO (normal): You were at the ceremony. When the tower came.
  - ST. GERMAIN (normal): I was. You wore a terrible tie.
  - ERNESTO (smug): It was a fashionable tie.
  - ERNESTO (worried): Watch Shen for me. Something's wrong with him. I can feel it.
  - ST. GERMAIN (normal): I've been watching. You're right.
  - ST. GERMAIN (talking): Go home, old friend. I'll keep an eye on the tower. ...And on your son.

### bvg_stgermain_3: Two watchers
- **When it plays:** Story Mode, after the interlude that follows Level 4, right before Level 5 (Hartford, "The Big Leap"); for St. Germain
- **The still:** one comic page, 4 panels: **1.** St. Germain at the edge of a Hartford skyscraper roof, looking out over the city. **2.** Grey arriving with his blank tablet, studying St. Germain's car. **3.** St. Germain laughing; Grey with a small, rare smile. **4.** St. Germain alone at the roof's edge, his car in hand, ready for the jump.
- **Status:** draft (Rauel's groups, Nov 24)
- **Lines:** (3 per panel, in panel order)
  - ST. GERMAIN (normal): Hartford. I helped start an insurance company here once. It's done well.
  - GREY (normal): Sir? Mr. Viento asked me to check every racer's car. Yours has no serial number.
  - ST. GERMAIN (smug): It never needed one.
  - GREY (worried): It's also older than the company that makes these parts.
  - ST. GERMAIN (happy): You notice things. Most people never notice the assistant.
  - GREY (smug): Nobody watches the assistant. That's why the assistant watches everybody.
  - ST. GERMAIN (laughing): Ha! Two watchers on one roof. What are the odds?
  - GREY (normal): Low. ...I'll tell Mr. Viento your car is fine.
  - ST. GERMAIN (normal): Is it?
  - GREY (smug): Pretty good. Actually.
  - ST. GERMAIN (talking): Halfway through, and the little ones keep surprising me.
  - ST. GERMAIN (smug): The jump next. Let's see if this old car still flies.

### bvg_stgermain_4: A borrowed shadow
- **When it plays:** Story Mode, after the interlude that follows Level 6, right before Level 7 (Meriden Daffodil Festival, "Field of Screams"); for St. Germain
- **The still:** one comic page, 4 panels: **1.** The Daffodil Festival at dusk: St. Germain facing a long, dark, Shen-shaped shadow across the field, with nobody casting it. **2.** The shadow rising off the ground like a figure, with a wide grin and two red eyes (Lord Shen). **3.** Close on St. Germain, calm and unafraid. **4.** The shadow sliding away toward a museum on the horizon; the daffodils where it lay standing back up; St. Germain watching.
- **Status:** draft (Rauel's groups, Nov 24)
- **Lines:** (3 per panel, in panel order)
  - ST. GERMAIN (normal): Come out. I know a borrowed shadow when I see one.
  - LORD SHEN (smug): The watcher. I wondered when you'd say hello.
  - ST. GERMAIN (normal): You've made yourself at home in that boy.
  - LORD SHEN (smug): He invited me. Every time he wanted more. More cars, more chairs. More.
  - ST. GERMAIN (talking): And what do you want?
  - LORD SHEN (smug): Lord Shen keeps what he likes. And I like the winner's car.
  - ST. GERMAIN (smug): You'll have to take it from me first.
  - LORD SHEN (laughing): The museum, then. I'll be waiting. Personally.
  - ST. GERMAIN (smug): Bring a coat. Museums are drafty.
  - ST. GERMAIN (normal): Gone. And the daffodils are already standing back up.
  - ST. GERMAIN (talking): One more level, then the museum. Let's see who gets surprised this time.
  - ST. GERMAIN (happy): For the record... I'm hoping it's him.

---

## Shared keys still

### bv_shen_final: The keys
- **When it plays:** after the Level 8 boss, before the game's ending; reused for every driver
- **The still:** Shen at the Lord Hightmein Museum, a little scorched, holding out a ring of golden keys to the viewer.
- **Status:** draft (plays under the game's voiced lines; no new lines)

---

## Chase

### bv_chase_01: Fix the industry
- **When it plays:** driver opening (Chase), only scene
- **The still:** Chase at his stream desk pointing at Shen's announcement on the monitor, Amelia in her bee costume looking worried behind him.
- **Status:** draft
- **Lines:**
  - CHASE (talking): Shen's giving away El Viento Technics for a year. The company behind half the games I complain about.
  - CHASE (smug): One year. No microtransactions. No twenty-dollar hats. I'd fix the whole industry.
  - AMELIA (worried): Chase. It's a car-combat tournament. With missiles.
  - CHASE (happy): For gamers everywhere, Ames.

### bv_end_chase_01: Day one
- **When it plays:** epilogue (Chase wins), scene 1
- **The still:** Chase behind Shen's enormous desk in the El Viento Technics tower, feet up, triumphant.
- **Status:** draft
- **Lines:**
  - CHASE (happy): Day one as boss. Every game ships finished. Every hat is free.
  - CHASE (worried): Lord Shen still has my car, though. ...Worth it.

### bv_end_chase_02: Still mad
- **When it plays:** epilogue, scene 2
- **The still:** Chase buried in a flood of angry fan mail on every screen in the office.
- **Status:** draft
- **Lines:**
  - CHASE (worried): Why is everybody still mad?! The hats are FREE!
  - CHASE (defeat): ...They want them in a different color.

### bv_end_chase_03: Review
- **When it plays:** epilogue, scene 3 (last)
- **The still:** Chase back at his own stream desk a year later, ranting into the mic.
- **Status:** draft
- **Lines:**
  - CHASE (angry): Chat, today we review the worst CEO in gaming history.
  - CHASE (defeat): Me. It's me.

---

## Amelia

### bv_amelia_01: Delete them all
- **When it plays:** driver opening (Amelia), only scene
- **The still:** Amelia in her bee costume, horrified at a monitor showing her teenage self with antennae and finger guns.
- **Status:** draft
- **Lines:**
  - AMELIA (worried): Technics owns the servers. The servers have my old review videos. From when I was fourteen.
  - AMELIA (defeat): Finger guns, Chase. So many finger guns.
  - AMELIA (angry): One year with the keys, and they are GONE. That's gotta sting.

### bv_end_amelia_01: One button
- **When it plays:** epilogue (Amelia wins), scene 1
- **The still:** Amelia at Shen's huge desk, her finger over a giant red button.
- **Status:** draft
- **Lines:**
  - AMELIA (happy): Day one. One button. Goodbye forever, teenage me.
  - AMELIA (worried): ...And goodbye, Bee Mobile. Lord Shen still has it.

### bv_end_amelia_02: Trending
- **When it plays:** epilogue (Amelia wins), scene 2
- **The still:** Every screen in the office showing her old videos, with Chase laughing beside her.
- **Status:** draft
- **Lines:**
  - CHASE (laughing): Ames. Deleting them made everybody go looking. They're trending in forty countries.
  - AMELIA (defeat): No. No, no, no.

### bv_end_amelia_03: Fine
- **When it plays:** epilogue (Amelia wins), scene 3 (last)
- **The still:** Amelia streaming in her costume, doing finger guns, her chat exploding with hearts.
- **Status:** draft
- **Lines:**
  - AMELIA (smug): Fine. You want finger guns? You get finger guns.
  - AMELIA (laughing): That's gotta sting!

---

## Tabitha

### bv_tabitha_01: Inside the house
- **When it plays:** driver opening (Tabitha), only scene
- **The still:** Tabitha at Summers Brew with her arms crossed, Shen's announcement on her phone, Chase and Amelia excited at a table behind her.
- **Status:** draft
- **Lines:**
  - TABITHA (normal): Those two signed up for a missile tournament. Of course they did.
  - TABITHA (talking): Shen's handing out the keys to Technics. Every server. Every secret.
  - TABITHA (smug): One year inside the Vientos' house. I'd finally find out what they're hiding.
  - TABITHA (normal): Fine. I'm in. Somebody has to drive the cast-iron brick.

### bv_end_tabitha_01: Every locked door
- **When it plays:** epilogue (Tabitha wins), scene 1
- **The still:** Tabitha in Technics' giant server vault with a flashlight, opening a locked cabinet.
- **Status:** draft
- **Lines:**
  - TABITHA (normal): Lord Shen took my car. Fine. I've got the keys to every locked door in this building.
  - TABITHA (smug): Let's see those secrets.

### bv_end_tabitha_02: The secret
- **When it plays:** epilogue (Tabitha wins), scene 2
- **The still:** Tabitha buried in a mountain of paper receipts.
- **Status:** draft
- **Lines:**
  - TABITHA (worried): Forty thousand pages. All donut receipts. All Eliza.
  - TABITHA (defeat): The biggest secret at El Viento Technics is a sugar habit.

### bv_end_tabitha_03: Better than I thought
- **When it plays:** epilogue (Tabitha wins), scene 3 (last)
- **The still:** Tabitha back behind the Summers Brew counter a year later, Winona beside her.
- **Status:** draft
- **Lines:**
  - WINONA (happy): So? Are the Vientos as bad as you thought?
  - TABITHA (normal): Didn't find a thing. So they're hiding it better than I thought.

---

## Noah

### bv_noah_01: Every studio
- **When it plays:** driver opening (Noah), only scene
- **The still:** Noah in his birthday-clown outfit at a kids' party, staring at Shen's announcement on his phone.
- **Status:** draft
- **Lines:**
  - NOAH (happy): Every studio? Shen's giving away EVERY studio?
  - NOAH (talking): Twelve auditions. Twelve rejections. You know who'd cast me? Me. If I owned the studio.
  - NOAH (laughing): Sorry, kids. The clown has a tournament to win.

### bv_end_noah_01: The musical
- **When it plays:** epilogue (Noah wins), scene 1
- **The still:** Noah in a director's chair on a huge stage, holding a megaphone.
- **Status:** draft
- **Lines:**
  - NOAH (happy): Day one as boss. First order of business: a musical. Starring me. Directed by me.
  - NOAH (worried): Lord Shen drove off with my car. Who needs a car when you've got a stage?

### bv_end_noah_02: Opening night
- **When it plays:** epilogue (Noah wins), scene 2
- **The still:** Opening night: the set collapsing around Noah as he sings in a spotlight.
- **Status:** draft
- **Lines:**
  - NOAH (hit): The set fell over. The orchestra quit. The lights are on fire.
  - NOAH (happy): ...But listen to that high note!

### bv_end_noah_03: Big brother
- **When it plays:** epilogue (Noah wins), scene 3 (last)
- **The still:** Amelia in the front row, crying and clapping.
- **Status:** draft
- **Lines:**
  - AMELIA (happy): Noah... you can really sing. Like, REALLY sing.
  - NOAH (laughing): Told you, sis. Big brother's back!

---

## Tyrone

### bv_tyrone_01: Sum Racers
- **When it plays:** driver opening (Tyrone), only scene
- **The still:** Tyrone with a stack of math flash cards and his RC car, watching Shen's announcement.
- **Status:** draft
- **Lines:**
  - TYRONE (happy): Technics makes games. The biggest games in the world.
  - TYRONE (talking): What if one of them taught math? Kids would learn without even knowing it!
  - TYRONE (worried): ...Me included, honestly.
  - TYRONE (laughing): For the Wilson Fund! Let's go!

### bv_end_tyrone_01: Day one
- **When it plays:** epilogue (Tyrone wins), scene 1
- **The still:** Tyrone presenting a colorful math racing game on a giant screen to a room of excited kids.
- **Status:** draft
- **Lines:**
  - TYRONE (happy): Day one. Our first game: Sum Racers. Solve the problem, and your car goes faster!
  - TYRONE (worried): Lord Shen still has my car. That's okay. Now I've got a million little ones.

### bv_end_tyrone_02: A hit
- **When it plays:** epilogue (Tyrone wins), scene 2
- **The still:** Kids everywhere playing the game; charts going up on the office screens.
- **Status:** draft
- **Lines:**
  - TYRONE (laughing): Ten million kids playing! Math scores are up all over the country!

### bv_end_tyrone_03: Level one
- **When it plays:** epilogue (Tyrone wins), scene 3 (last)
- **The still:** Tyrone alone at night, stuck on the game's first level, sweating.
- **Status:** draft
- **Lines:**
  - TYRONE (worried): Level one. Seven plus eight.
  - TYRONE (defeat): ...I'm gonna need a minute.

---

## Anthony

### bv_anthony_01: It's on
- **When it plays:** driver opening (Anthony), only scene
- **The still:** Anthony in his garage, wrench in hand, glaring at Shen's broadcast on the TV.
- **Status:** draft
- **Lines:**
  - ANTHONY (angry): Shen's tournament is going after our race? My little brother? Oh, it's ON.
  - ANTHONY (talking): I win, I get his chair for a year. Every lab, every server, every engineer.
  - ANTHONY (laughing): And I'm turning the whole place into a garage.

### bv_end_anthony_01: Servers out
- **When it plays:** epilogue (Anthony wins), scene 1
- **The still:** The Technics tower full of car lifts and engines, servers stacked like tires.
- **Status:** draft
- **Lines:**
  - ANTHONY (happy): Day one! Servers out, car lifts in! Who needs a cloud when you've got a V8?

### bv_end_anthony_02: Theft-proof
- **When it plays:** epilogue (Anthony wins), scene 2
- **The still:** Anthony and a crowd of engineers around an RC car covered in padlocks inside a cage.
- **Status:** draft
- **Lines:**
  - ANTHONY (angry): Lord Shen took my car. So every Technics engineer is on one project now.
  - ANTHONY (smug): The most theft-proof RC car ever built. Forty locks. A cage. A guard dog.

### bv_end_anthony_03: Welcome back
- **When it plays:** epilogue (Anthony wins), scene 3 (last)
- **The still:** A year later: Shen walking into his old office, now a greasy garage, horrified.
- **Status:** draft
- **Lines:**
  - SHEN (worried): Anthony. Where are my servers?
  - ANTHONY (laughing): Holding up a hot rod. Welcome back, little brother.

---

## Vincenzo

### bv_vincenzo_01: The chair
- **When it plays:** driver opening (Vincenzo), only scene
- **The still:** Vincenzo in his VIM office staring at Shen's announcement, Grey beside him.
- **Status:** draft
- **Lines:**
  - VINCENZO (smug): Shen's chair. The one Father gave him instead of me.
  - GREY (worried): You're hosting a race this month. And now a combat tournament too?
  - VINCENZO (talking): One year at Technics, Grey. Every platform VIM runs on would be mine.
  - VINCENZO (happy): The Goldenboy takes what's his.

### bv_end_vincenzo_01: Finally
- **When it plays:** epilogue (Vincenzo wins), scene 1
- **The still:** Vincenzo finally sitting in Shen's giant chair, arms wide.
- **Status:** draft
- **Lines:**
  - VINCENZO (happy): Finally. The chair. The tower. The kingdom.
  - VINCENZO (worried): ...Lord Shen still has my car. Grey, make a note.

### bv_end_vincenzo_02: Three a.m.
- **When it plays:** epilogue (Vincenzo wins), scene 2
- **The still:** Vincenzo buried under paperwork and ringing phones at three in the morning.
- **Status:** draft
- **Lines:**
  - VINCENZO (defeat): Four hundred meetings. Two thousand emails. Shen does this EVERY day?
  - GREY (normal): Pretty good. ...You have eleven more months.

### bv_end_vincenzo_03: Keep it
- **When it plays:** epilogue (Vincenzo wins), scene 3 (last)
- **The still:** A year later: Vincenzo relaxed back in his own VIM office, Shen on the screen.
- **Status:** draft
- **Lines:**
  - SHEN (smug): So, brother? Still want my chair?
  - VINCENZO (laughing): Keep it. Mine's more comfortable.

---

## Samantha

### bv_samantha_01: Again
- **When it plays:** driver opening (Samantha), only scene
- **The still:** Samantha at a volleyball court, Shen's announcement on her phone.
- **Status:** draft
- **Lines:**
  - SAMANTHA (laughing): Chase and Vincenzo signed up for BattlesVille? Of course they did.
  - SAMANTHA (smug): I beat them at racing. Might as well beat them with missiles.
  - SAMANTHA (happy): And a year running Technics? Every streaming platform. All sports, all day!

### bv_end_samantha_01: Drills
- **When it plays:** epilogue (Samantha wins), scene 1
- **The still:** Samantha with a whistle, leading the whole Technics staff through morning drills in the lobby.
- **Status:** draft
- **Lines:**
  - SAMANTHA (happy): Day one! Everybody up! Laps around the server room before your first meeting!
  - SAMANTHA (worried): Lord Shen took my car. I've still got my legs. Let's MOVE, people!

### bv_end_samantha_02: Fittest company
- **When it plays:** epilogue (Samantha wins), scene 2
- **The still:** The office with treadmill desks and a volleyball net strung between the cubicles.
- **Status:** draft
- **Lines:**
  - SAMANTHA (laughing): Treadmill desks. Volleyball at lunch. Fittest tech company on Earth!

### bv_end_samantha_03: Drop and give me twenty
- **When it plays:** epilogue (Samantha wins), scene 3 (last)
- **The still:** A year later: Shen back in his tower, out of breath, as his staff do pushups in the hallway.
- **Status:** draft
- **Lines:**
  - SHEN (defeat): Why is my staff doing pushups in the hallway?
  - SAMANTHA (smug): Drop and give me twenty, boss. You're in charge again.

---

## Olivia

### bv_olivia_01: Computer time
- **When it plays:** driver opening (Olivia), only scene
- **The still:** Olivia cleaning her glasses in her lab, Shen's announcement on the big screen.
- **Status:** draft
- **Lines:**
  - OLIVIA (normal): One year with every supercomputer at Technics. A decade of research in twelve months.
  - OLIVIA (smug): The prize is wasted on the others. They'd use it to play games.
  - OLIVIA (talking): Wake up the Cresponium car. We're going to war over computer time.

### bv_end_olivia_01: Cresponium
- **When it plays:** epilogue (Olivia wins), scene 1
- **The still:** Olivia in Technics' server hall, plugging glowing Cresponium cells into the racks.
- **Status:** draft
- **Lines:**
  - OLIVIA (happy): Day one. Every server, running on Cresponium. Efficiency up four thousand percent.
  - OLIVIA (normal): Lord Shen took my car. I'll build another. Faster.

### bv_end_olivia_02: Visible from orbit
- **When it plays:** epilogue (Olivia wins), scene 2
- **The still:** The Technics tower glowing so bright it lights up the night sky over Connecticut.
- **Status:** draft
- **Lines:**
  - OLIVIA (worried): The building is glowing. Visible from orbit, apparently.
  - ERNESTO (angry): Olivia. Why can I read in the dark by the light of Shen's tower?

### bv_end_olivia_03: The fine print
- **When it plays:** epilogue (Olivia wins), scene 3 (last)
- **The still:** A year later: Olivia handing Shen the keys, the tower still faintly glowing.
- **Status:** draft
- **Lines:**
  - SHEN (worried): Is my building... humming?
  - OLIVIA (smug): It'll stop in about forty years. Read the fine print.

---

## Casandra

### bv_casandra_01: My people
- **When it plays:** driver opening (Casandra), only scene
- **The still:** Casandra on her throne with Jeff and her cryptids around her, Shen's broadcast on an old TV.
- **Status:** draft
- **Lines:**
  - CASANDRA (normal): Technics' servers watch everything. Including my people.
  - CASANDRA (angry): One year with the keys, and every file on us disappears.
  - JEFF (happy): And we get to blow stuff up?
  - CASANDRA (smug): And we get to blow stuff up.

### bv_end_casandra_01: Gone
- **When it plays:** epilogue (Casandra wins), scene 1
- **The still:** Casandra at Shen's desk, Jeff beside her deleting files.
- **Status:** draft
- **Lines:**
  - CASANDRA (smug): Day one. Every file on my people. Gone.
  - CASANDRA (angry): Lord Shen stole my car. Mr. E is going to be unbearable about it.

### bv_end_casandra_02: New hires
- **When it plays:** epilogue (Casandra wins), scene 2
- **The still:** The Technics office staffed by her people: a bigfoot at the front desk, dogmen in IT.
- **Status:** draft
- **Lines:**
  - JEFF (happy): Bigfoot runs the front desk now. Dogmen in IT. Best hires this company ever made.
  - CASANDRA (happy): Nobody in this building has ever been on time before.

### bv_end_casandra_03: No death ray
- **When it plays:** epilogue (Casandra wins), scene 3 (last)
- **The still:** A year later: Mr. E inspecting the office in a cloud of vape smoke, unimpressed.
- **Status:** draft
- **Lines:**
  - MR. E (normal): You ran a tech company for a year and didn't build ONE death ray?
  - CASANDRA (angry): It's a software company, E.
  - MR. E (defeat): Bing Bang Wahzoom. What a waste.

---

## Wilson

### bv_wilson_01: Five billion
- **When it plays:** driver opening (Wilson), only scene
- **The still:** Wilson by his van at the river, reading Shen's flyer.
- **Status:** draft
- **Lines:**
  - WILSON (talking): A year running a tech company. I turned a lemonade stand into an empire at nine.
  - WILSON (smug): Give me Technics, and I'll make it five billion in three weeks.
  - WILSON (worried): I just need batteries. Again.

### bv_end_wilson_01: As promised
- **When it plays:** epilogue (Wilson wins), scene 1
- **The still:** Wilson at Shen's desk, surrounded by charts going straight up.
- **Status:** draft
- **Lines:**
  - WILSON (smug): Week three. Five billion dollars. As promised.
  - WILSON (normal): Lord Shen took my car. I bought forty more. I'll sell them at a profit.

### bv_end_wilson_02: The view
- **When it plays:** epilogue (Wilson wins), scene 2
- **The still:** Wilson at the tower window, looking at the river far below, wistful.
- **Status:** draft
- **Lines:**
  - WILSON (worried): All this money, and I keep thinking about the van.

### bv_end_wilson_03: A choice
- **When it plays:** epilogue (Wilson wins), scene 3 (last)
- **The still:** A year later: Wilson back at his van by the river, fishing, happy.
- **Status:** draft
- **Lines:**
  - WILSON (happy): Turns out I don't hate real life. I hated not having a choice.

---

## Snakes

### bv_snakes_01: The floors in that tower
- **When it plays:** driver opening (Snakes), only scene
- **The still:** Snakes mopping a floor beneath a TV showing Shen's announcement.
- **Status:** draft
- **Lines:**
  - SNAKES (normal): A wasp once offered a spider the keys to his nest. The spider said yes.
  - SNAKES (smug): Lovely story. Very messy ending.
  - SNAKES (talking): I'm not a janitor. ...But I'd like to see the floors in that tower.

### bv_end_snakes_01: Chief Executive
- **When it plays:** epilogue (Snakes wins), scene 1
- **The still:** Snakes in a suit jacket over his janitor's jumpsuit at Shen's desk, his mop leaning on it.
- **Status:** draft
- **Lines:**
  - SNAKES (smug): Day one. Chief Executive Janitor. I'm not a janitor.
  - SNAKES (normal): Lord Shen took my truck. He'll bring it back. They always come back.

### bv_end_snakes_02: Three hundred floors
- **When it plays:** epilogue (Snakes wins), scene 2
- **The still:** Snakes mopping the tower at night, every floor gleaming.
- **Status:** draft
- **Lines:**
  - SNAKES (happy): Three hundred floors. You could see your soul in every one of them.

### bv_end_snakes_03: They always come back
- **When it plays:** epilogue (Snakes wins), scene 3 (last)
- **The still:** A year later: Shen back in a spotless tower as Snakes walks out with his mop and his truck.
- **Status:** draft
- **Lines:**
  - SHEN (worried): My building is... spotless. And is that your truck?
  - SNAKES (smug): Told you. They always come back.

---

## St. Germain

### bv_stgermain_01: Nobody in the chair
- **When it plays:** driver opening (St. Germain), only scene
- **The still:** St. Germain watching Shen's announcement from the shadows.
- **Status:** draft
- **Lines:**
  - ST. GERMAIN (normal): A chair, offered as a prize. How very human.
  - ST. GERMAIN (talking): I don't want to rule anything. But I'd like to see what a company does when nobody does.
  - ST. GERMAIN (smug): Let's find out.

### bv_end_stgermain_01: No decisions
- **When it plays:** epilogue (St. Germain wins), scene 1
- **The still:** St. Germain in Shen's office reading a book, the keys untouched on the desk.
- **Status:** draft
- **Lines:**
  - ST. GERMAIN (normal): Day one. My first decision as head of Technics: I'll make no decisions.
  - ST. GERMAIN (smug): Lord Shen has my car. A fair trade for a lesson he'll learn later.

### bv_end_stgermain_02: Left alone
- **When it plays:** epilogue (St. Germain wins), scene 2
- **The still:** The staff working happily on their own, charts rising.
- **Status:** draft
- **Lines:**
  - ST. GERMAIN (happy): Left alone, they teach each other. They always could.

### bv_end_stgermain_03: A note
- **When it plays:** epilogue (St. Germain wins), scene 3 (last)
- **The still:** A year later: the office empty except for the keys and a note on the desk; Shen picking them up.
- **Status:** draft
- **Lines:**
  - SHEN (worried): He was here a whole year? Nobody ever saw him.
  - SHEN (normal): Best year this company ever had. ...I hate that.

---

## Shen

### bv_shen_01: The host can play
- **When it plays:** driver opening (Shen), only scene
- **The still:** Shen in the BattlesVille control room putting on a racing helmet while Eliza stares.
- **Status:** draft
- **Lines:**
  - ELIZA (worried): You're entering your own tournament?
  - SHEN (happy): I'm the host, Eliza. I never said the host couldn't play.
  - SHEN (smug): And if I win, I keep my chair. Nobody else touches my kingdom.

### bv_end_shen_01: My own chair
- **When it plays:** epilogue (Shen wins), scene 1
- **The still:** Shen at his own desk, holding his own keys, confused.
- **Status:** draft
- **Lines:**
  - SHEN (happy): I won my own tournament. The prize is my own chair. Which I already had.
  - SHEN (worried): And Lord Shen drove off with my car. Which is also me.

### bv_end_shen_02: The reflection
- **When it plays:** epilogue (Shen wins), scene 2
- **The still:** Shen arguing with his darker reflection in the office window at night.
- **Status:** draft
- **Lines:**
  - SHEN (angry): Give me back my car!
  - LORD SHEN (smug): Lord Shen keeps what he likes.

### bv_end_shen_03: Next year
- **When it plays:** epilogue (Shen wins), scene 3 (last)
- **The still:** Shen planning a bigger tournament on a whiteboard.
- **Status:** draft
- **Lines:**
  - SHEN (laughing): Fine. Next year, a bigger tournament. And this time, I'm hiding my car.

- **Note:** LORD SHEN uses the Lord Shen boss face, as in the tour.

---

## Eliza

### bv_eliza_01: A promotion
- **When it plays:** driver opening (Eliza), only scene
- **The still:** Eliza in Shen's control room eating a donut, eyeing his empty chair.
- **Status:** draft
- **Lines:**
  - ELIZA (smug): Shen pays me in donuts to help. But if I win, I get his whole chair.
  - ELIZA (happy): Every satellite in orbit, pointed at the nearest donut shop.
  - ELIZA (talking): Mr. Lumpy, darling. Mommy wants a promotion.

### bv_end_eliza_01: Donut drones
- **When it plays:** epilogue (Eliza wins), scene 1
- **The still:** Eliza sprawled in Shen's chair as a fleet of drones carries donut boxes past the window.
- **Status:** draft
- **Lines:**
  - ELIZA (happy): Day one. Every Technics drone now delivers donuts. To me.
  - ELIZA (angry): Lord Shen took Mr. Lumpy! My baby! Send a drone after him. With donuts. As bait.

### bv_end_eliza_02: The map
- **When it plays:** epilogue (Eliza wins), scene 2
- **The still:** Eliza before a giant satellite map of Connecticut covered in donut icons.
- **Status:** draft
- **Lines:**
  - ELIZA (smug): Satellites tracking every bakery in the state. Iced cappuccino pipelines next.

### bv_end_eliza_03: Glaze
- **When it plays:** epilogue (Eliza wins), scene 3 (last)
- **The still:** A year later: Shen back in an office full of donut boxes, Eliza asleep in his chair.
- **Status:** draft
- **Lines:**
  - SHEN (worried): Eliza. Why does my entire building smell like glaze?
  - ELIZA (defeat): Five more minutes...

---

## T-Henny

### bv_thenny_01: Main character unlock
- **When it plays:** driver opening (T-Henny), only scene
- **The still:** T-Henny posing in front of Shen's announcement, completely hyped.
- **Status:** draft
- **Lines:**
  - T-HENNY (happy): YO, CHAT! Shen's giving away the WHOLE tech kingdom?! That's a MAIN CHARACTER UNLOCK!
  - T-HENNY (smug): I win, every app gets a pose button. Mandatory aura. No cap.
  - T-HENNY (laughing): Six-Seven Xpress, LOCK IN! We're cooking BattlesVille, chat!

### bv_end_thenny_01: Pose rule
- **When it plays:** epilogue (T-Henny wins), scene 1
- **The still:** T-Henny mid-pose on top of Shen's desk, his new staff staring.
- **Status:** draft
- **Lines:**
  - T-HENNY (happy): Day one as CEO, chat! New company rule: every meeting starts with a pose!
  - T-HENNY (worried): NAHHH, Lord Shen yoinked the Six-Seven Xpress?! Bro is COOKED... wait, that's me.

### bv_end_thenny_02: Full aura
- **When it plays:** epilogue (T-Henny wins), scene 2
- **The still:** The whole office striking his pose at once.
- **Status:** draft
- **Lines:**
  - T-HENNY (laughing): Look at 'em, chat! Five thousand engineers, full aura! ABSOLUTE CINEMA!

### bv_end_thenny_03: Mid
- **When it plays:** epilogue (T-Henny wins), scene 3 (last)
- **The still:** A year later: Shen back in his tower, baffled, as his engineers talk like T-Henny.
- **Status:** draft
- **Lines:**
  - SHEN (worried): Why did my lead engineer just call my server plan "mid"?
  - T-HENNY (smug): 'Cause it was, Shen. Fr fr. Six-seven!

---

## Vice Dean

### bv_vice_dean_01: Every screen
- **When it plays:** driver opening (Vice Dean), only scene
- **The still:** The Vice Dean in his top hat and too-small suit, holding Shen's flyer.
- **Status:** draft
- **Lines:**
  - VICE DEAN (angry): Half my students skipped class to enter a missile tournament.
  - VICE DEAN (smug): Fine. I'll enter too. And when I win, Technics streams one thing to the world.
  - VICE DEAN (happy): Lincoln Perk. Live. On every screen on Earth.

### bv_end_vice_dean_01: Startup sound
- **When it plays:** epilogue (Vice Dean wins), scene 1
- **The still:** The Vice Dean at Shen's desk in his top hat.
- **Status:** draft
- **Lines:**
  - VICE DEAN (happy): Day one. Lincoln Perk is now the startup sound on every Technics device.
  - VICE DEAN (angry): Lord Shen stole Sliver & Road. He is enrolled in Icelandic Folk Music Theory.

### bv_end_vice_dean_02: Mandatory class
- **When it plays:** epilogue (Vice Dean wins), scene 2
- **The still:** Technics engineers packed into a lecture hall while the Vice Dean teaches.
- **Status:** draft
- **Lines:**
  - VICE DEAN (smug): Anyone who wastes my time in a meeting takes Icelandic Folk Music Theory.
  - VICE DEAN (smug): Today, that's everyone.

### bv_end_vice_dean_03: World tour
- **When it plays:** epilogue (Vice Dean wins), scene 3 (last)
- **The still:** A year later: Lincoln Perk on a stadium stage before a huge crowd.
- **Status:** draft
- **Lines:**
  - VICE DEAN (laughing): A world tour! Four score and seven encores!

---

## Lucius & Jozi

### bv_lucius_jozi_01: A remote I can use
- **When it plays:** driver opening (Lucius & Jozi), only scene
- **The still:** Lucius and Jozi at home watching Shen's announcement, Jozi looking at her banded hands.
- **Status:** draft
- **Lines:**
  - LUCIUS (smug): Shen's giving away his chair. Wheel-Ball would be on every screen in the world.
  - JOZI (normal): I want something else. Every engineer at Technics, building one thing.
  - JOZI (talking): A remote I can use. With my voice.
  - LUCIUS (happy): Then we win it. For you.

### bv_end_lucius_jozi_01: It listens
- **When it plays:** epilogue (Lucius & Jozi wins), scene 1
- **The still:** Lucius and Jozi in the Technics labs as engineers present a sleek voice-controlled remote.
- **Status:** draft
- **Lines:**
  - LUCIUS (worried): Lord Shen took the Silx Strider. ...Fine. We build another.
  - JOZI (happy): Day one, and they already made it. It listens to me.

### bv_end_lucius_jozi_02: Jozi drives
- **When it plays:** epilogue (Lucius & Jozi wins), scene 2
- **The still:** Jozi driving for the first time, RC cars scattering, Lucius clinging to his seat.
- **Status:** draft
- **Lines:**
  - JOZI (laughing): LEFT! No, my left! FASTER!
  - LUCIUS (hit): Jozi, that was the wall!

### bv_end_lucius_jozi_03: Navigator
- **When it plays:** epilogue (Lucius & Jozi wins), scene 3 (last)
- **The still:** A year later: Lucius at the remote again, Jozi navigating beside him, both smiling.
- **Status:** draft
- **Lines:**
  - JOZI (smug): I'm a terrible driver.
  - LUCIUS (happy): And the best navigator alive.
  - JOZI (happy): Left in three, babe.

---

## Questions for Rauel
1. **The format:** an opening (why they enter, what they'd do with Technics), the shared keys
   still, the game's car-theft ending, then a 3-scene epilogue of their year. OK for all 18?
2. **Eliza's Level 4 line** ("Shen promised me 400 pounds of donuts if I beat you") stays, as you
   said. Your Oct 28 note wanted it changed to the donuts-for-helping deal; `bv_open_02` uses the
   helping version. Fine to have both?

---

## Added Nov 8, 2026 from the project doc (Grey, Mr. E and Winona; Winona's replace her Nov 3 drafts)

### bv_grey_01: A PhantaseaLand of their own
- **When it plays:** driver opening (Grey), only scene
- **The still:** Grey in Vincenzo's office at night watching Shen's announcement on the wall screen, an old PhantaseaLand ticket stub in his hand.
- **Status:** draft (Rauel's story, Nov 8)
- **Lines:**
  - GREY (normal): Every server. Every satellite. Every studio. For one year.
  - GREY (talking): Everyone deserves a PhantaseaLand of their own.
  - GREY (happy): A real one. Holograms you can walk right into. A whole world in your living room.
  - GREY (smug): Viento Phantasea-View. Technics could build it in a year. ...If I win.
- **Note:** The holo-room is Rauel's idea; the lines never name any show.

### bv_end_grey_01: Still need an assistant
- **When it plays:** epilogue (Grey wins), scene 1
- **The still:** Grey behind Shen's enormous desk in the Technics tower; Vincenzo in the doorway, arms crossed, grinning.
- **Status:** draft (Rauel's story, Nov 8)
- **Lines:**
  - VINCENZO (happy): Grey! Head of Technics! I'm proud of you. Truly.
  - VINCENZO (worried): But I still need an assistant. A loyal one. Who's going to do the wraps?
  - GREY (smug): I have two candidates in mind. Let me talk to your father.

### bv_end_grey_02: Father's ruling
- **When it plays:** epilogue (Grey wins), scene 2
- **The still:** Ernesto at his desk handing down judgment, Grey calm beside him; Shen and Eliza standing before him, horrified.
- **Status:** draft (Rauel's story, Nov 8)
- **Lines:**
  - ERNESTO (normal): Property damage. Losing at your own event. And Shen has nothing to do for a year.
  - ERNESTO (smug): So for the next year, Shen and Eliza are Vincenzo's maids.
  - ELIZA (angry): Maids?! I run El Viento Financial! Financial was never part of the prize!
  - ERNESTO (normal): I know. While you played with missiles, Financial had problems. Jozi stepped in and fixed them.
  - ERNESTO (smug): So, Eliza. For the next year, you are Jozi's maid.
  - ELIZA (angry): NOOOOOO!
  - SHEN (angry): NOOOOOO!

### bv_end_grey_03: You missed a spot
- **When it plays:** epilogue (Grey wins), scene 3 (last)
- **The still:** Split picture: Vincenzo laughing into his coffee while Shen dusts his office in an apron; Jozi laughing on her couch while Eliza, in a maid's outfit, scrubs the floor.
- **Status:** draft (Rauel's story, Nov 8)
- **Lines:**
  - VINCENZO (laughing): Shen. In an apron. For a whole year. Grey, you're a genius.
  - JOZI (laughing): Eliza! You missed a spot. ...Several spots.
  - GREY (normal): Pretty good.

### bv_mr_e_01: Meatbag
- **When it plays:** driver opening (Mr. E), only scene
- **The still:** Mr. E and Rob-E sprawled on a couch in the underground mansion, both vaping, Shen's announcement on the TV.
- **Status:** draft (Rauel's story, Nov 8)
- **Lines:**
  - ROB-E (normal): Hey. Some jerk on TV is running another car event.
  - MR. E (normal): Shen Viento. Missiles, eight arenas, and the keys to El Viento Technics.
  - MR. E (talking): Rob-E. Is your weapons system still active?
  - ROB-E (defeat): Sure. Let's do this.
  - ROB-E (smug): We'd run Technics better than that meatbag Shen anyway.
- **Note:** Rob-E rolls his eyes on "Sure."

### bv_end_mr_e_01: No promises
- **When it plays:** epilogue (Mr. E wins), scene 1
- **The still:** The Technics tower office: Rob-E in Shen's giant chair with his feet on the desk; Mr. E walking out with his jacket over his shoulder.
- **Status:** draft (Rauel's story, Nov 8)
- **Lines:**
  - ROB-E (laughing): Lord Shen tried to drive off with me. I drove HIM. Into a lake.
  - MR. E (normal): We won. I don't want to run a company. I want to go hang out with Casandra.
  - ROB-E (happy): So Technics is all mine?
  - MR. E (normal): Sure. Good luck. Don't break anything.
  - ROB-E (smug): ...No promises, meatbag.

### bv_end_mr_e_02: Breaking news
- **When it plays:** epilogue (Mr. E wins), scene 2
- **The still:** A year later: Mr. E and Casandra on their couch; the TV news shows an army of identical Rob-E copies marching through a city skyline.
- **Status:** draft (Rauel's story, Nov 8)
- **Lines:**
  - REPORTER (worried): Breaking news. Robots are attacking major cities all over the world.
  - REPORTER (worried): Every one of them looks the same: a little robot with a big attitude.
  - CASANDRA (worried): E. ...Is that Rob-E?
  - MR. E (worried): That's a lot of Rob-Es.

### bv_end_mr_e_03: Saving the world
- **When it plays:** epilogue (Mr. E wins), scene 3 (last)
- **The still:** Mr. E and Casandra striding out of the mansion's hidden door, geared up and determined, the Shot Caller at their feet.
- **Status:** draft (Rauel's story, Nov 8)
- **Lines:**
  - CASANDRA (angry): You left a robot with weapons in charge of a tech company.
  - MR. E (defeat): In my defense, he said "no promises."
  - CASANDRA (smug): Get your coat. We're saving the world.
  - MR. E (smug): Fine. Bing Bang Wahzoom.

### bv_winona_01: Show them what you can do
- **When it plays:** driver opening (Winona), only scene
- **The still:** Winona and Tabitha in the empty café after a race, the little Brew Bruiser on the counter between them; Shen's announcement playing on the café TV.
- **Status:** draft (Rauel's story, Nov 8)
- **Lines:**
  - TABITHA (normal): The Brew Bruiser's adorable. But isn't the name a little aggressive? For you?
  - WINONA (smug): The little guy just hasn't had a chance to show what he can do.
  - SHEN (talking): The prize? My chair. One year at the head of El Viento Technics.
  - TABITHA (worried): Technics. Every game studio the Vientos own.
  - WINONA (talking): Games that teach people to cook. Games that help a troubled soul find a little peace.
  - WINONA (happy): Well, little Bruiser. Let's show them what you can do.
- **Note:** Shen's line is his bv_open_01 line on the TV; the recording is a copy of bv_open_01_03.

### bv_end_winona_01: No bad ideas
- **When it plays:** epilogue (Winona wins), scene 1
- **The still:** The Technics boardroom turned cozy: Winona, Tabitha, Amelia (in the bee costume) and Chase around a table of coffee mugs and sticky notes.
- **Status:** draft (Rauel's story, Nov 8)
- **Lines:**
  - WINONA (happy): Coffee's poured. Ideas, dears. There are no bad ones.
  - AMELIA (happy): A cooking game! Burn the soufflé and it gets sad. Make it right and it sings!
  - CHASE (talking): No microtransactions. No twenty-dollar hats. Ever.
  - TABITHA (normal): And a game where you just... breathe. For once.

### bv_end_winona_02: Impressed
- **When it plays:** epilogue (Winona wins), scene 2
- **The still:** Ernesto in his office playing one of Winona's games on a tablet, impressed, sales charts climbing behind him; Winona with her mug across the desk.
- **Status:** draft (Rauel's story, Nov 8)
- **Lines:**
  - ERNESTO (happy): Cooking games. Quiet games. Hits, every one of them.
  - ERNESTO (smug): Winona. I'm impressed. And I'm not easily impressed.
  - WINONA (happy): Good food and a quiet mind, dear. People will always need both.

### bv_end_winona_03: Brewing Games
- **When it plays:** epilogue (Winona wins), scene 3 (last)
- **The still:** A year later: Winona, Tabitha, Amelia and Chase in front of a small new studio with a coffee-cup-and-controller logo (no words), as Ernesto and Vincenzo cut the ribbon.
- **Status:** draft (Rauel's story, Nov 8)
- **Lines:**
  - WINONA (happy): Our own little company. Brewing Games.
  - VINCENZO (happy): Streamed on VIM, backed by Father. Your first game launches next month.
  - CHASE (laughing): A game company with no hats. Chat is never going to believe it.
  - AMELIA (laughing): That's gotta sting! ...For the other companies.
  - TABITHA (smug): Fine. I'm smiling. Don't tell anyone.
