extends SceneTree
## (Dec 8, Rauel Q1-Q40) Overscale RC 2 is its own game: name, version, ids, file
## names, online identity (game id, ports, firewall rule), no old-save import, no
## GitHub workflows. Reads the real project settings and export presets.
## Run: godot --headless --path . -s res://tools/tests/rc2_identity_test.gd
## Prints PASS/FAIL lines; exits 1 on any FAIL.

var fails := 0


func ok(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		fails += 1


func _initialize() -> void:
	# --- project settings
	ok(str(ProjectSettings.get_setting("application/config/name")) == "Overscale RC 2", "config/name is Overscale RC 2")
	ok(str(ProjectSettings.get_setting("application/config/version")) == "0.0.1", "config/version is 0.0.1")
	ok(str(ProjectSettings.get_setting("application/config/description")).begins_with("Overscale RC 2:"), "description starts with Overscale RC 2:")
	ok(not ProjectSettings.has_setting("autoload/SaveHome"), "no SaveHome autoload")
	ok(not FileAccess.file_exists("res://scripts/save_home.gd"), "scripts/save_home.gd is gone")
	ok(ProjectSettings.has_setting("autoload/SaveSlots") and ProjectSettings.has_setting("autoload/Net"), "other autoloads (SaveSlots, Net) still there")
	ok(not DirAccess.dir_exists_absolute(ProjectSettings.globalize_path("res://.github/workflows")) or DirAccess.get_files_at("res://.github/workflows").size() == 0, "no GitHub workflow files")
	# --- online identity
	var net = root.get_node_or_null("Net")
	ok(net != null, "Net autoload is running")
	if net != null:
		ok(net.PORT == 24690 and net.DISCOVERY_PORT == 24691 and net.QUERY_PORT == 24692, "Net ports are 24690-24692 (got %d, %d, %d)" % [net.PORT, net.DISCOVERY_PORT, net.QUERY_PORT])
		ok(net.PROTOCOL == 2, "protocol stays 2")
		ok(str(net.version()) == "0.0.1", "Net.version() is 0.0.1")
		var info: Dictionary = net._game_info()
		ok(str(info.get("game", "")) == "overscale-rc-2", "the beacon's game id is overscale-rc-2")
		ok(int(info.get("port", 0)) == 24690, "the beacon announces port 24690")
	var src := FileAccess.get_file_as_string("res://scripts/net/net.gd")
	ok(src.find("pocket-racing") == -1, "net.gd has no \"pocket-racing\" left")
	ok(src.count("\"overscale-rc-2") == 4, "net.gd uses the new id in all 4 places (got %d)" % src.count("\"overscale-rc-2"))
	# (Read as text: naming the NetFirewall class here would compile net.gd before the Players autoload exists.)
	ok(FileAccess.get_file_as_string("res://scripts/net/net_firewall.gd").find("const RULE := \"OverscaleRC2-Online\"") != -1, "firewall rule is OverscaleRC2-Online")
	# --- export presets
	var cfg := ConfigFile.new()
	ok(cfg.load("res://export_presets.cfg") == OK, "export_presets.cfg loads")
	var want := {
		"Windows Early Access": {"path": "build/windows/OverscaleRC2.exe", "product_name": "Overscale RC 2", "file_description": "Overscale RC 2 (Early Access)", "file_version": "0.0.1.0", "product_version": "0.0.1.0"},
		"Linux Early Access": {"path": "build/linux/OverscaleRC2.x86_64"},
		"Windows Demo": {"path": "build/windows_demo/OverscaleRC2.exe", "product_name": "Overscale RC 2 Demo", "file_description": "Overscale RC 2 (free demo)", "file_version": "0.0.1.0", "product_version": "0.0.1.0"},
		"Linux Demo": {"path": "build/linux_demo/OverscaleRC2.x86_64"},
		"Android Demo": {"path": "build/android_demo/OverscaleRC2_Demo.apk", "unique_name": "com.cresponia.overscalerc2.demo", "name": "Overscale RC 2 Demo", "code": 1},
		"Android Early Access": {"path": "build/android_ea/OverscaleRC2.apk", "unique_name": "com.cresponia.overscalerc2", "name": "Overscale RC 2", "code": 1, "vname": "early_access"},
	}
	var seen := {}
	for sec in cfg.get_sections():
		if sec.ends_with(".options") or not sec.begins_with("preset."):
			continue
		var pname := str(cfg.get_value(sec, "name", ""))
		var o := sec + ".options"
		if not want.has(pname):
			ok(false, "unexpected preset %s" % pname)
			continue
		seen[pname] = true
		var w: Dictionary = want[pname]
		ok(str(cfg.get_value(sec, "export_path", "")) == w.path, "%s: export path %s" % [pname, w.path])
		if w.has("product_name"):
			ok(str(cfg.get_value(o, "application/product_name", "")) == w.product_name, "%s: product name %s" % [pname, w.product_name])
			ok(str(cfg.get_value(o, "application/file_description", "")) == w.file_description, "%s: file description" % pname)
			ok(str(cfg.get_value(o, "application/file_version", "")) == w.file_version and str(cfg.get_value(o, "application/product_version", "")) == w.product_version, "%s: file and product version 0.0.1.0" % pname)
		if w.has("unique_name"):
			ok(str(cfg.get_value(o, "package/unique_name", "")) == w.unique_name, "%s: app id %s" % [pname, w.unique_name])
			ok(str(cfg.get_value(o, "package/name", "")) == w.name, "%s: app name %s" % [pname, w.name])
			ok(int(cfg.get_value(o, "version/code", 0)) == w.code, "%s: version code %d" % [pname, w.code])
			ok(str(cfg.get_value(o, "keystore/release", "x")) == "" and str(cfg.get_value(o, "keystore/release_password", "x")) == "", "%s: no keystore or password in the preset" % pname)
			if w.has("vname"):
				ok(str(cfg.get_value(o, "version/name", "")) == w.vname, "%s: version name early_access" % pname)
	ok(seen.size() == want.size(), "all %d presets are there (found %d)" % [want.size(), seen.size()])
	var raw := FileAccess.get_file_as_string("res://export_presets.cfg")
	ok(raw.find("com.cresponia.overscalerc\"") == -1 and raw.find("com.cresponia.overscalerc.demo") == -1, "no Overscale RC app id left in the presets")
	ok(raw.find("OverscaleRC.") == -1 and raw.find("OverscaleRC_") == -1, "no OverscaleRC.* file name left in the presets")
	var abuild := FileAccess.get_file_as_string("res://tools/release/android_build.sh")
	ok(abuild.find("RELEASE_USER=overscalerc2\n") != -1, "android_build.sh signs with the overscalerc2 alias")
	ok(abuild.find("android_key") == -1, "android_build.sh no longer points at the first game's key folder")
	# --- text a player sees
	var menu := FileAccess.get_file_as_string("res://scripts/menu.gd")
	ok(menu.find("\"Overscale RC 2 - Demo\" if is_demo() else \"Overscale RC 2 (Early Access)\"") != -1, "window title says Overscale RC 2")
	print("RC2_IDENTITY_RESULT fails=%d" % fails)
	quit(1 if fails > 0 else 0)
