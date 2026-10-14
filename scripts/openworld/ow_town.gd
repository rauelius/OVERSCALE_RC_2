class_name OWTown
extends Node3D
## A town on the open-world test map (job 1, Oct 14): its streets and a
## first rough fill of buildings. Saved as a scene by
## tools/openworld/build_town.gd (scenes/openworld/<town>_<scale>.scn) and
## loaded in the background through a loading tunnel (OWTunnel).
## When it joins the world it hands its streets (and, on the short map, the
## flat pad its compact core sits on) to OWRoads, so the ground under them is
## flattened and their surfaces built; it takes them back when it leaves.

@export var town_name := ""
@export var scale_name := ""
## Streets: [{k, n, p: PackedVector2Array}] in game units (map position).
@export var streets: Array = []
## The short map's compact core: [centre (Vector2), radius, height, blend];
## empty on the full map (its streets follow the ground).
@export var pad: Array = []
@export var building_count := 0

var _world: Node
var _group := ""


## Called by the tunnel once this is in the world.
func attach(world: Node) -> void:
	_world = world
	_group = "town:" + town_name
	var roads: OWRoads = world.get("roads")
	var touched := {}
	if not pad.is_empty():
		touched.merge(roads.add_pad(pad[0], pad[1], pad[2], pad[3]))
	touched.merge(roads.add(streets, _group, float(pad[2]) if not pad.is_empty() else NAN))
	(world.get("terrain") as OWTerrain).mark_dirty(touched)


func _exit_tree() -> void:
	if _world and is_instance_valid(_world):
		var roads: OWRoads = _world.get("roads")
		(_world.get("terrain") as OWTerrain).mark_dirty(roads.remove(_group))
