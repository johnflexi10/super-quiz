extends Node

signal graphics_changed(quality: int)
signal audio_changed()

const SETTINGS_PATH := "user://super_quiz_settings.cfg"

enum GraphicsQuality { LOW = 0, MEDIUM = 1, HIGH = 2 }

var bgm_volume: float = 0.75
var sfx_volume: float = 0.90
var muted: bool = false
var host_voice_enabled: bool = true
var graphics_quality: int = GraphicsQuality.HIGH
var target_fps: int = 60
var server_host: String = "super-quiz-58gk.onrender.com"
var server_port: int = 443
var server_use_ssl: bool = true
var server_key: String = "superquiz_client_key"

func _ready() -> void:
	# Default lower graphics preset on mobile if not yet configured
	if OS.has_feature("mobile"):
		graphics_quality = GraphicsQuality.MEDIUM
	load_settings()
	apply_settings()

func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) != OK:
		return
	bgm_volume = float(cfg.get_value("audio", "bgm_volume", bgm_volume))
	sfx_volume = float(cfg.get_value("audio", "sfx_volume", sfx_volume))
	muted = bool(cfg.get_value("audio", "muted", muted))
	host_voice_enabled = bool(cfg.get_value("audio", "host_voice_enabled", host_voice_enabled))
	graphics_quality = int(cfg.get_value("video", "graphics_quality", graphics_quality))
	target_fps = int(cfg.get_value("video", "target_fps", target_fps))
	server_host = String(cfg.get_value("network", "server_host", server_host))
	server_port = int(cfg.get_value("network", "server_port", server_port))
	server_use_ssl = bool(cfg.get_value("network", "server_use_ssl", server_use_ssl))
	# Auto-migrate old local dev defaults to the live cloud server
	if server_host == "127.0.0.1" or server_host == "localhost" or server_host.is_empty():
		server_host = "super-quiz-58gk.onrender.com"
		server_port = 443
		server_use_ssl = true

func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "bgm_volume", bgm_volume)
	cfg.set_value("audio", "sfx_volume", sfx_volume)
	cfg.set_value("audio", "muted", muted)
	cfg.set_value("audio", "host_voice_enabled", host_voice_enabled)
	cfg.set_value("video", "graphics_quality", graphics_quality)
	cfg.set_value("video", "target_fps", target_fps)
	cfg.set_value("network", "server_host", server_host)
	cfg.set_value("network", "server_port", server_port)
	cfg.set_value("network", "server_use_ssl", server_use_ssl)
	cfg.save(SETTINGS_PATH)

func apply_settings() -> void:
	Engine.max_fps = target_fps if target_fps in [30, 60] else 60
	var vp := get_viewport()
	if vp != null:
		match graphics_quality:
			GraphicsQuality.LOW:
				vp.msaa_3d = Viewport.MSAA_DISABLED
				vp.scaling_3d_scale = 0.75
			GraphicsQuality.MEDIUM:
				vp.msaa_3d = Viewport.MSAA_2X
				vp.scaling_3d_scale = 0.90
			_:
				vp.msaa_3d = Viewport.MSAA_4X
				vp.scaling_3d_scale = 1.0
	emit_signal("graphics_changed", graphics_quality)
	emit_signal("audio_changed")
	save_settings()

func get_http_base_url() -> String:
	var scheme := "https" if server_use_ssl else "http"
	if (server_use_ssl and server_port == 443) or (not server_use_ssl and server_port == 80):
		return "%s://%s" % [scheme, server_host]
	return "%s://%s:%d" % [scheme, server_host, server_port]

func get_ws_base_url() -> String:
	var scheme := "wss" if server_use_ssl else "ws"
	if (server_use_ssl and server_port == 443) or (not server_use_ssl and server_port == 80):
		return "%s://%s" % [scheme, server_host]
	return "%s://%s:%d" % [scheme, server_host, server_port]
