class_name GroundGrain
## (Dec 9, Rauel's textures job 2, Q2/Q12/Q21) Which of Rauel's grass
## pictures the grass in this scene gets (shaders/ground_grass.gdshaderinc),
## or none. Settings calls apply() for each WorldEnvironment as it's added.
##
## By the reflection list (Q2): Kloofendal (dry) scenes the dry grass,
## Meadow and Garden scenes the green, and the swampy or shady ones below
## the dark. Racing, Battle, Basher Park, WheelBall (Q21: the same scenes
## as Ultra's); menus keep today's look, and so does Entry Phone (Q12).
##
## RC 2 (Dec 10, ground and walls Q9/Q10/Q13/Q14/Q20/Q22): the scene list is
## GroundScenes (plus Twain and the Open World), tuning.cfg's [ground_look]
## ground/walls switches (GroundLook) turn the grass and the walls off, phones
## get the half-size pictures, and Dudleytown's stone is the grey one.

const MATS := {
	"green": "res://assets/textures/grass_green_mat.png",
	"dry": "res://assets/textures/grass_dry_mat.png",
	"dark": "res://assets/textures/grass_dark_mat.png",
}
const NRMS := {
	"green": "res://assets/textures/grass_green_nrm.png",
	"dry": "res://assets/textures/grass_dry_nrm.png",
	"dark": "res://assets/textures/grass_dark_nrm.png",
}
## Swampy or shady (Rauel sees this list with the stills, Q2).
const DARK := [
	"res://scenes/tracks/jeremy_swamp_road.tscn",
	"res://scenes/tracks/dudleytown.tscn",
	"res://scenes/tracks/hubbard_park.tscn",
]


## The grass for a scene: "green", "dry", "dark" or "" (none).
static func kind(scene: String) -> String:
	if not GroundScenes.gameplay(scene):
		return ""
	if scene in DARK:
		return "dark"
	return "dry" if GroundScenes.sky(scene) == "kloofendal" else "green"


## Castles: the grey Stone Brick Wall 001 on their block walls (Q6); every
## other scene Medieval Blocks 03.
const CASTLES := [
	"res://scenes/tracks/gillette_castle.tscn",
	"res://scenes/tracks/jesters_courtyard.tscn",
	"res://scenes/tracks/elm_city_spiral.tscn",
	# (RC 2, Q20) Dudleytown's stone is dark grey rock: the grey picture.
	"res://scenes/tracks/dudleytown.tscn",
]
const WALL_MATS := {
	"stone_grey": "res://assets/textures/stone_grey_mat.png",
	"stone_blocks": "res://assets/textures/stone_blocks_mat.png",
}
const WALL_NRMS := {
	"stone_grey": "res://assets/textures/stone_grey_nrm.png",
	"stone_blocks": "res://assets/textures/stone_blocks_nrm.png",
}


static func apply(we: WorldEnvironment, quality: String) -> void:
	var scene := GroundScenes.scene_of(we)
	var k := kind(scene)
	GroundLook.reread()   # (a race starts: tuning.cfg is read again)
	GroundLook.apply_globals()
	var walls := GroundScenes.gameplay(scene) and quality != "entry" and GroundLook.on("walls") and not OS.has_environment("WALLS_OFF")
	GroundLook.set_global("g_wall_on", 1.0 if walls else 0.0)
	if walls:
		var w := "stone_grey" if scene in CASTLES else "stone_blocks"
		GroundLook.set_global("g_wall_mat", GroundLook.pic(WALL_MATS[w]))
		GroundLook.set_global("g_wall_nrm", GroundLook.pic(WALL_NRMS[w]))
	if OS.has_environment("GRASS_OFF") or not GroundLook.on("ground"):   # (for the stills: today's look)
		k = ""
	if k == "" or quality == "entry":
		GroundLook.set_global("g_grass_on", 0.0)
		return
	GroundLook.set_global("g_grass_mat", GroundLook.pic(MATS[k]))
	GroundLook.set_global("g_grass_nrm", GroundLook.pic(NRMS[k]))
	GroundLook.set_global("g_grass_on", 1.0)
