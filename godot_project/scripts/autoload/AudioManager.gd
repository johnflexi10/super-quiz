extends Node

signal host_spoke(speaker: String, text: String, anim: String, duration: float)
signal host_speech_cleared()

const HOST_DISPLAY_NAME := "Léo • Apresentador"
const HOST_TTS_RATE := 1.12

const BGM_PATHS := {
	"menu": "res://assets/audio/bgm/bgm_menu.wav",
	"stage": "res://assets/audio/bgm/bgm_stage.wav",
	"blitz": "res://assets/audio/bgm/bgm_blitz.wav",
	"podium": "res://assets/audio/bgm/bgm_podium.wav",
}

const SFX_PATHS := {
	"ui_click": "res://assets/audio/sfx/sfx_click.wav",
	"intro": "res://assets/audio/sfx/sfx_intro.wav",
	"round_start": "res://assets/audio/sfx/sfx_round_start.wav",
	"tick": "res://assets/audio/sfx/sfx_tick.wav",
	"answer_lock": "res://assets/audio/sfx/sfx_answer_lock.wav",
	"correct": "res://assets/audio/sfx/sfx_correct.wav",
	"wrong": "res://assets/audio/sfx/sfx_wrong.wav",
	"victory": "res://assets/audio/sfx/sfx_victory.wav",
	"lifeline": "res://assets/audio/sfx/sfx_lifeline.wav",
	"surprise": "res://assets/audio/sfx/sfx_surprise.wav",
	"applause": "res://assets/audio/sfx/sfx_applause.wav",
	"crowd_aww": "res://assets/audio/sfx/sfx_crowd_aww.wav",
}

var _bgm_player: AudioStreamPlayer
var _sfx_players: Array[AudioStreamPlayer] = []
var _current_bgm: String = ""
var _bgm_delay_token: int = 0
var _sfx_cache: Dictionary = {}
var _tts_voice_id: String = ""
var _tts_checked: bool = false
var _tts_utterance_seq: int = 0
var _tts_active_id: int = 0
var _tts_callbacks_registered: bool = false
var _tts_started_callback_seen: bool = false
var _tts_utterance_finished: bool = true
var _tts_est_end_ms: int = 0
var _tts_hard_end_ms: int = 0
var _tts_grace_until_ms: int = 0

func _ready() -> void:
	_bgm_player = AudioStreamPlayer.new()
	add_child(_bgm_player)
	for i in range(6):
		var p := AudioStreamPlayer.new()
		add_child(p)
		_sfx_players.append(p)
	_preload_sfx()
	_ensure_tts_callbacks()
	SettingsManager.audio_changed.connect(_apply_volumes)
	_apply_volumes()

func _preload_sfx() -> void:
	for k in SFX_PATHS.keys():
		var path: String = SFX_PATHS[k]
		if not path.is_empty() and ResourceLoader.exists(path):
			var loaded := load(path) as AudioStream
			if loaded != null:
				_sfx_cache[k] = loaded

func _exit_tree() -> void:
	_sfx_cache.clear()
	UIThemeHelper.clear_caches()
	CatalogData.clear_cache()
	QuestionBank.clear_cache()
	if _bgm_player != null:
		_bgm_player.stream = null
	for p in _sfx_players:
		p.stream = null

func _apply_volumes() -> void:
	if SettingsManager.muted:
		_bgm_player.volume_db = -80.0
		for p in _sfx_players:
			p.volume_db = -80.0
		if DisplayServer.get_name() != "headless":
			DisplayServer.tts_stop()
	else:
		_bgm_player.volume_db = linear_to_db(maxf(SettingsManager.bgm_volume, 0.0001))
		for p in _sfx_players:
			p.volume_db = linear_to_db(maxf(SettingsManager.sfx_volume, 0.0001))
		if not SettingsManager.host_voice_enabled and DisplayServer.get_name() != "headless":
			DisplayServer.tts_stop()

func play_bgm(track_key: String) -> void:
	_bgm_delay_token += 1
	if _current_bgm == track_key and _bgm_player.playing:
		return
	var path: String = BGM_PATHS.get(track_key, "")
	if path.is_empty() or not ResourceLoader.exists(path):
		return
	var stream := load(path) as AudioStream
	if stream == null:
		return
	if stream is AudioStreamWAV:
		(stream as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD
	_current_bgm = track_key
	_bgm_player.stream = stream
	_apply_volumes()
	_bgm_player.play()

func play_bgm_after_intro(track_key: String, delay_sec: float = 1.15) -> void:
	_bgm_delay_token += 1
	var tok := _bgm_delay_token
	await get_tree().create_timer(maxf(delay_sec, 0.1)).timeout
	if is_inside_tree() and tok == _bgm_delay_token:
		play_bgm(track_key)

func stop_bgm() -> void:
	_bgm_delay_token += 1
	_current_bgm = ""
	_bgm_player.stop()

func play_sfx(sfx_key: String) -> void:
	var path: String = SFX_PATHS.get(sfx_key, "")
	if path.is_empty() or not ResourceLoader.exists(path):
		return
	if not _sfx_cache.has(sfx_key):
		var loaded := load(path) as AudioStream
		if loaded == null:
			return
		_sfx_cache[sfx_key] = loaded
	var stream: AudioStream = _sfx_cache[sfx_key]
	for p in _sfx_players:
		if not p.playing:
			p.stream = stream
			_apply_volumes()
			p.play()
			return
	_sfx_players[0].stream = stream
	_apply_volumes()
	_sfx_players[0].play()

func _ensure_tts_callbacks() -> void:
	if _tts_callbacks_registered or DisplayServer.get_name() == "headless":
		return
	_tts_callbacks_registered = true
	DisplayServer.tts_set_utterance_callback(DisplayServer.TTS_UTTERANCE_STARTED, _on_tts_started)
	DisplayServer.tts_set_utterance_callback(DisplayServer.TTS_UTTERANCE_ENDED, _on_tts_ended)
	DisplayServer.tts_set_utterance_callback(DisplayServer.TTS_UTTERANCE_CANCELED, _on_tts_canceled)

func _on_tts_started(utterance_id: int) -> void:
	if utterance_id == _tts_active_id:
		_tts_started_callback_seen = true
		_tts_utterance_finished = false

func _on_tts_ended(utterance_id: int) -> void:
	if utterance_id == _tts_active_id:
		_tts_active_id = 0
		_tts_utterance_finished = true
		_tts_grace_until_ms = Time.get_ticks_msec() + 550

func _on_tts_canceled(utterance_id: int) -> void:
	if utterance_id == _tts_active_id:
		_tts_active_id = 0
		_tts_utterance_finished = true
		_tts_grace_until_ms = 0

func estimate_tts_duration_sec(text: String, rate: float = HOST_TTS_RATE) -> float:
	var punct_count := 0
	for i in range(text.length()):
		var ch := text[i]
		if ch in ["!", ".", "?", ",", ";", ":", "—"]:
			punct_count += 1
	var speed_scale := 1.12 / maxf(rate, 0.5)
	return (0.75 + float(text.length()) * 0.085 + float(punct_count) * 0.26) * speed_scale

func speak_host(bubble_text: String, tts_text: String = "", anim: String = "Celebrate", duration: float = 4.2, interrupt: bool = true) -> void:
	var clean_bubble := bubble_text.strip_edges()
	var clean_tts := (tts_text if not tts_text.strip_edges().is_empty() else clean_bubble).strip_edges()
	if clean_bubble.is_empty():
		return

	emit_signal("host_spoke", HOST_DISPLAY_NAME, clean_bubble, anim, duration)

	if SettingsManager.muted or not SettingsManager.host_voice_enabled:
		return
	if DisplayServer.get_name() == "headless":
		return

	_ensure_tts_callbacks()
	var vid := _resolve_tts_voice()
	if vid.is_empty():
		return

	_tts_utterance_seq += 1
	var uid := _tts_utterance_seq
	var est_sec := estimate_tts_duration_sec(clean_tts, HOST_TTS_RATE)
	var now := Time.get_ticks_msec()
	_tts_active_id = uid
	_tts_started_callback_seen = false
	_tts_utterance_finished = false
	_tts_grace_until_ms = 0
	_tts_est_end_ms = now + int(est_sec * 1000.0)
	_tts_hard_end_ms = now + int((est_sec + 4.5) * 1000.0)

	if interrupt:
		DisplayServer.tts_stop()
	var vol := int(clampf(SettingsManager.sfx_volume * 100.0, 25.0, 100.0))
	DisplayServer.tts_speak(clean_tts, vid, vol, 1.05, HOST_TTS_RATE, uid, interrupt)

func stop_host_speech() -> void:
	_tts_active_id = 0
	_tts_started_callback_seen = false
	_tts_utterance_finished = true
	_tts_est_end_ms = 0
	_tts_hard_end_ms = 0
	_tts_grace_until_ms = 0
	if DisplayServer.get_name() != "headless":
		DisplayServer.tts_stop()
	emit_signal("host_speech_cleared")

func is_host_speaking() -> bool:
	if SettingsManager.muted or not SettingsManager.host_voice_enabled:
		return false
	if DisplayServer.get_name() == "headless":
		return false
	var now := Time.get_ticks_msec()
	if _tts_utterance_finished:
		return (now < _tts_grace_until_ms) or DisplayServer.tts_is_speaking()
	if now >= _tts_hard_end_ms:
		_tts_active_id = 0
		_tts_utterance_finished = true
		return false
	if now < _tts_est_end_ms:
		return true
	if DisplayServer.tts_is_speaking():
		return true
	if _tts_active_id != 0 and _tts_started_callback_seen:
		return true
	return false

func _resolve_tts_voice() -> String:
	if _tts_checked:
		return _tts_voice_id
	_tts_checked = true
	if DisplayServer.get_name() == "headless":
		return ""
	var voices := DisplayServer.tts_get_voices()
	if voices.is_empty():
		return ""

	var fallback_pt := ""
	for v in voices:
		var lang := String(v.get("language", "")).to_lower().replace("_", "-")
		var vid := String(v.get("id", ""))
		if vid.is_empty():
			continue
		if lang == "pt-br" or lang.begins_with("pt-br"):
			_tts_voice_id = vid
			return _tts_voice_id
		if fallback_pt.is_empty() and lang.begins_with("pt"):
			fallback_pt = vid

	if not fallback_pt.is_empty():
		_tts_voice_id = fallback_pt
		return _tts_voice_id

	var pt_ids := DisplayServer.tts_get_voices_for_language("pt")
	if not pt_ids.is_empty():
		_tts_voice_id = pt_ids[0]
		return _tts_voice_id

	_tts_voice_id = String(voices[0].get("id", ""))
	return _tts_voice_id
