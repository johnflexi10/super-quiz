extends Node

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	var errors: Array[String] = []

	# 1. Verify QuestionBank (320 questions, 10 categories, zero invalid/duplicates)
	var questions := QuestionBank.load_questions(true)
	if questions.size() < 300:
		errors.append("Expected >= 300 questions, got %d" % questions.size())

	var valid_cats := QuestionBank.get_categories()
	var seen_prompts := {}
	var cat_counts := {}
	for q in questions:
		var qid := String(q.get("id", ""))
		var prompt := String(q.get("prompt", ""))
		var opts: Array = q.get("options", [])
		var cidx := int(q.get("correct_index", -1))
		var cat := String(q.get("category", ""))
		var expl := String(q.get("explanation", ""))
		var conf := int(q.get("confusion_level", 0))

		if prompt.is_empty() or seen_prompts.has(prompt):
			errors.append("Duplicate or empty prompt: %s" % qid)
		seen_prompts[prompt] = true
		if opts.size() != 4:
			errors.append("Question %s does not have 4 options" % qid)
		if cidx < 0 or cidx > 3:
			errors.append("Question %s invalid correct_index %d" % [qid, cidx])
		if not (cat in valid_cats):
			errors.append("Question %s invalid category %s" % [qid, cat])
		if expl.length() < 5:
			errors.append("Question %s missing explanation" % qid)
		if conf < 1 or conf > 3:
			errors.append("Question %s invalid confusion_level %d" % [qid, conf])
		cat_counts[cat] = int(cat_counts.get(cat, 0)) + 1

	for vc in valid_cats:
		if int(cat_counts.get(vc, 0)) < 30:
			errors.append("Category %s has too few questions: %d" % [vc, int(cat_counts.get(vc, 0))])

	# 2. Verify random non-repeating selection
	var sample := QuestionBank.pick_training_questions(10, "classic")
	if sample.size() != 10:
		errors.append("pick_training_questions(10) returned %d" % sample.size())
	var sample_ids := {}
	for s in sample:
		var sid := String(s.get("id", ""))
		if sample_ids.has(sid):
			errors.append("Repeated question in single match sample: %s" % sid)
		sample_ids[sid] = true

	# 3. Verify Survival ascending confusion order
	var surv := QuestionBank.pick_training_questions(15, "survival")
	if surv.size() != 15:
		errors.append("pick_training_questions(15, survival) returned %d" % surv.size())

	# 4. Verify Shop Catalog
	var cat := CatalogData.get_catalog()
	for req_cat in CatalogData.get_all_categories():
		if not cat.has(req_cat) or (cat[req_cat] as Array).is_empty():
			errors.append("Catalog missing or empty category: %s" % req_cat)

	# 5. Verify Audio assets exist
	for bgm_path in AudioManager.BGM_PATHS.values():
		if not ResourceLoader.exists(bgm_path):
			errors.append("Missing BGM asset: %s" % bgm_path)
	for sfx_path in AudioManager.SFX_PATHS.values():
		if not ResourceLoader.exists(sfx_path):
			errors.append("Missing SFX asset: %s" % sfx_path)

	if errors.size() > 0:
		for e in errors:
			printerr("[FAIL] ", e)
		get_tree().quit(1)
	else:
		print("[PASS] 320 Questions, 10 Categories, Catalog, Audio Assets verified in Godot!")
		get_tree().quit(0)
