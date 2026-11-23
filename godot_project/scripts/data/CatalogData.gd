class_name CatalogData
extends RefCounted

const CATALOG_PATH := "res://data/shop_catalog.json"

static var _cache: Dictionary = {}

static func clear_cache() -> void:
	_cache.clear()

static func get_catalog() -> Dictionary:
	if not _cache.is_empty():
		return _cache
	if not FileAccess.file_exists(CATALOG_PATH):
		push_error("Catalog file missing: %s" % CATALOG_PATH)
		return {}
	var text := FileAccess.get_file_as_string(CATALOG_PATH)
	var parsed = JSON.parse_string(text)
	if typeof(parsed) == TYPE_DICTIONARY:
		_cache = parsed
	return _cache

static func find_item(category: String, item_id: String) -> Dictionary:
	var cat := get_catalog()
	var items: Array = cat.get(category, [])
	for item in items:
		if item is Dictionary and item.get("id", "") == item_id:
			return item
	return {}

static func get_all_categories() -> Array[String]:
	return ["characters", "outfits", "hairs", "glasses", "hats", "animations", "effects"]
