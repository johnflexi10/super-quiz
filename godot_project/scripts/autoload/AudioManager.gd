extends Node

signal host_spoke(speaker: String, text: String, anim: String, duration: float)
signal host_speech_cleared()

const HOST_DISPLAY_NAME := "Léo • Apresentador"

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

func _ready() -> void:
	_bgm_player = AudioStreamPlayer.new()
	add_child(_bgm_player)
	for i in range(6):
		var p := AudioStreamPlayer.new()
		add_child(p)
		_sfx_players.append(p)
	_preload_sfx()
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

	var vid := _resolve_tts_voice()
	if vid.is_empty():
		return
	if interrupt:
		DisplayServer.tts_stop()
	var vol := int(clampf(SettingsManager.sfx_volume * 100.0, 25.0, 100.0))
	DisplayServer.tts_speak(clean_tts, vid, vol, 1.05, 1.12, 0, interrupt)

func stop_host_speech() -> void:
	if DisplayServer.get_name() != "headless":
		DisplayServer.tts_stop()
	emit_signal("host_speech_cleared")

func is_host_speaking() -> bool:
	if SettingsManager.muted or not SettingsManager.host_voice_enabled:
		return false
	if DisplayServer.get_name() == "headless":
		return false
	return DisplayServer.tts_is_speaking()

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
