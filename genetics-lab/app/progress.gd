# Autoload "Progress": the single player profile for the garden game and quiz,
# plus app settings. Saved as JSON in user:// (on the Pi: ~/.local/share/godot/...).
#
# Scoring follows ASU's verified structure (pre-quiz bonus 50 once, 10 points per
# challenge, 10 per collected variety, a 100-point badge per completed category,
# quiz 6 questions × 10 points per attempt, up to 5 attempts, all attempts add up).
# ASU's grand total (1,390)
# depends on their own challenge list, which could not be verified; this lab's maximum
# is computed from its own content by max_score().
#
# Command-line options: --nosave (never write files), --demo-progress (sample data,
# for screenshots).
extends Node

signal changed

const GG = preload("res://core/garden/garden_genes.gd")
const Challenges = preload("res://core/garden/challenges.gd")

const SAVE_PATH = "user://save.json"
const SETTINGS_PATH = "user://settings.json"
const PREQUIZ_POINTS = 50
const CHALLENGE_POINTS = 10
const VARIETY_POINTS = 10
const BADGE_POINTS = 100
const QUIZ_QUESTIONS = 6
const QUIZ_POINTS = 10
const QUIZ_ATTEMPTS = 5

var data = {}
var settings = {"sound": true, "perf": false}
var persist = true


func _ready() -> void:
	var args = OS.get_cmdline_args()
	persist = not args.has("--nosave") and not args.has("--demo-progress")
	_load_settings()
	if args.has("--demo-progress"):
		_demo()
	else:
		_load()


func blank() -> Dictionary:
	return {
		"version": 1, "started": false, "name": "", "experience": "",
		"prequiz_done": false, "prequiz_score": 0,
		"played": [], "solved": [], "collection": [], "badges": [],
		"quiz_attempts": [], "garden_seed": 1,
	}


func has_game() -> bool:
	return data.get("started", false)


func new_game(player_name: String, experience: String) -> void:
	data = blank()
	data.started = true
	data.name = player_name.strip_edges().substr(0, 20)
	data.experience = experience
	save()


func delete_game() -> void:
	data = blank()
	var d = Directory.new()
	if persist and d.file_exists(SAVE_PATH):
		d.remove(SAVE_PATH)
	emit_signal("changed")


# --- game events -----------------------------------------------------------------

func set_prequiz(correct: int) -> void:
	if data.prequiz_done:
		return
	data.prequiz_done = true
	data.prequiz_score = correct
	save()


# Playing a category puts its starter plants in the collection.
func play_categories(cats: Array) -> void:
	for c in cats:
		if not data.played.has(c):
			data.played.append(c)
		for k in GG.CATEGORY_INFO[c].starters:
			if not data.collection.has(k):
				data.collection.append(k)
	save()


func collect(variety: String) -> bool:
	if data.collection.has(variety) or not GG.all_varieties().has(variety):
		return false
	data.collection.append(variety)
	save()
	return true


# Returns any badge category newly earned.
func solve(challenge_id: String) -> String:
	if data.solved.has(challenge_id):
		return ""
	data.solved.append(challenge_id)
	var cat = Challenges.by_id(challenge_id).cat
	var earned = ""
	if not data.badges.has(cat) and solved_in(cat) == Challenges.count_in(cat):
		data.badges.append(cat)
		earned = cat
	save()
	return earned


func solved_in(cat: String) -> int:
	var n = 0
	for id in data.solved:
		if Challenges.by_id(id).get("cat", "") == cat:
			n += 1
	return n


func is_solved(id: String) -> bool:
	return data.solved.has(id)


func next_challenge(cat: String) -> Dictionary:
	for c in Challenges.CHALLENGES:
		if c.cat == cat and not data.solved.has(c.id):
			return c
	return {}


func quiz_attempts_left() -> int:
	return QUIZ_ATTEMPTS - data.quiz_attempts.size()


func add_quiz_attempt(correct: int) -> void:
	if quiz_attempts_left() <= 0:
		return
	data.quiz_attempts.append(correct)
	save()


func next_garden_seed() -> int:
	data.garden_seed = int(data.get("garden_seed", 1)) + 1
	return data.garden_seed * 7919 + OS.get_ticks_msec() % 1000


# --- score -----------------------------------------------------------------------

# As in ASU (quiz worth 300 = 5 attempts x 6 questions x 10 points), every attempt's
# correct answers add to the score.
func quiz_total() -> int:
	var t = 0
	for a in data.quiz_attempts:
		t += int(a)
	return t


func best_quiz() -> int:
	var b = 0
	for a in data.quiz_attempts:
		b = int(max(b, a))
	return b


func score_parts() -> Array:
	return [
		{"label": "Pre-quiz (taken)", "points": PREQUIZ_POINTS if data.prequiz_done else 0, "max": PREQUIZ_POINTS},
		{"label": "Challenges solved", "points": data.solved.size() * CHALLENGE_POINTS,
			"max": Challenges.CHALLENGES.size() * CHALLENGE_POINTS},
		{"label": "Varieties collected", "points": data.collection.size() * VARIETY_POINTS,
			"max": GG.all_varieties().size() * VARIETY_POINTS},
		{"label": "Category badges", "points": data.badges.size() * BADGE_POINTS,
			"max": GG.CATEGORIES.size() * BADGE_POINTS},
		{"label": "Quiz (all attempts)", "points": quiz_total() * QUIZ_POINTS,
			"max": QUIZ_ATTEMPTS * QUIZ_QUESTIONS * QUIZ_POINTS},
	]


func score() -> int:
	var t = 0
	for p in score_parts():
		t += p.points
	return t


func max_score() -> int:
	var t = 0
	for p in score_parts():
		t += p.max
	return t


# --- settings --------------------------------------------------------------------

func set_setting(key: String, value) -> void:
	settings[key] = value
	if persist:
		_write(SETTINGS_PATH, settings)
	emit_signal("changed")


# --- files -----------------------------------------------------------------------

func save() -> void:
	if persist:
		_write(SAVE_PATH, data)
	emit_signal("changed")


func _load() -> void:
	data = blank()
	var loaded = _read(SAVE_PATH)
	if typeof(loaded) == TYPE_DICTIONARY:
		for k in data.keys():
			if loaded.has(k) and typeof(loaded[k]) == typeof(data[k]):
				data[k] = loaded[k]
			elif loaded.has(k) and typeof(data[k]) == TYPE_INT and typeof(loaded[k]) == TYPE_REAL:
				data[k] = int(loaded[k])  # JSON numbers load as floats
		var attempts = []
		for a in data.quiz_attempts:
			attempts.append(int(a))
		data.quiz_attempts = attempts
		data.prequiz_score = int(data.prequiz_score)


func _load_settings() -> void:
	var loaded = _read(SETTINGS_PATH)
	if typeof(loaded) == TYPE_DICTIONARY:
		for k in settings.keys():
			if loaded.has(k) and typeof(loaded[k]) == typeof(settings[k]):
				settings[k] = loaded[k]


func _read(path: String):
	var f = File.new()
	if not f.file_exists(path) or f.open(path, File.READ) != OK:
		return null
	var parsed = JSON.parse(f.get_as_text())
	f.close()
	return parsed.result if parsed.error == OK else null


func _write(path: String, value) -> void:
	# Write to a temporary file first so a power cut mid-write cannot corrupt the save.
	var tmp = path + ".tmp"
	var f = File.new()
	if f.open(tmp, File.WRITE) != OK:
		push_warning("Could not save " + path)
		return
	f.store_string(JSON.print(value, "  "))
	f.close()
	var d = Directory.new()
	if d.file_exists(path):
		d.remove(path)
	d.rename(tmp, path)


func _demo() -> void:
	data = blank()
	data.started = true
	data.name = "Asha"
	data.experience = "Some"
	data.prequiz_done = true
	data.prequiz_score = 4
	play_categories(["complete", "incomplete", "codominance"])
	for c in Challenges.CHALLENGES:
		if c.cat == "complete" or (c.cat == "incomplete" and int(c.id.substr(1)) <= 4):
			solve(c.id)
	collect("flower:Pp")
	collect("starch:Rr")
	collect("marker:SL")
	data.quiz_attempts = [4, 5]
