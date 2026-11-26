extends RefCounted
## Basher Park CAREER (Oct 15, Rauel's "Basher Park Career" doc and his
## decisions of Oct 15): the data, the rules and the save. No class_name
## (new scripts aren't in the global class cache until an editor scan):
## use it with  const BasherCareer := preload("res://scripts/stunt/basher_career.gd").
##
## Basher Park has two sub-options: "Free Play" (the original mode, its save
## user://basher_park.json untouched) and "Career" (this). Career is per
## driver: the driver picked at driver select owns the progress, saved in
## user://basher_career.json as {driver_id: {parks: {park_id: {...}}}}.
##
## The nine parks in order (PARKS). Each non-competition park's goals:
##   letters S-C-A-L-E (P-O-C-K-E-T until Oct 24), the Hidden Hard Drive, every laptop in the park
##   (counted from the scene), the park's five objects (CareerProp /
##   CareerTrigger nodes, group "career_object"; not at the airport, whose
##   five objects ARE the laptops), score tier 1 and tier 2 (in one run),
##   and the signature rail where the park has one. Found things are kept
##   between runs (cumulative), scores are per run.
## Progression: the airport is open; a park's score tier 2 opens the next.
## The competition parks (Meriden Skatepark, Cheshire, Twain) open the next
## park with a GOLD medal in their competition (Twain gold: career done);
## they also have a free-roam career run (letters, hard drive, laptops,
## score tiers) that doesn't gate anything.
## Competition: a separate 2-minute judged run (no collectibles), with the
## repetition penalty, the bail penalty, named gaps, three judges, medals
## and a leaderboard of five rivals from the roster.
##
## PER-PARK CONFIG lives in PARKS only: builders place nodes, never numbers.

const SAVE := "user://basher_career.json"
## Laptop counts seen in each park's scene (Free Play's select screen and
## the career map show "n / total" without loading the parks). Not part of
## either save; written when a park is played.
const COUNTS := "user://basher_park_counts.json"

## Run kinds (run_mode): "" Free Play, "career" a career run, "competition".
const FREE := ""
const CAREER := "career"
const COMPETITION := "competition"

const COMP_SECONDS := 120.0
## The same trick name again in one competition run: 100% / 75% / 50% /
## 25%, then 10% every time after.
const REPEAT := [1.0, 0.75, 0.5, 0.25, 0.1]
const BAIL_PENALTY := 500
## Combo losses that count as a bail in a competition (a crash of some sort).
const BAIL_REASONS := ["BAIL", "SLOPPY LANDING", "BAILED THE MANUAL", "SPUN OUT", "RESET"]
const MEDALS := ["bronze", "silver", "gold"]
const MEDAL_COLORS := {"bronze": Color(0.85, 0.52, 0.28), "silver": Color(0.82, 0.86, 0.92), "gold": Color(1.0, 0.8, 0.2), "": Color(1, 1, 1, 0.5)}

## The parks (order = career order). tiers: score tier 1 / 2. objects: the
## five-objects goal's label and how many ("" none). signature: the park's
## signature rail is a goal. medals: bronze / silver / gold (competition
## parks; their tiers are the free-roam run's).
const PARKS := [
	{"id": "airport", "name": "Meriden Markham Municipal Airport", "scene": "res://scenes/basher/airport.tscn",
		"tiers": [5000, 15000], "objects": "", "object_count": 0, "signature": false},
	{"id": "high_school", "name": "Meriden Spartans High School", "scene": "res://scenes/basher/high_school.tscn",
		"tiers": [7500, 15000], "objects": "LUNCH TABLE SLIDES", "object_count": 5, "signature": false},
	{"id": "mall", "name": "The Merry Den Mall", "scene": "res://scenes/basher/mall.tscn",
		"tiers": [10000, 20000], "objects": "DIRECTORIES", "object_count": 5, "signature": true},
	{"id": "meriden_skatepark", "name": "Meriden Skatepark", "scene": "res://scenes/basher/meriden_skatepark.tscn",
		"tiers": [15000, 30000], "objects": "", "object_count": 0, "signature": false,
		"competition": true, "medals": [10000, 20000, 35000]},
	{"id": "east_haven", "name": "East Haven", "scene": "res://scenes/basher/east_haven.tscn",
		"tiers": [15000, 40000], "objects": "NO RC DRIVING SIGNS", "object_count": 5, "signature": true},
	{"id": "daffodil", "name": "Daffodil Festival", "scene": "res://scenes/basher/daffodil.tscn",
		"tiers": [20000, 40000], "objects": "VALVES", "object_count": 5, "signature": true},
	{"id": "cheshire_skatepark", "name": "Cheshire Circuit", "scene": "res://scenes/basher/cheshire_skatepark.tscn",
		"tiers": [25000, 45000], "objects": "", "object_count": 0, "signature": false,
		"competition": true, "medals": [20000, 35000, 50000]},
	{"id": "orange", "name": "Orange Oval", "scene": "res://scenes/basher/orange.tscn",
		"tiers": [25000, 50000], "objects": "COP CARS", "object_count": 5, "signature": true},
	{"id": "twain", "name": "Sam L. Clemens Estate", "scene": "res://scenes/basher/twain.tscn",
		"tiers": [35000, 60000], "objects": "", "object_count": 0, "signature": false,
		"competition": true, "medals": [30000, 50000, 70000]},
]

## (Nov 19, Rauel) The competition bosses: on their park's leaderboard
## (just under gold) as the one to beat, with their boss song in the run.
## T-Henny joins with any driver's first GOLD at Meriden Skatepark.
## (Nov 25, Rauel: "3 bosses. T-Henny then Grey and lastly Vice Dean.")
## Grey when you finish above him at Cheshire Circuit (the Vice Dean's old
## spot), the Vice Dean when you finish above him at the Estate. Not in the
## Demo, and not when you're playing as them (a random rival instead).
const BOSS_PARKS := {"meriden_skatepark": "thenny", "cheshire_skatepark": "grey", "twain": "vice_dean"}
## The boss's score: this share of the park's gold line (Meriden 33,600,
## Cheshire 48,000, the Estate 67,200).
const BOSS_SHARE := 0.96


## The boss faced at `id`'s competition for `player` ("" if none).
static func boss_of(id: String, player := "") -> String:
	var b := str(BOSS_PARKS.get(id, ""))
	var me := player if player != "" else driver_id()
	if b == "" or b == me or Edition.is_demo():
		return ""
	return b


static func boss_score(id: String) -> int:
	var m: Array = park(id).get("medals", [10000, 20000, 35000])
	return int(round(float(m[2]) * BOSS_SHARE / 50.0) * 50.0)


## Does this competition result (or an old save's best) earn the park's boss?
static func beats_boss(id: String, score: int, medal: String) -> bool:
	match str(BOSS_PARKS.get(id, "")):
		"thenny":
			return medal == "gold"
		"grey", "vice_dean":
			return score > boss_score(id)
	return false


## Unlocks the boss for good (every mode); the medal screen's line, or ""
## if they'd already joined.
static func unlock_boss(id: String) -> String:
	var who := str(BOSS_PARKS.get(id, ""))
	# (Saved, not "in the roster": the developer build lists everyone.)
	if who == "" or Edition.is_demo() or _boss_saved(who):
		return ""
	Roster.unlock(who)
	var d := Roster.driver(who)
	return "NEW DRIVER: %s (playable in every mode)" % Roster.full_name(d).to_upper()


static func _boss_saved(who: String) -> bool:
	var cfg := ConfigFile.new()
	cfg.load(Roster.UNLOCKS)
	return bool(cfg.get_value("drivers", who, false))


## (Nov 19) Old saves: anyone who already won gold at Meriden Skatepark, or
## beat the boss score at Cheshire or the Estate, before this update gets them
## now. (Nov 25: Cheshire's boss is Grey now; a Vice Dean already unlocked
## there stays unlocked, Rauel Q37.)
## Called once per launch, from the main menu.
static var _old_checked := false

static func unlock_from_old_saves() -> void:
	if Edition.is_demo() or _old_checked:
		return
	_old_checked = true
	for drv in data():
		var rec = data()[drv]
		if not (rec is Dictionary) or not (rec.get("parks") is Dictionary):
			continue
		for pid in BOSS_PARKS:
			var p = rec.parks.get(pid)
			if not (p is Dictionary) or not (p.get("comp") is Dictionary):
				continue
			var c: Dictionary = p.comp
			if beats_boss(pid, int(c.get("best", 0)), str(c.get("medal", ""))):
				unlock_boss(pid)


## Set by the career map before a park loads (StuntManager reads it).
static var run_mode := FREE
static var park_id := ""
## For tests: the saves go here instead.
static var save_path := SAVE
static var counts_path := COUNTS

static var _data := {}
static var _loaded := false
static var _counts := {}
static var _counts_loaded := false


# ------------------------------------------------------------ the run kind
static func begin(id: String, mode: String) -> void:
	park_id = id
	run_mode = mode


## Back to Free Play (Free Play's select screen and the main menu call it).
static func stop() -> void:
	run_mode = FREE
	park_id = ""


## The run kind for this park ("" Free Play when the career map didn't
## start this park).
static func mode_for(id: String) -> String:
	return run_mode if park_id == id else FREE


# ------------------------------------------------------------ the parks
static func index_of(id: String) -> int:
	for i in PARKS.size():
		if PARKS[i].id == id:
			return i
	return -1


static func park(id: String) -> Dictionary:
	var i := index_of(id)
	return PARKS[i] if i >= 0 else {}


static func is_competition(id: String) -> bool:
	return bool(park(id).get("competition", false))


## The goals of a park's career (free-roam) run, in order:
## [{id, label}]. laptop_total: the park's laptops (from the scene; else
## the recorded count, else 5).
static func goals_for(id: String, laptop_total := -1) -> Array:
	var p := park(id)
	if p.is_empty():
		return []
	var n := laptop_total if laptop_total > 0 else laptops_in(id)
	var out: Array = []
	out.append({"id": "letters", "label": "S-C-A-L-E"})
	out.append({"id": "hard_drive", "label": "HIDDEN HARD DRIVE"})
	out.append({"id": "laptops", "label": "%d LAPTOPS" % n})
	if str(p.objects) != "":
		out.append({"id": "objects", "label": "%d %s" % [int(p.object_count), str(p.objects)]})
	out.append({"id": "score1", "label": "SCORE %s" % commas(int(p.tiers[0]))})
	out.append({"id": "score2", "label": "SCORE %s" % commas(int(p.tiers[1]))})
	if bool(p.signature):
		out.append({"id": "signature", "label": "SIGNATURE RAIL"})
	return out


# ------------------------------------------------------------ the save
static func data() -> Dictionary:
	if not _loaded:
		_loaded = true
		_data = {}
		if FileAccess.file_exists(save_path):
			var d = JSON.parse_string(FileAccess.get_file_as_string(save_path))
			if d is Dictionary:
				_data = d
	return _data


static func save() -> void:
	var f := FileAccess.open(save_path, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data(), "  "))


## For tests: start from nothing (and forget what's loaded).
static func reset(path := SAVE, counts := COUNTS) -> void:
	save_path = path
	counts_path = counts
	_loaded = true
	_data = {}
	_counts_loaded = true
	_counts = {}


## Load again from the file next time (tests: what a fresh start would see).
static func reload_save() -> void:
	_loaded = false
	_counts_loaded = false


static func driver_id() -> String:
	return str(Roster.current().get("id", "samantha"))


static func driver_data(driver := "") -> Dictionary:
	var d := driver if driver != "" else driver_id()
	var all := data()
	if not all.has(d) or not (all[d] is Dictionary):
		all[d] = {"parks": {}}
	var rec: Dictionary = all[d]
	if not rec.has("parks") or not (rec.parks is Dictionary):
		rec["parks"] = {}
	return rec


## A park's career record for a driver (made empty if there isn't one).
static func record(id: String, driver := "") -> Dictionary:
	var parks: Dictionary = driver_data(driver).parks
	if not parks.has(id) or not (parks[id] is Dictionary):
		parks[id] = {}
	var r: Dictionary = parks[id]
	for k in ["letters", "laptops", "objects"]:
		if not (r.get(k) is Array):
			r[k] = []
	if not (r.get("goals") is Dictionary):
		r["goals"] = {}
	if not r.has("hard_drive"):
		r["hard_drive"] = false
	if not (r.get("comp") is Dictionary):
		r["comp"] = {"best": 0, "medal": "", "runs": 0, "place": 0}
	return r


static func goal_done(id: String, goal: String, driver := "") -> bool:
	return bool(record(id, driver).goals.get(goal, false))


## Goals done of the park's list.
static func goals_count(id: String, driver := "") -> Vector2i:
	var r := record(id, driver)
	var n := 0
	var list := goals_for(id, int(r.get("laptop_total", 0)))
	for g in list:
		if bool(r.goals.get(g.id, false)):
			n += 1
	return Vector2i(n, list.size())


# ------------------------------------------------------------ progression
## The park opens the next one: tier 2 (a career park) or gold (a
## competition park).
static func gate_done(i: int, driver := "") -> bool:
	if i < 0 or i >= PARKS.size():
		return false
	var id := str(PARKS[i].id)
	if is_competition(id):
		return str(record(id, driver).comp.get("medal", "")) == "gold"
	if Edition.is_demo():
		# (Nov 9, Rauel's Demo update) Both score tiers and S-C-A-L-E.
		return goal_done(id, "score1", driver) and goal_done(id, "score2", driver) and goal_done(id, "letters", driver)
	return goal_done(id, "score2", driver)


## Open: every park before it has had its gate done (in order).
static func is_unlocked(i: int, driver := "") -> bool:
	return i < unlocked_count(driver)


static func unlocked_count(driver := "") -> int:
	var most := PARKS.size()
	if Edition.is_demo():
		most = mini(most, Edition.DEMO_LEVELS.basher.size())   # (the Demo's three parks)
	var n := 1
	while n < most and gate_done(n - 1, driver):
		n += 1
	return n


static func complete(driver := "") -> bool:
	return gate_done(PARKS.size() - 1, driver)


## (Nov 19) Any driver has finished the Career (gold at the Sam L. Clemens
## Estate): St. Germain's race and the Finale need it.
static func career_done_any() -> bool:
	for drv in data():
		if data()[drv] is Dictionary and complete(str(drv)):
			return true
	return false


## What finishing a park's gate opened (lines for the results screen).
static func unlock_lines(i: int) -> Array[String]:
	var out: Array[String] = []
	if Edition.is_demo() and i + 1 >= Edition.DEMO_LEVELS.basher.size():
		out.append("THE OTHER SIX PARKS ARE IN THE FULL GAME")
		return out
	if i + 1 < PARKS.size():
		out.append("UNLOCKED: %s" % str(PARKS[i + 1].name).to_upper())
		if Edition.is_demo():
			out.append("OPEN IN FREE PLAY TOO")
	else:
		out.append("BASHER PARK CAREER COMPLETE!")
	return out


# ------------------------------------------------------------ laptop counts
static func _counts_data() -> Dictionary:
	if not _counts_loaded:
		_counts_loaded = true
		_counts = {}
		if FileAccess.file_exists(counts_path):
			var d = JSON.parse_string(FileAccess.get_file_as_string(counts_path))
			if d is Dictionary:
				_counts = d
	return _counts


## A park's laptops as last seen in its scene (0 if never played).
static func laptops_seen(id: String) -> int:
	return int(_counts_data().get(id, 0))


## For the menus: the recorded count, else 5 (the career's number).
static func laptops_in(id: String) -> int:
	var n := laptops_seen(id)
	return n if n > 0 else 5


static func note_laptops(id: String, n: int) -> void:
	if n <= 0 or laptops_seen(id) == n:
		return
	_counts_data()[id] = n
	var f := FileAccess.open(counts_path, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(_counts, "  "))


# ------------------------------------------------------------ competition maths
## The penalty share for one occurrence of a trick name (n-th time, 1-based).
static func repeat_factor(n: int) -> float:
	return REPEAT[clampi(n - 1, 0, REPEAT.size() - 1)]


## A banked combo in a competition run: its points after the repetition
## penalty. names: the combo's trick names; weights: each name's own points
## where known (the rest of `base` shared out over the names without any);
## counts: name -> times already scored this run (updated here).
static func apply_repetition(points: int, base: int, names: Array, weights: Dictionary, counts: Dictionary) -> int:
	if names.is_empty() or points <= 0:
		return points
	var w: Array[float] = []
	var known := 0.0
	var unknown := 0
	for n in names:
		var x := float(weights.get(n, 0.0))
		w.append(x)
		if x > 0.0:
			known += x
		else:
			unknown += 1
	var rest := maxf(float(base) - known, 0.0)
	var total := 0.0
	for i in w.size():
		if w[i] <= 0.0:
			w[i] = rest / float(unknown) if unknown > 0 and rest > 0.0 else 0.0
		total += w[i]
	if total <= 0.0:
		for i in w.size():
			w[i] = 1.0
		total = float(w.size())
	var share := 0.0
	for i in names.size():
		var n := str(names[i])
		var c := int(counts.get(n, 0)) + 1
		counts[n] = c
		share += w[i] * repeat_factor(c)
	return int(round(float(points) * share / total))


static func medal_for(id: String, score: int) -> String:
	var m: Array = park(id).get("medals", [])
	var out := ""
	for i in mini(m.size(), MEDALS.size()):
		if score >= int(m[i]):
			out = MEDALS[i]
	return out


static func medal_rank(medal: String) -> int:
	return MEDALS.find(medal) + 1


## The three judges' scores (0-10, one decimal): from the score against the
## park's medal lines (bronze about 5, silver 7, gold 9), each judge a
## little off the others. Same score, same marks.
static func judges(id: String, score: int) -> Array[float]:
	var m: Array = park(id).get("medals", [1, 2, 3])
	# Along the medal lines: bronze about 5, silver 7, gold 9, then up to
	# 10 at half as much again as gold.
	var xs := [0.0, float(m[0]), float(m[1]), float(m[2]), float(m[2]) * 1.5]
	var ys := [0.0, 5.0, 7.0, 9.0, 10.0]
	var sc := float(maxi(score, 0))
	var base := 10.0
	for k in range(1, xs.size()):
		if sc <= xs[k]:
			base = lerpf(ys[k - 1], ys[k], (sc - xs[k - 1]) / maxf(xs[k] - xs[k - 1], 1.0))
			break
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s:%d" % [id, score])
	var out: Array[float] = []
	for k in 3:
		var j := clampf(base + rng.randf_range(-0.35, 0.35), 0.0, 10.0)
		if score <= 0:
			j = 0.0
		out.append(snappedf(j, 0.1))
	return out


## Five rivals from the roster (not the player's driver) with scores made
## from the park's medal lines: the best just under gold, the rest spread
## down past bronze. Same park and driver: the same rivals and scores.
## [{id, name, score}], best first.
static func rivals(id: String, player := "") -> Array:
	var me := player if player != "" else driver_id()
	var m: Array = park(id).get("medals", [10000, 20000, 35000])
	var b := float(m[0])
	var s := float(m[1])
	var g := float(m[2])
	var bands := [[g * 0.9, g * 0.98], [s * 1.05, g * 0.86], [s * 0.88, s * 1.02], [b * 1.1, s * 0.82], [b * 0.6, b * 0.95]]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("rivals:%s:%s" % [id, me])
	var pool: Array = []
	var boss := boss_of(id, me)
	for d in Roster.DRIVERS:
		if str(d.id) != me and str(d.id) != boss:
			pool.append(d)
	for i in range(pool.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t = pool[i]
		pool[i] = pool[j]
		pool[j] = t
	var out: Array = []
	if boss != "":   # (Nov 19: the park's boss, just under gold, in the top spot)
		out.append({"id": boss, "name": Roster.full_name(Roster.driver(boss)), "score": boss_score(id), "boss": true})
	var first := out.size()
	for i in mini(5 - first, pool.size()):
		var band: Array = bands[i + first]
		var sc := int(round(rng.randf_range(float(band[0]), float(band[1])) / 50.0) * 50.0)
		out.append({"id": str(pool[i].id), "name": Roster.full_name(pool[i]), "score": sc})
	return out


## The leaderboard with the player in it: [{id, name, score, you}], best
## first, and the player's place (1-6).
static func leaderboard(id: String, score: int, player := "") -> Dictionary:
	var me := player if player != "" else driver_id()
	var rows := rivals(id, me)
	rows.append({"id": me, "name": Roster.full_name(Roster.driver(me)), "score": score, "you": true})
	rows.sort_custom(func(a, b): return int(a.score) > int(b.score) or (int(a.score) == int(b.score) and bool(a.get("you", false))))
	var place := 1
	for i in rows.size():
		if bool(rows[i].get("you", false)):
			place = i + 1
	return {"rows": rows, "place": place}


## Records a finished competition run; returns the lines for the medal
## screen (new best, unlocks).
static func record_competition(id: String, score: int, place: int, driver := "") -> Array[String]:
	var out: Array[String] = []
	var i := index_of(id)
	var r := record(id, driver)
	var c: Dictionary = r.comp
	var was_gate := gate_done(i, driver)
	var medal := medal_for(id, score)
	c["runs"] = int(c.get("runs", 0)) + 1
	if score > int(c.get("best", 0)):
		c["best"] = score
		if int(c.get("runs", 0)) > 1:
			out.append("NEW BEST")
	if medal_rank(medal) > medal_rank(str(c.get("medal", ""))):
		c["medal"] = medal
	if place > 0 and (int(c.get("place", 0)) == 0 or place < int(c.get("place", 0))):
		c["place"] = place
	save()
	if not was_gate and gate_done(i, driver):
		out.append_array(unlock_lines(i))
	# (Nov 19) T-Henny / the Vice Dean.
	if boss_of(id, driver) != "" and beats_boss(id, score, medal):
		var line := unlock_boss(id)
		if line != "":
			out.append(line)
	return out


# ------------------------------------------------------------ helpers
static func commas(n: int) -> String:
	var s := str(absi(n))
	var out := ""
	while s.length() > 3:
		out = "," + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return ("-" if n < 0 else "") + s + out


static func ordinal(n: int) -> String:
	var suf := "TH"
	if n % 100 < 11 or n % 100 > 13:
		suf = {1: "ST", 2: "ND", 3: "RD"}.get(n % 10, "TH")
	return "%d%s" % [n, suf]
