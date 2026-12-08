class_name NetFirewall
extends RefCounted
## Windows Firewall, from the online lobby (Nov 7, Rauel: "add that button,
## to all online modes now and in the future"). Joining a game means the
## host's computer has to let the others in; Windows blocks that until it's
## told otherwise. The button asks Windows (its own "allow this app to make
## changes?" box) to add one rule: the game's three network ports, UDP
## Net.PORT to Net.QUERY_PORT, coming in. A port rule also covers the game
## run from the Godot editor. Windows only; other systems never see it.
## Every mode's online uses the same lobby and ports, so it covers them all.

## (No spaces: it passes through PowerShell to netsh without quotes.)
const RULE := "OverscaleRC2-Online"

## "unknown", "checking", "allowed", "missing", "asking", "declined", "failed"
static var state := "unknown"
static var _thread: Thread


static func available() -> bool:
	return OS.get_name() == "Windows"


static func _ports() -> String:
	return "%d-%d" % [Net.PORT, Net.QUERY_PORT]


## Look for the rule (no admin needed), in the background.
static func check() -> void:
	if not available() or state in ["checking", "asking"]:
		return
	state = "checking"
	_run(func():
		var out := []
		var code := OS.execute("netsh", ["advfirewall", "firewall", "show", "rule", "name=" + RULE], out, true)
		state = "allowed" if code == 0 else "missing")


## Ask Windows to add the rule (its admin box comes up), in the background.
static func allow() -> void:
	if not available() or state in ["checking", "asking"]:
		return
	state = "asking"
	var args := "'advfirewall','firewall','add','rule','name=%s','dir=in','action=allow','protocol=UDP','localport=%s','profile=any'" % [RULE, _ports()]
	var ps := "try { $p = Start-Process -FilePath netsh -ArgumentList %s -Verb RunAs -WindowStyle Hidden -Wait -PassThru; exit $p.ExitCode } catch { exit 1223 }" % args
	_run(func():
		var out := []
		var code := OS.execute("powershell", ["-NoProfile", "-ExecutionPolicy", "Bypass", "-Command", ps], out, true)
		if code == 0:
			state = "allowed"
		elif code == 1223:
			state = "declined"   # (they said No to Windows' box)
		else:
			state = "failed"
		print("NetFirewall: ", state, " (", code, ") ", "".join(out).strip_edges().left(200)))


static func _run(job: Callable) -> void:
	if _thread and _thread.is_started():
		_thread.wait_to_finish()
	_thread = Thread.new()
	_thread.start(job)


## The button's words for the state.
static func label() -> String:
	match state:
		"allowed":
			return "Windows Firewall: allowed"
		"checking", "asking":
			return "Windows Firewall: asking Windows..."
		_:
			return "Allow through Windows Firewall"


## A line under the lobby's text about it.
static func note() -> String:
	match state:
		"allowed":
			return "Windows Firewall lets the game's online through on this computer."
		"missing", "unknown":
			return "Hosting on this computer? Press \"Allow through Windows Firewall\" once so the others can join (Windows asks for permission)."
		"declined":
			return "Windows wasn't given permission, so the firewall wasn't changed. Press the button again and choose Yes."
		"failed":
			return "Windows couldn't add the firewall rule. Ask Claude, or add it by hand (see the online guide)."
	return ""
