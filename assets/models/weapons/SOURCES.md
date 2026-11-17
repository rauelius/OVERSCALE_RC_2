# Battlesville special-weapon models: sources and licences

All are 3D-print models from Thingiverse, collected by Rauel (Oct 12, 2026),
turned into toy-coloured game models by `tools/weapons/build_weapon_models.py`
(made Y-up and front -Z, reduced to 1.4k–7k triangles, recoloured, and for
the grasshopper and turret, assembled from their print parts). Every credit
line below is shown in the game's credits (`scripts/ui/credits.gd`).

| File | Special | Source | Licence | Credit line |
|---|---|---|---|---|
| `bee.glb` | Amelia, Honey Bee | "Bee" by Infalivia, thingiverse.com/thing:6073920 | CC BY | Bee by Infalivia (CC BY) |
| `heart.glb` | Tabitha, Black Heart | "Valentines Day Heart" by kiteskitesyay, thingiverse.com/thing:2789165 | CC BY | Valentines Day Heart by kiteskitesyay (CC BY) |
| `hammer.glb` | Tyrone, Hammer Drop | "THWACK" by Mr_MegaTronic, thingiverse.com/thing:34404 | CC BY | THWACK by Mr_MegaTronic (CC BY) |
| `hand.glb` | Casandra, Psychic Slam | "Hand" by Teak, thingiverse.com/thing:1680395 | CC BY | Hand by Teak (CC BY) |
| `ghost.glb` | Wilson, Ghost Missile | "Ghost Family" by mikekavouras, thingiverse.com/thing:4635017 (the large ghost) | CC BY | Ghost Family by mikekavouras (CC BY) |
| `hopper.glb` | Samantha, Hopper Drone | "Singing Grasshopper" by ESarrey, thingiverse.com/thing:1147055 (body halves and hind legs) | CC0 (public domain) | Singing Grasshopper by ESarrey (CC0), courtesy credit |
| `rocket.glb` | Chase, Rocket Spread | "Mosquito Like Model Rocket" by albertk836, thingiverse.com/thing:724376 | CC BY-SA | Mosquito Like Model Rocket by albertk836 (CC BY-SA) |
| `shell.glb` | Noah, Cannon Shell | "1\" potato gun ammo" by AikoTheFox, thingiverse.com/thing:3589837 (the 1.5 shell) | CC BY-SA | 1" potato gun ammo by AikoTheFox (CC BY-SA) |
| `turret_base.glb`, `turret_head.glb` | Vincenzo, Auto-Turret | Original: built from simple shapes in `build_weapon_models.py` (Oct 12, replacing an assembly of sonicspeed17's Auto Turret print parts that looked wrong) | Ours | none needed |
| `whirl.glb` | Olivia, Tornado (five stacked, spinning) | "Whirlwind Effect" by kamionero, thingiverse.com/thing:6187492 | CC BY | Whirlwind Effect by kamionero (CC BY) |

**Share-alike:** the rocket and shell files here are adaptations of CC BY-SA models, so these GLBs themselves are released under CC BY-SA 4.0 too. That covers only these model files, not the rest of the game.

**Not used, and why** (checked Oct 12): MakerBot's Jewelry Hand, budrokas's Springy Grasshopper, nejcsever's Happy Ghosty, ThePrintingGoesEverOn's Tornado and DeltaX_F's MD-11 are all Non-Commercial; JonBoy470's tea-light ghost is a remix of an unnamed original. JP1's "Death Star Laser Turret" (CC BY-SA) was turned down because it reproduces a Star Wars (Lucasfilm) design; sonicspeed17's Auto Turret (CC BY-SA) is no longer used.

The source downloads aren't in the repo (the bee alone is a 100 MB print file). To rebuild, unpack them into one folder with these names: `Amelia bee`, `Tabithas heart`, `Tyrones Hammer`, `Chase Rockets`, `Noah Cannon Shell`, `Ghost Family`, `Hand by Teak`, `Singing Grasshopper`, `Whirlwind Effect` (each with its `files/` folder), then run `python3 -I tools/weapons/build_weapon_models.py <that folder> assets/models/weapons`.

**coffee_mug.glb** (Nov 17): provided by Rauel for the Black-Coffee and Espresso Shot items ("cute coffee mug 3D model").
