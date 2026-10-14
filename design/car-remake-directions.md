# Car remakes: match the concept (for ChatGPT), Oct 13, 2026

The first round of models works in the game, but each one drifted from its concept image: boxier, flatter, with smaller details and different proportions. These directions ask for a **fresh build from the concept image alone**: the old models aren't attached or reused.

What changes from the first round:
- **No driver requirements.** Drivers won't sit in these cars in this game, so there are no seat markers, no hand targets, no fit test and no detailed interior. The triangle budget goes into the outside.
- **The concept image is the blueprint.**

The concepts are in the repo at `design/concepts/cars/`.

How to use this in a fresh ChatGPT session, one car at a time:
1. Attach **only the car's concept image**. Don't attach the old GLB or package.
2. Paste **the shared block**, then that **car's block**.
3. Send the package back here. Claude prepares it, renders it in the game next to the concept, and puts it in that driver's slot.

---

## Shared block (paste first, every car)

> Build this vehicle from scratch as a game-ready 3D model that matches the attached concept image as closely as you can. The concept is the blueprint: silhouette, proportions, colours and every visible detail.
>
> **How to match the concept:**
> - Use the concept's views as reference images in Blender and match the outline in front, side and three-quarter views.
>   - Height, length, roof line, bonnet length, wheel-arch positions, overhangs and stance should all line up with the concept.
> - **Model smooth, sculpted surfaces, not stacked boxes.** Use subdivision, bevels and curved panels wherever the concept is rounded. Keep crisp creases only where the concept has them.
> - Copy each detail's **size and position** from the concept: lights, grille, intakes, stripes, decals, wings, racks and props. Don't shrink or simplify them.
> - Pick the colours from the concept image. Glossy paint stays glossy; chrome and gold are reflective.
> - **Before you export:** render the same views as the concept and put them side by side with it. Fix anything that doesn't match, then repeat. Include the final side-by-side sheet in the package.
>
> **What to leave out:**
> - Tyres and wheels: the game adds its own big RC tyres. Do shape the wheel arches and body height around the tyres as the concept shows them.
> - Drivers and a detailed interior. Behind slightly tinted glass, a simple cabin is enough: seats, a dash and a steering-wheel shape.
> - Any badge, logo, lettering, number or brand emblem, even where the concept image shows one.
> - Damage: no dent shape keys, breakable-part nodes or damage textures. The game doesn't show car damage.
>
> **Game format:**
> - GLB for Godot 4, metres, Y up, front facing −Z, origin on the ground at the centre.
> - Four empty nodes at the wheel centres, **Hub_FL, Hub_FR, Hub_RL, Hub_RR**, each with uniform scale equal to the wheel-arch radius.
> - **Under 40,000 triangles.** Spend them on the outside.
> - A closed underbody, with no chassis plate sticking out.
>
> **Materials:**
> - **Paint** is the main body colour only, because the player can recolour it.
> - Fixed colours go on their own materials: Stripe, Accent, Chrome, Trim, Glass, Lights and so on.
>
> **Opening parts** (the doors, bonnet, boot or bed lid, and any others the concept shows open):
> - Each opening part sits under a pivot node (Door_L, Door_R, Hood, Trunk, and so on) on its hinge line, as a direct child of the root.
> - Each pivot needs a `<Part>_Open` clip (0.6 s) that moves only that pivot, plus `hinge_axis` / `open_angle_deg` custom properties.
> - A sliding door gets `slide_axis` / `slide_distance` custom properties instead.
> - Opening parts need a finished inner face. Behind them, simple finished panels are enough.
>
> **Deliver:**
> - the GLB, the .blend and textures
> - the concept side-by-side sheet
> - a README with sources and licences (your own work under CC0, or CC0 assets), the triangle count, and the node, material and animation names

---

## Per-car blocks (paste after the shared block)

### Amelia: Bee Mobile (light)

> **Mistakes to avoid:** don't make it a boxy jeep, with flat sides, a square cab, small lights, a small bed lid with thin stripes, or tiny wings.
>
> **Match the concept:**
> - **Cab:** a round, bubbly cab with a **domed roof** and soft, curved sides. The pillars curve, and the windscreen is rounded at the corners. A short, puffy, rounded nose.
> - **Face:**
>   - **Two very large round headlights**, each in a **thick glossy black ring**, filling the upper corners of the face like big eyes.
>   - Between and below them, a **wide honeycomb grille curved into a smile**, set in a black surround.
>   - Small round amber marker lights at the outer corners.
>   - A **chunky black bumper** with a small square light in its centre.
> - **Fenders:** thick, round, black fender flares that hug the arches.
> - **The bed lid:** a **big round dome**, taller than the bed sides and bulging out like a bee's abdomen, with **four or five broad black stripes** wrapping fully around it. It opens upward.
> - **Wings:** two **large smoky see-through wings**, as tall as the cab roof is long, standing up behind the cab with visible vein outlines.
> - **Antennae:** two curved roof antennae with **big black ball tips**.
> - **At the back:** a black pointed **stinger** hitch. Round red and amber tail lights in a vertical pair on each corner.
> - **Colours:** glossy honey yellow, glossy black, smoky glass.

### Anthony: Fix-n-Go (medium)

> **Mistakes to avoid:** don't shrink the supercharger, give the grille only a few bars, make the side pipes plain, or understate the details.
>
> **Match the concept:**
> - **Supercharger:** a **large polished chrome supercharger** with a **three-barrel intake scoop** and a pulley, rising well above the bonnet through a cut-out. It's the first thing you see.
> - **Front:**
>   - A **wide chrome grille with many thin horizontal bars** (about eight) in a chrome frame.
>   - Two large square headlights in chrome bezels at its ends, glowing warm white.
>   - Small amber lamps below.
>   - A heavy **black tubular push bar** with chrome tips.
> - **Flares:** **bright riveted steel flares** around every arch, polished silver with visible rivets.
> - **Side pipes:** below each door, a **chrome side pipe with a perforated heat shield** (rows of round holes), ending just ahead of the rear wheel.
> - **Roof rack:** the rails are **giant chrome wrenches**, with open-end heads at all four corners, holding a **black spare tyre strapped down with orange straps**.
> - **Body:** a burnt-orange upper body over a **navy** lower body, split by a thin **cream pinstripe** that runs all the way round. A chrome rear bumper.
> - **Back:** two rear doors with windows and tall vertical red tail lights.
> - **Inside the opened rear doors and side door:** a red rolling toolbox, a pegboard of tools and a bench with a blue vice. Keep these simple but colourful.

### Casandra: Shot Caller (medium)

> **Mistakes to avoid:** don't make a small, tall, bubbly sedan with plain black plates for wings. The concept is a **long, low, sleek hypercar**.
>
> **Match the concept:**
> - **Body:**
>   - **Long, low and wide**, with a **long pointed nose** that sweeps up into a narrow, set-back cockpit bubble with a smooth fastback.
>   - **Deep sidepods** with large black intakes behind the doors.
>   - The body is about as low as the tops of the wheels. The wheels stand fully outside the body.
> - **Front wing:** a **full-width two-element front wing** in gloss black, with gold edges and **upright end plates cut with crescent-moon shapes**. Keep its span no wider than the sidepods; the game places its tyres just outside the widest part of the body.
> - **Rear wing:** a **tall rear wing on two curved gold swan-neck struts**, with large end plates carrying gold crescents and stars.
> - **Roof:** a **smoky purple crystal ball** held in a **gold claw cradle**.
> - **Face:** **narrow, half-lidded headlights** with a **glowing gold crescent** sweeping under each one, and a dark intake below. Gold pinstripes run down the nose.
> - **Back:** a single **curved crescent-shaped red tail light** spanning the tail, over a black diffuser.
> - **Body detail:** deep glossy wine-red paint, black lower body, and **thin gold lines and small gold stars and crescents** scattered across the body, nose, doors and wings.
> - **Doors and cabin:** rear-hinged doors, with plum velvet seats behind tinted glass.

### Chase: Silver Striker (medium)

> **Mistakes to avoid:** don't make a boxy 1980s sedan. The concept is a **modern, swoopy coupé-crossover**.
>
> **Match the concept:**
> - **Body:**
>   - A **tall crossover body with a dramatic coupé roofline** that slopes in one smooth curve from the windscreen down to a short tail.
>   - Smooth, muscular sides with a high shoulder line.
>   - **Black wheel-arch cladding** and black lower sills all round.
> - **Face:**
>   - **Slim, angled LED headlights** with a ring-shaped daytime light inside, sharp and focused.
>   - A **large black mesh grille in a silver frame**.
>   - **Two big round rally lamps** mounted low in the bumper.
>   - A **silver skid plate** under the nose.
> - **Bonnet:** a raised **bonnet scoop** with **silver strakes** across it like football laces.
> - **Silver linings:** silver trim strips along the sills, round the windows and on the mirror caps.
> - **Back:**
>   - A **full-width slim red LED tail-light bar**, twin exhausts in a silver diffuser, and **red mud flaps**.
>   - On the roof edge, the **goalpost wing**: two **tall silver uprights** with a crossbar.
> - **Colours:** deep dark blue, gloss black and silver, with dark-tinted glass.

### Noah: Bungler (heavy)

> **Mistakes to avoid:** don't make the cargo box square-cornered, flat-sided and van-like. The concept is **soft and pillowy**.
>
> **Match the concept:**
> - **Body:** a **rounded, puffy van**.
>   - Every corner of the box and cab is **heavily rounded**, and the sides bulge slightly outward.
>   - The roof is a **white cap** that wraps the top edge.
>   - A short, rounded nose that flows smoothly into the windscreen.
> - **Face, like a big friendly smile:**
>   - **Thin, curved LED headlights** sweeping round the front corners.
>   - A **big black mesh grille shaped like a wide smile** across the lower front.
> - **Stripe:** a thin **green, white and red** stripe along each side at belt height.
> - **Back:**
>   - **Tall vertical red tail-light strips** at the rear corners.
>   - A small **roof-edge spoiler lip**.
>   - A **wheelie bar** with two small wheels sticking out behind.
> - **Mascot:** a big glossy **blue balloon dog** on the roof, made of puffy sausage shapes, and a small one on the dash.
> - **Doors:** sliding cab and side doors, and twin rear doors.
> - **Stance:** a tall, monster-van stance over big tyres, with red shocks visible.

### Olivia: Faxduntkare (heavy, monster tyres)

> **Mistakes to avoid:** don't let the cab read as black. The concept is **dark gunmetal silver**, with bold glowing blue outlines.
>
> **Match the concept:**
> - **Paint:** **dark metallic gunmetal silver** on the cab, bed and panels, the Paint material. Black is only for the frame, bumpers and trim.
> - **Glow:** **thick glowing electric-blue strips** outlining every panel edge, the doors, the bed and the cab corners. Add circuit-trace lines across the panels and **blue glowing rings** on the capacitor-bank windows.
> - **Face:**
>   - **Two big rectangular headlights in thick dark frames joined by a bridge**, like glasses, with a **blue glowing rim** round each lens.
>   - **Two short horizontal blue light bars** below them.
>   - A heavy black bumper with tow shackles.
> - **Stacks:** **tall chrome exhaust stacks** behind the cab with **glowing blue caps**, and blue marker lights on the roof.
> - **Bed:** a short bed with a drop-down tailgate. In it, a **big Tesla coil**: a thick **copper-wound column** under a **large polished chrome doughnut**, with a few frozen blue lightning arcs.
> - **Side boxes:** capacitor banks with glowing blue windows under the doors, and a ladder to the cab.
> - **Stance:** a monster-truck stance. Set the four hub nodes' scale to **0.64**, and the game gives it its biggest tyres.

### Samantha: Velvet Assassin (medium)

> **Mistakes to avoid:** don't make the details small.
>
> **Match the concept:**
> - **Cabin:** a rounder, egg-shaped cabin.
> - **Spare tyre:** a **big chunky spare tyre** strapped flat on the front lid with purple straps.
> - **Face:** slim smiling headlights, and **two round rally lamps on a black tube bumper** over a **brushed-steel skid plate shaped like a smile**.
> - **Flowers:** **large hibiscus flowers** in red and pink with green leaves on each door.
> - **Roof rack:** a black rack with a **long pink-and-purple surfboard**, a **volleyball in a net bag** and a light bar.
> - **Back:**
>   - The bodywork is cut away to show a **detailed exposed flat engine** inside a **purple tube cage**.
>   - Slim red tail lights.
>   - Long-travel **purple shocks** visible.
> - **Colours:** glossy vivid purple with black flares.

### Snakes: Sneak Trick (heavy, monster tyres)

> **Mistakes to avoid:** don't make the rust random blotches. The concept's rust has a **regular snake-scale pattern**.
>
> **Match the concept:**
> - **Body:** a boxy 1970s van, weathered grey. The rust is a **regular diamond snake-scale pattern** in orange-brown, spread over the panels and fading into grey. **Green-brown swamp mud** covers the lower third.
> - **Face:**
>   - **Four round amber headlights with vertical slit pupils**, two each side.
>   - In between, a dark grille of **thick vertical bars like fangs**.
>   - A chrome bumper.
>   - A **coiled cobra hood ornament**, and a scoop on the short bonnet.
> - **Sides:** **big chrome headers coiling like snakes** along the lower body, and a round **porthole** window high on each side.
> - **Roof:** **four tall chrome intake stacks**.
> - **Back:** **loose rear doors** with olive-green insides, and a **big chrome-detailed V8** filling the cargo bay. Give both rear doors the custom properties `free_swing` = true, `swing_min_deg` = 0 and `swing_max_deg` = 160, plus a looping 1.2 s **Trunk_Swing** clip of both doors flapping loosely.
> - **Stance:** a monster-truck stance. Set the four hub nodes' scale to **0.62**.

### Tabitha: Silent Knight (medium)

> **Mistakes to avoid:** don't leave the rear windows clear, hide the casket, or use one lamp per side instead of two.
>
> **Match the concept:**
> - **Stance:** low and long, with a 1980s turbo-wagon hearse stance.
> - **Front:**
>   - **Two square headlamps on each side** with **amber corner lights**.
>   - A **horizontal-slat chrome grille**.
>   - A **front intercooler** visible in the lower intake.
>   - Big black bumpers.
> - **Rear section:**
>   - A **black textured vinyl rear roof and quarters**.
>   - **Chrome landau bars curving into a heart** on each side.
>   - A **small black heart** on each front door.
> - **Curtains:** **black curtains drawn closed across the rear side windows and the rear door window**, gathered with small ties.
> - **The casket:** behind the side-hinged rear door, a **black heart-shaped casket with chrome handles** on a **polished chrome roller deck**, clearly visible when the door opens.
> - **Small details:** a small roof spoiler and one exhaust.
> - **Colours:** gunmetal grey paint, black vinyl and chrome.

### Tyrone (heavy; name to come)

> **The vehicle:** a huge boxy luxury SUV in **bright orange with purple parts**, from the concept.
>
> **Match the concept:**
> - **Face:**
>   - A **big chrome-framed mesh grille**.
>   - **Slim blue-white LED headlights** at the grille's top corners.
>   - **Round fog lamps** in black surrounds.
>   - A purple lower lip.
> - **Bonnet:** sharp **nose-ridge vents**.
> - **Sides:**
>   - **Purple side air scoops** behind the front doors.
>   - **Chrome running boards**.
>   - Butterfly front doors.
>   - A **mismatched grey primer rear door** on one side.
> - **Roof:** **purple**, with a **purple LED light bar**.
> - **Back:**
>   - A **purple roof spoiler**.
>   - A **spare tyre under a big round purple cover** on the side-hinged back door.
>   - A **purple diffuser** with **four chrome exhaust tips**.
>   - Slim red tail lights.
> - **Interior:** purple quilted seats.
> - **Grille note:** keep the grille **wider than it is tall, with rounded corners**. Don't make a tall, upright, temple-like grille.

### Vincenzo (light; name to come)

> **The vehicle:** a **scarlet electric roadster**, from the concept.
>
> **Match the concept:**
> - **Body:**
>   - A long, smooth bonnet with **slim, sharp LED headlights**.
>   - A **gold accent line curving under the nose**, like a smirk.
>   - Black faceted lower intakes with gold edges.
> - **Cockpit:** open, with two **black roll hoops with gold trim** behind cream leather seats.
> - **Rear deck:** a **flat faceted deck** with a **gold stripe**, sharp creases, and a black faceted diffuser with gold fins.
> - **Lights:** slim tail lights.
> - **Roof panel:** removable, in the Trunk area.
> - **Opening parts:** the front lid (an empty front compartment), the rear deck cover (an empty faceted tub) and both doors open.
> - **Colours:** glossy scarlet, black, gold and cream.

### Wilson (medium; name to come)

> **The vehicle:** a **racing-green brass-era pickup**, from the concept.
>
> **Front:**
> - A **tall polished-brass radiator shell** with a dark core, and a small **brass castle-turret cap** on top.
> - **Large round brass bucket headlamps** on stalks.
> - A **brass bulb horn**.
> - A **thin chrome bumper bar**.
>
> **Body:**
> - **Glossy black curved front fenders** sweeping into **black running boards**.
> - A **rounded 1930s–50s style cab** with a curved roof.
> - A thin **gold pinstripe** along the body.
>
> **Bed:**
> - **Wooden slats** and a **tailgate on chains**.
> - A **brown leather steamer trunk** with brass corners, as its own node **Cargo**, with custom properties `slide_x_min`, `slide_x_max`, `slide_z_min`, `slide_z_max` and `max_tilt_deg` giving how far it can slide on the bed floor, plus a looping 2 s **Cargo_Slide** clip.
>
> **Inside:** a **round brass clock gauge** on a wooden dash and brown leather seats.
>
> **Back:** small round red tail lights.
>
> **Shape note:** keep the radiator shell simple, a rounded-top rectangle, with no maker's shell outline or script.

---

## After each remake comes back (Claude)

- **Prepare:** run it through `tools/vehicles/prepare_vehicle.py`, with the same import settings as the others.
- **Compare:** render it in the RC rig next to its concept, in all three garage paints, and opened.
- **Replace:** swap it into the driver's slot, keeping the same class and paints, then redo the menu picture and credits.
- **Report:** send Rauel the side-by-side before pushing.
