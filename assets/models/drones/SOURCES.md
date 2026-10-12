# Drone models: sources and licences

Neither model is in a level yet. When one is, add its credit line to `scripts/ui/credits.gd`.

| File | Source | Licence | Credit line |
|---|---|---|---|
| `danger_drone.glb` | "Danger Drone - Hacking Drone for Penetration Testers" by bishopfox, Thingiverse thing 1733953 (some parts from Erle Robotics' open 3D files, github.com/erlerobot). Assembled for Rauel by ChatGPT ("Drone Game Package", Oct 12, 2026). | Creative Commons Attribution | "Danger Drone by Bishop Fox (Thingiverse 1733953), with parts by Erle Robotics, CC BY" |
| `sparrow_drone.glb` | "Sparrow", an original design made for Rauel by ChatGPT (Oct 12, 2026), with no outside geometry according to its README. The editable .blend is in Rauel's "Sparrow_Game_Package.zip". | Rauel's own | none needed |
| `sprank_drone.glb` | "Sprank Drone (race drone with cam gimbal)" by mwilmar, Thingiverse thing 2540161 | Creative Commons Attribution | "Sprank Drone by mwilmar (Thingiverse 2540161), CC BY" |

Changes made for the game (Oct 12, 2026): both were scaled to the vehicle spec (Y up, front -Z, on y = 0, length 1), their detail was cut down, and the propellers were made separate spin nodes `Rotor_FL/FR/RL/RR`, each pivoting on its motor axis. The Danger Drone also had its "DangerDrone" and "BF" (Bishop Fox) badges removed, since a CC licence doesn't cover a company's name or logo. The Sprank's print parts got game colours (`Paint` on the body), its screws were dropped, and it got simple stand-in propellers. Rebuild them with `tools/drones/build_danger_drone.py` and `tools/drones/build_sprank.py`.
