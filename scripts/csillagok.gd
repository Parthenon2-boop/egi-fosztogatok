class_name Csillagok
extends Control
## Mozgó csillagmező három mélységben: a hajó jobbra száguld, a csillagok balra suhannak el.
## A gyorsabb, közeli csillagok csíkot húznak maguk után; néha egy fénycsík (üstökös) is átszáguld.
## Takarékos: a csillagok tömör tömbökben vannak (nincs képkockánkénti foglalás vagy szűrő-lambda),
## és ha a mező nem látszik, nem számol és nem rajzol.

const DB := 170
const RETEG_SEB := [0.006, 0.018, 0.05]
const RETEG_ALFA := [0.45, 0.7, 0.95]
const STRIA := Color(1, 1, 1, 0.9)
const STRIA_VEG := Color(0.3, 0.85, 1, 0.0)

var sebesseg := 1.0
var _x := PackedFloat32Array()
var _y := PackedFloat32Array()
var _reteg := PackedByteArray()
var _feny := PackedFloat32Array()
var _arny := PackedFloat32Array()     # színárnyalat (0–1), egyben a villogás fázisa
var _csik: Array = []      # [x, y, hossz, sebesség]
var _t := 0.0
var _rnd := RandomNumberGenerator.new()
var _pts := PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
var _cols := PackedColorArray([STRIA, STRIA_VEG, STRIA_VEG])


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rnd.seed = 4242
	_x.resize(DB)
	_y.resize(DB)
	_feny.resize(DB)
	_arny.resize(DB)
	_reteg.resize(DB)
	for i in DB:
		_x[i] = _rnd.randf()
		_y[i] = _rnd.randf()
		_reteg[i] = _rnd.randi_range(0, 2)
		_feny[i] = _rnd.randf_range(0.35, 1.0)
		_arny[i] = _rnd.randf()


func _process(d: float) -> void:
	if not is_visible_in_tree():
		return
	_t += d
	var sb: Array = RETEG_SEB
	for i in DB:
		var x: float = _x[i] - d * sebesseg * sb[_reteg[i]]
		if x < -0.02:
			x += 1.04
			_y[i] = _rnd.randf()
		_x[i] = x
	# a kiért fénycsíkok eltávolítása helyben (hátulról, cserés törléssel)
	var n := _csik.size()
	var i := n - 1
	while i >= 0:
		var s: Array = _csik[i]
		s[0] -= d * s[3]
		if s[0] + s[2] <= -0.1:
			_csik[i] = _csik[n - 1]
			n -= 1
		i -= 1
	if n < _csik.size():
		_csik.resize(n)
	if _rnd.randf() < d * 0.25 * sebesseg:
		_csik.append([1.1, _rnd.randf_range(0.05, 0.95), _rnd.randf_range(0.08, 0.2), _rnd.randf_range(0.9, 1.6)])
	queue_redraw()


func _draw() -> void:
	var w := size.x
	var h := size.y
	var alfa: Array = RETEG_ALFA
	var hossz := 18.0 * sebesseg
	for i in DB:
		var p := Vector2(_x[i] * w, _y[i] * h)
		var reteg: int = _reteg[i]
		var c4: float = _arny[i]
		var villog: float = 0.75 + 0.25 * sin(_t * (1.5 + c4 * 3.0) + c4 * 20.0)
		var szin := Color(0.75 + 0.25 * c4, 0.85, 1.0, _feny[i] * villog * alfa[reteg])
		if reteg == 2:
			draw_line(p, p + Vector2(hossz, 0), Color(szin, szin.a * 0.35), 1.6, true)
			draw_circle(p, 1.5, szin)
		else:
			draw_circle(p, 0.8 + reteg * 0.5, szin)
	for s in _csik:
		var a := Vector2(s[0] * w, s[1] * h)
		var b := a + Vector2(s[2] * w, 0)
		_pts[0] = a
		_pts[1] = b + Vector2(0, -1.2)
		_pts[2] = b + Vector2(0, 1.2)
		draw_polygon(_pts, _cols)
		draw_circle(a, 1.8, STRIA)
