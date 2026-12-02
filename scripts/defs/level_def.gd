class_name LevelDef extends RefCounted

class ThermalDef extends RefCounted:
	var x: float
	var sigma: float
	var lift: float
	var top: float
	var bottom: float


class GustDef extends RefCounted:
	var t0: float
	var dur: float
	var u: float
	var v: float


class WindDef extends RefCounted:
	var base: Vector2 = Vector2.ZERO
	var shear: Array[Vector2] = []
	var thermals: Array[ThermalDef] = []
	var gusts: Array[GustDef] = []


var id: String = ""
var word: String = ""
var origin: Vector2 = Vector2.ZERO
var glyph_unit: float = 0.0
var reveal: float = 0.0
var window: float = 0.0
var seed_value: int = 0
var start: Vector2 = Vector2.ZERO
var start_heading_deg: float = 0.0
var lens_full: bool = false
var lens_seconds: float = 0.0
var sky: String = "sky_noon"
var wind: WindDef = WindDef.new()
var stars: PackedFloat32Array = PackedFloat32Array()
var first_order: bool = false


func end_time() -> float:
	return reveal + window


func level_number() -> String:
	var parts := id.split("_")
	if parts.size() >= 2 and parts[1].length() == 2 and parts[1].is_valid_int():
		return parts[1]
	return "00"
