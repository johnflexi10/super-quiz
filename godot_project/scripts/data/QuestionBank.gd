class_name QuestionBank
extends RefCounted

const QUESTIONS_PATH := "res://data/questions_ptbr.json"
const SEEN_PATH := "user://seen_questions.json"

static var _questions: Array = []
static var _seen_ids: Dictionary = {}
static var _seen_loaded: bool = false
static var _last_picked_ids: Dictionary = {}
static var _rng: RandomNumberGenerator = null

static func clear_cache() -> void:
	_questions.clear()

static func _get_rng() -> RandomNumberGenerator:
	if _rng == null:
		_rng = RandomNumberGenerator.new()
		_rng.randomize()
	return _rng

static func _shuffle_array(arr: Array) -> void:
	var rng := _get_rng()
	for i in range(arr.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp = arr[i]
		arr[i] = arr[j]
		arr[j] = tmp

static func _load_seen() -> void:
	if _seen_loaded:
		return
	_seen_loaded = true
	_seen_ids.clear()
	if not FileAccess.file_exists(SEEN_PATH):
		return
	var text := FileAccess.get_file_as_string(SEEN_PATH)
	var parsed = JSON.parse_string(text)
	if typeof(parsed) == TYPE_ARRAY:
		for item in parsed:
			var sid := String(item)
			if not sid.is_empty():
				_seen_ids[sid] = true

static func _save_seen() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var keys := _seen_ids.keys()
	var f := FileAccess.open(SEEN_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(keys))
		f.close()

static func mark_questions_seen(ids: Array) -> void:
	_load_seen()
	for id_val in ids:
		var sid := String(id_val)
		if not sid.is_empty():
			_seen_ids[sid] = true
	_save_seen()

static func clear_seen_history() -> void:
	_seen_ids.clear()
	_last_picked_ids.clear()
	_seen_loaded = true
	_save_seen()

static func _reset_seen_for_pool(pool: Array) -> void:
	for q in pool:
		var qid := String(q.get("id", ""))
		_seen_ids.erase(qid)

static func _clone_with_shuffled_options(q: Dictionary) -> Dictionary:
	var copy: Dictionary = q.duplicate(true)
	var opts: Array = copy.get("options", [])
	if opts.size() != 4:
		return copy
	var c_idx := clampi(int(copy.get("correct_index", 0)), 0, 3)
	var correct_text := String(opts[c_idx])
	var shuffled := opts.duplicate()
	_shuffle_array(shuffled)
	copy["options"] = shuffled
	copy["correct_index"] = maxi(0, shuffled.find(correct_text))
	return copy

static func _pick_survival_from_bucket(bucket: Array, target_lv1: int, target_lv2: int, target_lv3: int, max_total: int, picked_set: Dictionary) -> Array:
	if bucket.is_empty() or max_total <= 0:
		return []
	var lv1: Array = []
	var lv2: Array = []
	var lv3: Array = []
	for q in bucket:
		var qid := String(q.get("id", ""))
		if picked_set.has(qid):
			continue
		var lvl := int(q.get("confusion_level", 1))
		if lvl >= 3:
			lv3.append(q)
		elif lvl == 2:
			lv2.append(q)
		else:
			lv1.append(q)
	_shuffle_array(lv1)
	_shuffle_array(lv2)
	_shuffle_array(lv3)

	var out: Array = []
	var take1 := mini(target_lv1, mini(lv1.size(), max_total - out.size()))
	for i in range(take1):
		out.append(lv1[i])
		picked_set[String(lv1[i].get("id", ""))] = true

	var take2 := mini(target_lv2, mini(lv2.size(), max_total - out.size()))
	for i in range(take2):
		out.append(lv2[i])
		picked_set[String(lv2[i].get("id", ""))] = true

	var take3 := mini(target_lv3, mini(lv3.size(), max_total - out.size()))
	for i in range(take3):
		out.append(lv3[i])
		picked_set[String(lv3[i].get("id", ""))] = true

	if out.size() < max_total:
		var leftovers: Array = []
		for i in range(take1, lv1.size()):
			leftovers.append(lv1[i])
		for i in range(take2, lv2.size()):
			leftovers.append(lv2[i])
		for i in range(take3, lv3.size()):
			leftovers.append(lv3[i])
		_shuffle_array(leftovers)
		for q in leftovers:
			if out.size() >= max_total:
				break
			var qid := String(q.get("id", ""))
			if not picked_set.has(qid):
				out.append(q)
				picked_set[qid] = true
	return out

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
	if all_q.is_empty() or count <= 0:
		return []
	_load_seen()

	var filter_cat := (not category.is_empty() and category != "Todas")
	var cat_pool: Array = []
	if filter_cat:
		for q in all_q:
			if String(q.get("category", "")) == category:
				cat_pool.append(q)
	if cat_pool.is_empty():
		cat_pool = all_q.duplicate()

	var excluded_set := _seen_ids.duplicate()
	var explicit_exclude := {}
	for eid in exclude_ids:
		var se := String(eid)
		excluded_set[se] = true
		explicit_exclude[se] = true

	var unseen: Array = []
	var seen_in_cat: Array = []
	for q in cat_pool:
		var qid := String(q.get("id", ""))
		if excluded_set.has(qid):
			if not explicit_exclude.has(qid):
				seen_in_cat.append(q)
		else:
			unseen.append(q)

	var picked: Array = []
	var picked_set := {}

	if mode == "survival":
		var n1 := roundi(float(count) * 0.50)
		var n3 := maxi(1, roundi(float(count) * 0.15)) if count >= 3 else 0
		var n2 := maxi(0, count - n1 - n3)

		var from_unseen := _pick_survival_from_bucket(unseen, n1, n2, n3, count, picked_set)
		picked.append_array(from_unseen)

		if picked.size() < count:
			_reset_seen_for_pool(cat_pool)
			var got1 := 0
			var got2 := 0
			var got3 := 0
			for pq in picked:
				var plvl := int(pq.get("confusion_level", 1))
				if plvl >= 3:
					got3 += 1
				elif plvl == 2:
					got2 += 1
				else:
					got1 += 1
			var rem1 := maxi(0, n1 - got1)
			var rem2 := maxi(0, n2 - got2)
			var rem3 := maxi(0, n3 - got3)
			var older_seen: Array = []
			var recent_seen: Array = []
			for q in seen_in_cat:
				if _last_picked_ids.has(String(q.get("id", ""))):
					recent_seen.append(q)
				else:
					older_seen.append(q)
			if not older_seen.is_empty():
				var from_older := _pick_survival_from_bucket(older_seen, rem1, rem2, rem3, count - picked.size(), picked_set)
				picked.append_array(from_older)
			if picked.size() < count and not recent_seen.is_empty():
				var from_recent := _pick_survival_from_bucket(recent_seen, count, count, count, count - picked.size(), picked_set)
				picked.append_array(from_recent)
	else:
		_shuffle_array(unseen)
		var take_unseen := mini(count, unseen.size())
		for i in range(take_unseen):
			var q: Dictionary = unseen[i]
			picked.append(q)
			picked_set[String(q.get("id", ""))] = true

		if picked.size() < count:
			_reset_seen_for_pool(cat_pool)
			var older_seen: Array = []
			var recent_seen: Array = []
			for q in seen_in_cat:
				if _last_picked_ids.has(String(q.get("id", ""))):
					recent_seen.append(q)
				else:
					older_seen.append(q)
			_shuffle_array(older_seen)
			_shuffle_array(recent_seen)
			for q in older_seen:
				if picked.size() >= count:
					break
				var qid := String(q.get("id", ""))
				if not picked_set.has(qid):
					picked.append(q)
					picked_set[qid] = true
			for q in recent_seen:
				if picked.size() >= count:
					break
				var qid := String(q.get("id", ""))
				if not picked_set.has(qid):
					picked.append(q)
					picked_set[qid] = true

	if picked.size() < count:
		var fallback := all_q.duplicate()
		_shuffle_array(fallback)
		for q in fallback:
			if picked.size() >= count:
				break
			var qid := String(q.get("id", ""))
			if not picked_set.has(qid) and not explicit_exclude.has(qid):
				picked.append(q)
				picked_set[qid] = true

	if mode == "survival":
		picked.sort_custom(func(a, b): return int(a.get("confusion_level", 1)) < int(b.get("confusion_level", 1)))

	_last_picked_ids.clear()
	var picked_ids: Array = []
	var result: Array = []
	for q in picked:
		var qid := String(q.get("id", ""))
		_last_picked_ids[qid] = true
		picked_ids.append(qid)
		result.append(_clone_with_shuffled_options(q))
	mark_questions_seen(picked_ids)
	return result
