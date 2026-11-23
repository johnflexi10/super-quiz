class_name QuestionBank
extends RefCounted

const QUESTIONS_PATH := "res://data/questions_ptbr.json"

static var _questions: Array = []

static func clear_cache() -> void:
	_questions.clear()

static func load_questions(force_reload: bool = false) -> Array:
	if not _questions.is_empty() and not force_reload:
		return _questions
	if not FileAccess.file_exists(QUESTIONS_PATH):
		push_warning("Questions file missing: %s" % QUESTIONS_PATH)
		return []
	var text := FileAccess.get_file_as_string(QUESTIONS_PATH)
	var parsed = JSON.parse_string(text)
	if typeof(parsed) == TYPE_ARRAY:
		_questions = parsed
	elif typeof(parsed) == TYPE_DICTIONARY and parsed.has("questions"):
		_questions = parsed["questions"]
	return _questions

static func get_categories() -> Array[String]:
	return [
		"Conhecimentos básicos",
		"Animais",
		"Comida",
		"Geografia",
		"Matemática",
		"Objetos",
		"Corpo humano",
		"Cotidiano",
		"Pegadinhas",
		"Perguntas absurdas"
	]

static func pick_training_questions(count: int, mode: String = "classic", exclude_ids: Array = [], category: String = "Todas") -> Array:
	var all_q := load_questions()
	if all_q.is_empty():
		return []
	var pool: Array = []
	var filter_cat := (not category.is_empty() and category != "Todas")
	for q in all_q:
		if filter_cat and String(q.get("category", "")) != category:
			continue
		if not (q.get("id", "") in exclude_ids):
			pool.append(q)
	if pool.size() < count and filter_cat:
		for q in all_q:
			if String(q.get("category", "")) == category and not (q in pool):
				pool.append(q)
	if pool.size() < count:
		pool = all_q.duplicate()
	pool.shuffle()
	if mode == "survival":
		pool.sort_custom(func(a, b): return int(a.get("confusion_level", 1)) < int(b.get("confusion_level", 1)))
		# Take a balanced ascending confusion sample
		var selected: Array = []
		var step := maxf(1.0, float(pool.size()) / float(max(count, 1)))
		for i in range(min(count, pool.size())):
			var idx := mini(int(i * step), pool.size() - 1)
			selected.append(pool[idx])
		return selected
	return pool.slice(0, min(count, pool.size()))
