class_name Csillagok
extends Control
## Mozgó csillagmező három mélységben: a hajó jobbra száguld, a csillagok balra suhannak el.
## A gyorsabb, közeli csillagok csíkot húznak maguk után; néha egy fénycsík (üstökös) is átszáguld.

var sebesseg := 1.0
var _cs: Array = []        # [x, y, réteg, fényesség, színárnyalat]
var _csik: Array = []      # [x, y, hossz, sebesség]
var _t := 0.0
var _rnd := RandomNumberGenerator.new()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rnd.seed = 4242
	for i in 170:
		_cs.append([_rnd.randf(), _rnd.randf(), _rnd.randi_range(0, 2), _rnd.randf_range(0.35, 1.0), _rnd.randf()])


func _process(d: float) -> void:
	_t += d
	for c in _cs:
		c[0] -= d * sebesseg * [0.006, 0.018, 0.05][c[2]]
		if c[0] < -0.02:
			c[0] += 1.04
			c[1] = _rnd.randf()
	for s in _csik:
		s[0] -= d * s[3]
	_csik = _csik.filter(func(s): return s[0] + s[2] > -0.1)
	if _rnd.randf() < d * 0.25 * sebesseg:
		_csik.append([1.1, _rnd.randf_range(0.05, 0.95), _rnd.randf_range(0.08, 0.2), _rnd.randf_range(0.9, 1.6)])
	queue_redraw()


func _draw() -> void:
	var w := size.x
	var h := size.y
	for c in _cs:
		var p := Vector2(c[0] * w, c[1] * h)
		var reteg: int = c[2]
		var villog: float = 0.75 + 0.25 * sin(_t * (1.5 + c[4] * 3.0) + c[4] * 20.0)
		var szin := Color(0.75 + 0.25 * c[4], 0.85, 1.0, c[3] * villog * [0.45, 0.7, 0.95][reteg])
		if reteg == 2:
			var hossz := 18.0 * sebesseg
			draw_line(p, p + Vector2(hossz, 0), Color(szin, szin.a * 0.35), 1.6, true)
			draw_circle(p, 1.5, szin)
		else:
			draw_circle(p, 0.8 + reteg * 0.5, szin)
	for s in _csik:
		var a := Vector2(s[0] * w, s[1] * h)
		var b := a + Vector2(s[2] * w, 0)
		var pts := PackedVector2Array([a, b + Vector2(0, -1.2), b + Vector2(0, 1.2)])
		draw_polygon(pts, PackedColorArray([Color(1, 1, 1, 0.9), Color(0.3, 0.85, 1, 0.0), Color(0.3, 0.85, 1, 0.0)]))
		draw_circle(a, 1.8, Color(1, 1, 1, 0.9))
