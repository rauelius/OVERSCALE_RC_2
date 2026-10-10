extends FireworksShow
## Ward Heitmann House's lantern festival (Battlesville arena 8): the
## fireworks show over the garden runs all match long, from the start
## (scripts/fireworks_show.gd otherwise waits for a race lap).
## Builder: tools/build_battle_heitmann.gd.


func _ready() -> void:
	super()
	running = true
