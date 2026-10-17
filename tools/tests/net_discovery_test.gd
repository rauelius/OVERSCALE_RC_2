extends SceneTree
## Finding games on the network (Oct 17): run one copy with ROLE=host and
## one with ROLE=join (two computers, or two copies on one). The joiner
## prints what it finds and how (the host's beacon, or the host's answer to
## its question), and NET_DISCOVERY_RESULT found=N. JOIN_ONLY=ask stops the
## joiner listening for beacons, to test the asking on its own.
## godot --headless --path . -s res://tools/tests/net_discovery_test.gd -- (env ROLE)
var t := 0.0
var role := ""
var net: Node


func _initialize() -> void:
	role = OS.get_environment("ROLE")


func _process(delta: float) -> bool:
	if net == null:
		net = root.get_node_or_null("Net")
		if net == null:
			return false
		print("broadcast targets: ", net.call("broadcast_targets"))
		if role == "host":
			print("host: ", error_string(net.call("host")))
		else:
			net.call("browse", true)
			if OS.get_environment("JOIN_ONLY") == "ask":
				var l = net.get("_listen")
				if l:
					l.close()
				net.set("_listen", null)
	t += delta
	if role == "host":
		return t > float(OS.get_environment("HOST_SECONDS") if OS.has_environment("HOST_SECONDS") else "12")
	if t > 6.0:
		var games: Dictionary = net.get("games")
		for ip in games:
			print("found %s: %s" % [ip, games[ip]])
		print("NET_DISCOVERY_RESULT found=%d" % games.size())
		return true
	return false
