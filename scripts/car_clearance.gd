class_name CarClearance
## (Dec 2) How far each roster car's tires can rise toward the shell above
## them (RCRig._clearances), measured by tools/cars/make_tire_clearance.gd.
## Key: "<model path>|<rear tire radius>", values FL, FR, RL, RR (model units).
const TABLE := {
	"res://assets/models/vehicles/amelia.glb|0.1726": [0.03477, 0.04230, 0.03436, 0.04230],
	"res://assets/models/vehicles/anthony.glb|0.1655": [INF, INF, INF, INF],
	"res://assets/models/vehicles/casandra.glb|0.114": [INF, INF, 0.00291, 0.00291],
	"res://assets/models/vehicles/chase.glb|0.1238": [0.03334, 0.03334, 0.03334, 0.03334],
	"res://assets/models/vehicles/noah.glb|0.126": [0.09273, 0.09273, 0.09263, 0.09263],
	"res://assets/models/vehicles/olivia.glb|0.2175": [0.21463, 0.21463, 0.40188, 0.40502],
	"res://assets/models/vehicles/samantha.glb|0.114": [0.07509, 0.07509, 0.07508, 0.07508],
	"res://assets/models/vehicles/snakes.glb|0.1628": [INF, INF, INF, INF],
	"res://assets/models/vehicles/tabitha.glb|0.114": [0.02702, 0.02702, 0.02696, 0.02696],
	"res://assets/models/vehicles/tyrone.glb|0.1261": [0.03421, 0.04124, 0.03421, 0.04156],
	"res://assets/models/vehicles/vincenzo.glb|0.1107": [0.03053, 0.03053, 0.03035, 0.03035],
	"res://assets/models/vehicles/wilson.glb|0.1562": [0.05223, 0.05677, 0.04549, 0.05246],
	"res://assets/models/vehicles/thenny.glb|0.126": [0.03980, 0.03935, 0.03475, 0.03501],
	"res://assets/models/vehicles/eliza.glb|0.1875": [0.03236, 0.03253, 0.01561, 0.01471],
	"res://assets/models/vehicles/shen.glb|0.125": [INF, 0.07827, 0.12798, INF],
	"res://assets/models/vehicles/lucius_jozi.glb|0.12": [0.03902, 0.03891, 0.03377, 0.03381],
	"res://assets/models/vehicles/saint_germain.glb|0.114": [0.04975, 0.05010, 0.03371, 0.03320],
	"res://assets/models/vehicles/vice_dean.glb|0.114": [0.04768, 0.04768, 0.03492, 0.03486],
	"res://assets/models/vehicles/winona.glb|0.114": [0.00000, 0.00000, 0.00000, 0.00235],
	"res://assets/models/vehicles/mr_e.glb|0.1625": [0.02533, 0.02557, 0.00000, 0.00000],
	"res://assets/models/vehicles/grey.glb|0.125": [0.00238, 0.00000, 0.00000, 0.00000],
}
