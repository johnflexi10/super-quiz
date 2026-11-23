extends Control

const QUESTION_SCENE := preload("res://scenes/ui/QuestionScreen.tscn")
const REVEAL_SCENE := preload("res://scenes/ui/AnswerRevealScreen.tscn")
const SCOREBOARD_SCENE := preload("res://scenes/ui/RoundScoreboardScreen.tscn")

@onready var subview_holder: Control = $SubViewHolder
@onready var floating_pause_btn: Button = $FloatingPauseButton
@onready var pause_backdrop: ColorRect = $PauseBackdrop
@onready var pause_modal: PanelContainer = $PauseModal
@onready var pause_title: Label = $PauseModal/VBox/Title
@onready var resume_btn: Button = $PauseModal/VBox/ResumeButton
@onready var quit_btn: Button = $PauseModal/VBox/QuitButton

var _q_view: Control = null
var _r_view: Control = null
var _s_view: Control = null

# Training mode local state (solo practice only — never fakes multiplayer!)
var _train_questions: Array = []
var _train_idx: int = 0
var _train_score: int = 0
var _train_correct: int = 0
var _train_wrong: int = 0
var _train_streak: int = 0
var _train_lives: int = 3
var _train_time_left: float = 15.0
var _train_max_time: float = 15.0
var _train_active: bool = false
var _train_answered: bool = false
var _train_choice: int = -1
var _train_skipped: bool = false
var _train_response_times: Array[int] = []
var _train_lifelines := {"5050": 1, "audience": 1, "skip": 1}
var _train_bots: Array = []

const BOT_PROFILES := [
	{
		"user_id": "bot_luna",
		"username": "Luna (Bot)",
		"skill": 0.78,
		"equipped": {"character_id": "char_luna", "outfit_id": "outfit_default", "hair_id": "hair_default", "glasses_id": "none", "hat_id": "none"}
	},
	{
		"user_id": "bot_rafa",
		"username": "Rafa7 (Bot)",
		"skill": 0.71,
		"equipped": {"character_id": "char_rafa", "outfit_id": "outfit_default", "hair_id": "hair_default", "glasses_id": "none", "hat_id": "none"}
	},
	{
		"user_id": "bot_mika",
		"username": "Mika (Bot)",
		"skill": 0.65,
		"equipped": {"character_id": "char_mika", "outfit_id": "outfit_default", "hair_id": "hair_default", "glasses_id": "none", "hat_id": "none"}
	},
]

func _ready() -> void:
	UIThemeHelper.style_card_panel(pause_modal, UIThemeHelper.COL_NAVY_PANEL, UIThemeHelper.COL_GOLD_BORDER, 24)
	UIThemeHelper.style_label_title(pause_title, 22, Color(1.0, 0.90, 0.28))
	UIThemeHelper.style_button(resume_btn, UIThemeHelper.COL_GREEN, UIThemeHelper.COL_GREEN_BORDER, 18, 18)
	UIThemeHelper.style_button(quit_btn, UIThemeHelper.COL_RED, UIThemeHelper.COL_RED_BORDER, 18, 18)
	UIThemeHelper.style_button(floating_pause_btn, UIThemeHelper.COL_PURPLE, UIThemeHelper.COL_PURPLE_BORDER, 16, 20)
	floating_pause_btn.pressed.connect(_toggle_pause_modal)
	resume_btn.pressed.connect(_close_pause_modal)
	quit_btn.pressed.connect(_on_quit_match)
	UIThemeHelper.attach_click_sfx(self)

	_instantiate_subviews()

	if GameState.is_training_mode:
		_start_training_session()
	else:
		_bind_multiplayer_signals()
		if not GameState.current_question.is_empty():
			_on_question_received(GameState.current_question)

func _instantiate_subviews() -> void:
	_q_view = QUESTION_SCENE.instantiate()
	_q_view.answer_chosen.connect(_on_answer_chosen)
	_q_view.lifeline_requested.connect(_on_lifeline_requested)
	_q_view.reaction_requested.connect(_on_reaction_requested)
	_q_view.pause_requested.connect(_toggle_pause_modal)
	subview_holder.add_child(_q_view)

	_r_view = REVEAL_SCENE.instantiate()
	_r_view.visible = false
	subview_holder.add_child(_r_view)

	_s_view = SCOREBOARD_SCENE.instantiate()
	_s_view.visible = false
	subview_holder.add_child(_s_view)

func _bind_multiplayer_signals() -> void:
	GameState.match_question_received.connect(_on_question_received)
	GameState.match_timer_updated.connect(_on_timer_updated)
	GameState.match_answer_locked.connect(_on_answer_locked)
	GameState.match_lifeline_received.connect(_on_lifeline_received)
	GameState.match_reveal_received.connect(_on_reveal_received)
	GameState.match_scoreboard_received.connect(_on_scoreboard_received)
	GameState.match_ended_received.connect(_on_match_ended)
	GameState.player_reaction_received.connect(_on_player_reaction)
	GameState.lobby_updated.connect(func():
		if _q_view != null and _q_view.visible:
			_q_view.update_players_bar(GameState.lobby_players)
	)

func _show_only(target: Control) -> void:
	_q_view.visible = (target == _q_view)
	_r_view.visible = (target == _r_view)
	_s_view.visible = (target == _s_view)
	if floating_pause_btn != null:
		floating_pause_btn.visible = (target != _q_view)
	var stage := SceneRouter.get_stage()
	if stage != null:
		if target == _r_view:
			stage.set_camera_mode(StageController.CameraMode.REVEAL)
		elif target == _s_view:
			stage.set_camera_mode(StageController.CameraMode.SCOREBOARD)
		elif target == _q_view:
			stage.set_camera_mode(StageController.CameraMode.QUESTION)

func _on_question_received(q: Dictionary) -> void:
	AudioManager.play_sfx("round_start")
	var stage := SceneRouter.get_stage()
	if stage != null:
		stage.set_camera_mode(StageController.CameraMode.QUESTION)
		stage.trigger_confetti(false)
		stage.reset_pedestal_rings()
		stage.update_stage_players(GameState.lobby_players)
		stage.trigger_stage_light_cue("match_start")
	_show_only(_q_view)
	_q_view.display_question(q)

func _on_timer_updated(time_left: float, max_time: float, answered_count: int, total_players: int) -> void:
	if _q_view != null:
		_q_view.update_timer(time_left, max_time, answered_count, total_players)

func _on_answer_locked(choice_index: int) -> void:
	if _q_view != null:
		_q_view.lock_choice(choice_index)

func _on_lifeline_received(data: Dictionary) -> void:
	if _q_view != null:
		_q_view.apply_lifeline_result(data)

func _on_reveal_received(data: Dictionary) -> void:
	_show_only(_r_view)
	_r_view.show_reveal(data)

func _on_scoreboard_received(data: Dictionary) -> void:
	_show_only(_s_view)
	_s_view.show_scoreboard(data)

func _on_match_ended(_data: Dictionary) -> void:
	SceneRouter.navigate_to("podium")

func _on_answer_chosen(choice_idx: int) -> void:
	if GameState.is_training_mode:
		if _train_answered or not _train_active:
			return
		_train_answered = true
		_train_choice = choice_idx
		var elapsed_ms := int((_train_max_time - _train_time_left) * 1000.0)
		_train_response_times.append(maxi(elapsed_ms, 100))
		for b in _train_bots:
			if int(b["lives"]) > 0 and not bool(b["answered"]):
				var cur_el := _train_max_time - _train_time_left
				b["target_elapsed"] = minf(float(b["target_elapsed"]), cur_el + randf_range(0.4, 1.1))
		GameState.lobby_players = _build_training_roster(true)
		if _q_view != null:
			_q_view.update_players_bar(GameState.lobby_players)
		_check_training_all_answered()
	else:
		var q_idx := int(GameState.current_question.get("question_index", 0))
		NetworkManager.send_answer(q_idx, choice_idx)

func _on_lifeline_requested(ltype: String) -> void:
	if GameState.is_training_mode:
		_apply_training_lifeline(ltype)
	else:
		var q_idx := int(GameState.current_question.get("question_index", 0))
		NetworkManager.send_use_lifeline(q_idx, ltype)

func _on_reaction_requested(anim_name: String) -> void:
	if GameState.is_training_mode:
		var stage := SceneRouter.get_stage()
		if stage != null:
			stage.play_player_reaction(GameState.lobby_players, "local", anim_name)
	else:
		NetworkManager.send_reaction(anim_name)

func _on_player_reaction(uid: String, anim_name: String) -> void:
	var stage := SceneRouter.get_stage()
	if stage != null:
		stage.play_player_reaction(GameState.lobby_players, uid, anim_name)

func _toggle_pause_modal() -> void:
	var open := not pause_modal.visible
	pause_backdrop.visible = open
	pause_modal.visible = open
	if open:
		UIThemeHelper.animate_pop_in(pause_modal, 0.0, 0.20)

func _close_pause_modal() -> void:
	pause_modal.visible = false
	pause_backdrop.visible = false

func _on_quit_match() -> void:
	_close_pause_modal()
	AudioManager.stop_host_speech()
	if not GameState.is_training_mode:
		NetworkManager.leave_current_match()
	else:
		GameState.is_training_mode = false
	SceneRouter.navigate_to("main_menu")

# ---------------- SOLO TRAINING MODE (WITH 3 AI BOTS) ----------------
func _start_training_session() -> void:
	var default_cnt := 5 if GameState.current_mode == "blitz" else (8 if GameState.current_mode == "duo" else (20 if GameState.current_mode == "survival" else 10))
	var count := GameState.custom_question_count if GameState.custom_question_count > 0 else default_cnt
	_train_questions = QuestionBank.pick_training_questions(count, GameState.current_mode, [], GameState.selected_category)
	_train_idx = 0
	_train_score = 0
	_train_correct = 0
	_train_wrong = 0
	_train_streak = 0
	_train_lives = 3
	_train_response_times.clear()
	_train_lifelines = {"5050": 1, "audience": 1, "skip": 1}

	_train_bots.clear()
	var bot_limit := 1 if GameState.current_mode == "duo" else BOT_PROFILES.size()
	for bi in range(mini(bot_limit, BOT_PROFILES.size())):
		var bp: Dictionary = BOT_PROFILES[bi]
		_train_bots.append({
			"user_id": bp["user_id"],
			"username": bp["username"],
			"skill": float(bp["skill"]),
			"equipped": bp["equipped"].duplicate(true),
			"score": 0,
			"correct": 0,
			"wrong": 0,
			"streak": 0,
			"lives": 3,
			"answered": false,
			"connected": true,
			"target_elapsed": 4.0,
			"planned_choice": 0,
			"total_ms": 0,
			"resp_count": 0,
		})

	GameState.lobby_players = _build_training_roster(false)
	_push_next_training_question()

func _make_training_player_dict(answered: bool) -> Dictionary:
	return {
		"user_id": "local",
		"username": GameState.username,
		"score": _train_score,
		"correct": _train_correct,
		"wrong": _train_wrong,
		"streak": _train_streak,
		"lives": _train_lives,
		"answered": answered,
		"connected": true,
		"equipped": GameState.get_equipped(),
	}

func _build_training_roster(human_answered: bool) -> Array:
	var arr: Array = [_make_training_player_dict(human_answered)]
	for b in _train_bots:
		arr.append({
			"user_id": b["user_id"],
			"username": b["username"],
			"score": int(b["score"]),
			"correct": int(b["correct"]),
			"wrong": int(b["wrong"]),
			"streak": int(b["streak"]),
			"lives": int(b["lives"]),
			"answered": bool(b["answered"]),
			"connected": true,
			"equipped": b["equipped"],
		})
	return arr

func _push_next_training_question() -> void:
	var alive_bots := 0
	for b in _train_bots:
		if int(b["lives"]) > 0:
			alive_bots += 1
	var survival_over := (GameState.current_mode == "survival" and (_train_lives <= 0 or alive_bots == 0))
	if _train_idx >= _train_questions.size() or survival_over:
		_end_training_session()
		return

	var q: Dictionary = _train_questions[_train_idx]
	var default_time := 12.0 if GameState.current_mode == "blitz" else 15.0
	_train_max_time = float(GameState.custom_time_limit) if GameState.custom_time_limit > 0 else float(q.get("time_limit", default_time))
	_train_time_left = _train_max_time
	_train_active = true
	_train_answered = false
	_train_skipped = false
	_train_choice = -1

	var correct_idx := int(q.get("correct_index", 0))
	var conf := float(q.get("confusion_level", 1))
	for b in _train_bots:
		if int(b["lives"]) <= 0:
			b["answered"] = true
			continue
		b["answered"] = false
		b["target_elapsed"] = randf_range(2.2, minf(_train_max_time - 2.0, 9.5))
		var hit_prob := clampf(float(b["skill"]) - (conf - 1.0) * 0.06, 0.35, 0.90)
		if randf() < hit_prob:
			b["planned_choice"] = correct_idx
		else:
			var wrongs: Array[int] = []
			for opt_i in range(4):
				if opt_i != correct_idx:
					wrongs.append(opt_i)
			b["planned_choice"] = wrongs[randi() % wrongs.size()]

	GameState.lobby_players = _build_training_roster(false)

	var payload := {
		"question_index": _train_idx,
		"total_questions": _train_questions.size(),
		"category": q.get("category", "Geral"),
		"prompt": q.get("prompt", ""),
		"options": q.get("options", []),
		"time_limit": _train_max_time,
		"lifelines_remaining": _train_lifelines.duplicate(),
		"is_all_in": GameState.is_all_in_round(_train_idx, _train_questions.size(), GameState.current_mode),
	}
	GameState.current_question = payload
	_on_question_received(payload)

func _process(delta: float) -> void:
	if not GameState.is_training_mode or not _train_active or pause_modal.visible:
		return
	_train_time_left -= delta
	var elapsed := _train_max_time - _train_time_left
	var bot_changed := false
	var answered_cnt := 1 if _train_answered else 0
	var alive_total := 1 if _train_lives > 0 else 0
	for b in _train_bots:
		if int(b["lives"]) <= 0:
			continue
		alive_total += 1
		if not bool(b["answered"]) and elapsed >= float(b["target_elapsed"]):
			b["answered"] = true
			bot_changed = true
		if bool(b["answered"]):
			answered_cnt += 1

	if bot_changed:
		GameState.lobby_players = _build_training_roster(_train_answered)
		if _q_view != null:
			_q_view.update_players_bar(GameState.lobby_players)

	_on_timer_updated(_train_time_left, _train_max_time, answered_cnt, maxi(alive_total, 1))
	if _train_time_left <= 0.0:
		_train_active = false
		_finish_training_question()
	elif bot_changed:
		_check_training_all_answered()

func _check_training_all_answered() -> void:
	if not _train_active or not _train_answered:
		return
	for b in _train_bots:
		if int(b["lives"]) > 0 and not bool(b["answered"]):
			return
	_train_active = false
	_finish_training_question()

func _apply_training_lifeline(ltype: String) -> void:
	if int(_train_lifelines.get(ltype, 0)) <= 0 or _train_answered:
		return
	_train_lifelines[ltype] = int(_train_lifelines[ltype]) - 1
	var q: Dictionary = _train_questions[_train_idx]
	var correct_idx := int(q.get("correct_index", 0))
	if ltype == "5050":
		var wrong_indices := []
		for i in range(4):
			if i != correct_idx:
				wrong_indices.append(i)
		wrong_indices.shuffle()
		_q_view.apply_lifeline_result({
			"lifeline": "5050",
			"removed_indices": wrong_indices.slice(0, 2),
			"lifelines_remaining": _train_lifelines,
		})
	elif ltype == "audience":
		var votes := [10, 10, 10, 10]
		votes[correct_idx] = 62
		var rem := 38 - 30
		votes[(correct_idx + 1) % 4] += rem
		_q_view.apply_lifeline_result({
			"lifeline": "audience",
			"votes": votes,
			"lifelines_remaining": _train_lifelines,
		})
	elif ltype == "skip":
		_train_skipped = true
		_train_answered = true
		_q_view.apply_lifeline_result({
			"lifeline": "skip",
			"lifelines_remaining": _train_lifelines,
		})
		GameState.lobby_players = _build_training_roster(true)
		if _q_view != null:
			_q_view.update_players_bar(GameState.lobby_players)
		_check_training_all_answered()

func _wait_min_and_speech(min_sec: float, max_extra_sec: float) -> void:
	await get_tree().create_timer(min_sec).timeout
	var elapsed := 0.0
	while is_inside_tree() and AudioManager.is_host_speaking() and elapsed < max_extra_sec:
		await get_tree().create_timer(0.15).timeout
		elapsed += 0.15

func _finish_training_question() -> void:
	_train_active = false
	var q: Dictionary = _train_questions[_train_idx]
	var correct_idx := int(q.get("correct_index", 0))
	var opts: Array = q.get("options", [])
	var is_correct := (not _train_skipped) and (_train_choice == correct_idx)
	var is_all_in := GameState.is_all_in_round(_train_idx, _train_questions.size(), GameState.current_mode)
	var p_res := GameState.compute_round_score(_train_score, _train_streak, is_correct, _train_skipped, is_all_in)
	var gained := int(p_res["points_gained"])
	_train_score = int(p_res["new_score"])
	_train_streak = int(p_res["new_streak"])
	if is_correct:
		_train_correct += 1
	elif not _train_skipped:
		_train_wrong += 1
		if GameState.current_mode == "survival":
			_train_lives = maxi(_train_lives - 1, 0)

	var p_entry := _make_training_player_dict(true)
	p_entry["correct"] = is_correct
	p_entry["points_gained"] = gained
	p_entry["skipped"] = _train_skipped
	p_entry["combo_mult"] = int(p_res["combo_mult"])
	p_entry["zeroed"] = bool(p_res["zeroed"])
	p_entry["is_all_in"] = is_all_in

	var results_list: Array = [p_entry]
	for b in _train_bots:
		var b_entry := {
			"user_id": b["user_id"],
			"username": b["username"],
			"score": int(b["score"]),
			"correct": false,
			"points_gained": 0,
			"skipped": false,
			"lives": int(b["lives"]),
			"answered": true,
			"connected": true,
			"equipped": b["equipped"],
			"streak": int(b["streak"]),
			"combo_mult": 1,
			"zeroed": false,
			"is_all_in": is_all_in,
		}
		if int(b["lives"]) > 0:
			var b_choice := int(b["planned_choice"])
			var b_elapsed := float(b["target_elapsed"])
			b["total_ms"] = int(b["total_ms"]) + int(b_elapsed * 1000.0)
			b["resp_count"] = int(b["resp_count"]) + 1
			var b_correct := (b_choice == correct_idx)
			var b_res := GameState.compute_round_score(int(b["score"]), int(b["streak"]), b_correct, false, is_all_in)
			b["score"] = int(b_res["new_score"])
			b["streak"] = int(b_res["new_streak"])
			if b_correct:
				b["correct"] = int(b["correct"]) + 1
				b_entry["correct"] = true
			else:
				b["wrong"] = int(b["wrong"]) + 1
				if GameState.current_mode == "survival":
					b["lives"] = maxi(int(b["lives"]) - 1, 0)
			b_entry["points_gained"] = int(b_res["points_gained"])
			b_entry["score"] = int(b["score"])
			b_entry["streak"] = int(b["streak"])
			b_entry["combo_mult"] = int(b_res["combo_mult"])
			b_entry["zeroed"] = bool(b_res["zeroed"])
			b_entry["lives"] = int(b["lives"])
		results_list.append(b_entry)

	GameState.lobby_players = _build_training_roster(true)

	var reveal_data := {
		"question_index": _train_idx,
		"correct_index": correct_idx,
		"correct_text": String(opts[correct_idx]) if correct_idx < opts.size() else "",
		"explanation": String(q.get("explanation", "")),
		"is_all_in": is_all_in,
		"player_results": results_list,
	}
	GameState.last_reveal = reveal_data
	_on_reveal_received(reveal_data)

	await _wait_min_and_speech(2.4, 3.0)
	if not is_inside_tree():
		return

	var sb_standings := _build_sorted_training_standings()
	var sb_data := {
		"question_index": _train_idx,
		"total_questions": _train_questions.size(),
		"standings": sb_standings,
	}
	GameState.last_scoreboard = sb_data
	_on_scoreboard_received(sb_data)

	await _wait_min_and_speech(2.0, 2.5)
	if not is_inside_tree():
		return
	_train_idx += 1
	_push_next_training_question()

func _build_sorted_training_standings() -> Array:
	var roster := _build_training_roster(true)
	var avg_ms := 0
	if not _train_response_times.is_empty():
		var total := 0
		for t in _train_response_times:
			total += t
		avg_ms = total / _train_response_times.size()
	roster[0]["avg_response_ms"] = avg_ms
	for i in range(_train_bots.size()):
		var b: Dictionary = _train_bots[i]
		var cnt := maxi(int(b["resp_count"]), 1)
		roster[i + 1]["avg_response_ms"] = int(b["total_ms"]) / cnt
	roster.sort_custom(func(a, b):
		if int(a["score"]) != int(b["score"]):
			return int(a["score"]) > int(b["score"])
		return int(a["correct"]) > int(b["correct"])
	)
	for r_i in range(roster.size()):
		roster[r_i]["rank"] = r_i + 1
	return roster

func _end_training_session() -> void:
	var standings := _build_sorted_training_standings()
	var won := (not standings.is_empty() and String(standings[0].get("user_id", "")) == "local")
	var xp_earned := 35 + (_train_correct * 10) + (30 if won else 0)
	var coins_earned := 20 + (_train_correct * 8) + (35 if won else 0)
	GameState.award_offline_rewards(xp_earned, coins_earned, won, _train_correct, _train_wrong, _train_score)

	GameState.last_match_end = {
		"mode": GameState.current_mode,
		"is_training": true,
		"standings": standings,
		"xp_earned": xp_earned,
		"coins_earned": coins_earned,
	}
	SceneRouter.navigate_to("podium")
