extends SceneTree
## Writes demo/THIRD-PARTY NOTICES.txt: the licences and attributions the
## game has to ship with. The CI workflow (.github/workflows/demo.yml)
## copies everything in demo/ next to PocketRacing.exe in both zips.
##   1. Outside game assets that need a credit (CC BY / CC BY-SA models,
##      the Godot logo), with what was changed, plus the CC0 courtesy list.
##   2. The Barlow Condensed font's SIL Open Font License (full text).
##   3. Godot Engine's MIT licence and every third-party component
##      notice, straight from the engine (Engine.get_license_text(),
##      get_copyright_info(), get_license_info()), so it always matches the
##      Godot version that builds the game.
## Run again whenever an outside asset is added (and add it to ASSETS) or
## Godot is updated:
##   godot --headless --path . -s tools/make_notices.gd

const OUT := "res://demo/THIRD-PARTY NOTICES.txt"

const HEADER := """OVERSCALE RC 2 - THIRD-PARTY NOTICES

Overscale RC 2 is by Rauel Crespo. It uses the outside work listed below,
under the licences given. Thank you to everyone who made it.

The in-game credits (main menu > Credits) list everyone; this file holds
the full licence texts and the details some licences ask for.
"""

## Outside assets with a credit requirement. Each: what, who, where, the
## licence, and what we changed (CC BY asks us to say).
const ASSETS := """
======================================================================
1. GAME ASSETS
======================================================================

3D MODELS, from Thingiverse
All were adapted for the game: converted from 3D-print files, reduced to
a few thousand triangles, turned to face forward, recoloured as toys,
and some reassembled from their print parts. None of the makers endorse
the game.

  "Bee" by Infalivia
    https://www.thingiverse.com/thing:6073920
    Creative Commons Attribution (CC BY)
    Used for: Amelia's Honey Bee.

  "Valentines Day Heart" by kiteskitesyay
    https://www.thingiverse.com/thing:2789165
    Creative Commons Attribution (CC BY)
    Used for: Tabitha's Black Heart.

  "THWACK" by Mr_MegaTronic
    https://www.thingiverse.com/thing:34404
    Creative Commons Attribution (CC BY)
    Used for: Tyrone's hammer.

  "Hand" by Teak
    https://www.thingiverse.com/thing:1680395
    Creative Commons Attribution (CC BY)
    Used for: Casandra's Slap Down.

  "Whirlwind Effect" by kamionero
    https://www.thingiverse.com/thing:6187492
    Creative Commons Attribution (CC BY)
    Used for: the tornado (Snakes) and Wilson's whirlwind.

  "Ghost Family" by mikekavouras (the large ghost)
    https://www.thingiverse.com/thing:4635017
    Creative Commons Attribution (CC BY)

  "Mosquito Like Model Rocket" by albertk836
    https://www.thingiverse.com/thing:724376
    Creative Commons Attribution-ShareAlike (CC BY-SA)

  "1\\" potato gun ammo" by AikoTheFox (the 1.5 shell)
    https://www.thingiverse.com/thing:3589837
    Creative Commons Attribution-ShareAlike (CC BY-SA)

  "Car pack for your traffic" by Nolen_ (11 low-poly cars)
    https://www.thingiverse.com/thing:4848083
    Creative Commons Attribution (CC BY)
    Used for: the traffic and parked cars on I-84 Waterbury and
    67 Berlin Turnpike (split into single cars, given wheel markers and
    named materials, repainted).

  "Singing Grasshopper" by ESarrey
    https://www.thingiverse.com/thing:1147055
    CC0 (public domain); credited as a courtesy.
    Used for: Samantha's Hopper Drone.

  Share-alike: our adapted rocket and shell model files are released
  under CC BY-SA 4.0 (https://creativecommons.org/licenses/by-sa/4.0/).
  That applies to those two model files only, not to the rest of the game.

  Creative Commons licences: https://creativecommons.org/licenses/

CINEMATIC CAMERA KIT (the replay and Music Mode cameras)
  "Cinematic Camera Kit" by Cresponia Story Works, MIT License.
  The full licence text is in section 2b below.

GODOT LOGO (the "Powered by Godot" screen)
  Godot Engine logo, Copyright (c) 2017 Andrea Calabró.
  Creative Commons Attribution 4.0 International (CC BY 4.0),
  https://creativecommons.org/licenses/by/4.0/
  Used unchanged, on a dark background.

SUPERTUXKART MEDIA (Dudleytown's stone, wood, pine branches and falling leaves)
  Taken from the SuperTuxKart 1.5 media pack; each file's licence is the one
  its pack index declares. Only CC0 and CC BY files are used.
  Stone, wood and pine-branch textures (rockwall, hacienda_ground, blackrock,
    rockMountain, rockwaterfall, snowrock, oldWood, wood_planks1, woodBridge,
    JapanwoodBridge, tree_1): public domain (CC0), by BurningWell, Jean-Manuel
    Clemencon (SamUncle) and Varivar, as the pack declares for each file.
    They sit under the game's own stone and wood shading, are tinted to its
    palette, and wood_planks1 was turned 90 degrees, greyed and given a
    derived normal map. Phones get half-size copies.
  Falling leaves: one CC0 leaf, "gfx_leaf_b", by Sebastian "rubberduck" Platen
    and Sven Andreas Belting (CC0), and three sprigs cut from "autumnLeaf_b"
    (stktex_autumnLeaf_b) by Sven Andreas Belting, 2018.
    Creative Commons Attribution 3.0 (CC BY 3.0),
    https://creativecommons.org/licenses/by/3.0/
    Changes: the sprigs were cropped from the sheet, cleaned and resized into a
    small sprite atlas, and tinted in the game. The author does not endorse
    the game.

PUBLIC DOMAIN (CC0) ASSETS, credited as a courtesy
  Skies, garage backdrop and surface textures: Poly Haven (polyhaven.com)
  Driver animations: Universal Animation Library [Standard] by Quaternius
  Driver bodies, clothes, hair and eyes: MakeHuman Community system assets
  Trees, bushes and rocks: KayKit Forest Nature Pack by Kay Lousberg
  Pines: Nature Kit by Kenney (kenney.nl)
  Stone, wood and pine-branch textures: SuperTuxKart 1.5 media pack (BurningWell,
    SamUncle, Varivar; see the SuperTuxKart section above)
  Sounds: Kenney's Sci-Fi Sounds, Impact Sounds, Interface Sounds,
    Digital Audio and Music Jingles; the race announcer from Kenney's
    Voiceover Pack
  CC0 licence: https://creativecommons.org/publicdomain/zero/1.0/

LICENSED SOUND LIBRARIES (no attribution required; credited anyway)
  The Sonniss GDC 2026 Game Audio Bundle: SoundBits (Saro Sahihi), Sonic
    Bat (Francisco Godinho), Cinematic Sound Design. Royalty-free licence.
  IndieSFX (Mark Sheeky), S017C Car Sounds. IndieSFX Standard Licence.
  These sounds are licensed to the game only; they may not be extracted
  or shared on their own.
"""


func _initialize() -> void:
	var t := HEADER + ASSETS
	t += "\n" + _rule("2. FONT: BARLOW CONDENSED (SIL OPEN FONT LICENSE 1.1)")
	t += FileAccess.get_file_as_string("res://assets/fonts/OFL.txt").strip_edges() + "\n"
	t += "\n" + _rule("2b. CINEMATIC CAMERA KIT (MIT LICENSE)")
	t += "Cinematic Camera Kit by Cresponia Story Works (addons/cinematic_camera):\n\n"
	t += FileAccess.get_file_as_string("res://addons/cinematic_camera/LICENSE").strip_edges() + "\n"
	t += "\n" + _rule("3. GODOT ENGINE (MIT LICENSE)")
	t += "This game uses Godot Engine, available under the following license:\n\n"
	t += Engine.get_license_text().strip_edges() + "\n"
	t += "\n" + _rule("4. THIRD-PARTY COMPONENTS INSIDE GODOT ENGINE")
	t += "Godot Engine includes the following components. Copyright and\nlicence for each, then the full text of each licence named.\n\n"
	for c in Engine.get_copyright_info():
		if str(c.name) == "Godot Engine":
			continue
		t += "- %s\n" % c.name
		for part: Dictionary in c.parts:
			for who in part.copyright:
				t += "    (c) %s\n" % who
			t += "    License: %s\n" % part.license
		t += "\n"
	var lic := Engine.get_license_info()
	var names := lic.keys()
	names.sort()
	for n in names:
		t += "\n" + _rule("LICENSE: %s" % n, "-")
		t += str(lic[n]).strip_edges() + "\n"
	var f := FileAccess.open(OUT, FileAccess.WRITE)
	f.store_string(t.replace("\r\n", "\n").replace("\n", "\r\n"))   # (Windows line endings: Notepad)
	f.close()
	print("wrote ", ProjectSettings.globalize_path(OUT), " (", t.length(), " chars, ", Engine.get_copyright_info().size() - 1, " Godot components, ", names.size(), " licence texts)")
	quit()


func _rule(title: String, ch := "=") -> String:
	var line := ch.repeat(70)
	return "%s\n%s\n%s\n\n" % [line, title, line]
