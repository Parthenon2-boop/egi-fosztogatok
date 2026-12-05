class_name Hajo
extends Control
## A teherhajó oldalnézetben, metszetként: jobbra az orr a híddal, balra a hajtóművek.
## Egyetlen fémtest, benne a modulok kivilágított belseje; a kalózok bent vagy kint, a hajó tetején állnak.
## Egy pillanatképből rajzol (Szabaly.pillanat), hogy az animáció közben a régi állapot látsszon.

var s: Dictionary = {}             # pillanatkép: poz, zsak, vonat, robot
var karok: Array = []              # játékosonként a karakter
var kiemel := []                   # [[k, f]] – kiemelt helyek (lehetőségek)
var aktiv := -1                    # akinek a lapja éppen jön
var _t := 0.0
var _szikrak: Array = []           # hajtómű-szikrák: [x, y, vx, vy, élet]
var _rnd := RandomNumberGenerator.new()

const TEST_F := Color("4a5d86")    # a fémtest felső, megvilágított színe
const TEST_A := Color("161d33")    # és az alsó, árnyékos
const BELSO_F := Color("1d2a4d")
const BELSO_A := Color("0b1124")


func _process(d: float) -> void:
	_t += d
	if not s.is_empty():
		var tr := _test()
		for i in 2:
			if _rnd.randf() < 0.7:
				var y := tr.position.y + tr.size.y * (0.32 if i == 0 else 0.68) + _rnd.randf_range(-6, 6)
				_szikrak.append([tr.position.x - 34, y, -_rnd.randf_range(160, 320), _rnd.randf_range(-14, 14), _rnd.randf_range(0.25, 0.6)])
	# léptetés és a kihunyt szikrák eltávolítása helyben (cserés törlés, nincs új tömb képkockánként)
	var n := _szikrak.size()
	var i := n - 1
	while i >= 0:
		var p: Array = _szikrak[i]
		p[0] += p[2] * d
		p[1] += p[3] * d
		p[4] -= d
		if p[4] <= 0.0:
			_szikrak[i] = _szikrak[n - 1]
			n -= 1
		i -= 1
	if n < _szikrak.size():
		_szikrak.resize(n)
	if is_visible_in_tree():
		queue_redraw()


func modul_rect(k: int) -> Rect2:
	var n: int = s["vonat"].size()
	var w := (size.x - 160) / n
	var x := size.x - 86 - (k + 1) * w
	return Rect2(x + 8, size.y * 0.3 + 10, w - 16, size.y * 0.62 - 18)


func burok_y() -> float:
	return size.y * 0.3 - 4


## a teljes fémtest téglalapja (orr és hajtómű nélkül)
func _test() -> Rect2:
	var n: int = s["vonat"].size()
	var hatso := modul_rect(n - 1)
	var hid := modul_rect(0)
	return Rect2(hatso.position.x - 14, burok_y(), hid.end.x - hatso.position.x + 14, hid.end.y + 10 - burok_y())


## függőleges színátmenetes sokszög
func _sokszog(pts: PackedVector2Array, fent: Color, lent: Color, y0: float, y1: float) -> void:
	var cs := PackedColorArray()
	for p in pts:
		cs.append(fent.lerp(lent, clampf((p.y - y0) / maxf(y1 - y0, 1.0), 0.0, 1.0)))
	draw_polygon(pts, cs)


func _lekerekitett(r: Rect2, rad: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var sarkok := [[r.end - Vector2(rad, rad), 0.0], [Vector2(r.position.x + rad, r.end.y - rad), PI * 0.5],
		[r.position + Vector2(rad, rad), PI], [Vector2(r.end.x - rad, r.position.y + rad), PI * 1.5]]
	for sk in sarkok:
		for i in 7:
			pts.append(sk[0] + Vector2.from_angle(sk[1] + i * PI * 0.5 / 6.0) * rad)
	return pts


func _draw() -> void:
	if s.is_empty():
		return
	Rajz.betuk()
	var n: int = s["vonat"].size()
	var tr := _test()
	var lebeg := sin(_t * 1.3) * 2.0
	draw_set_transform(Vector2(0, lebeg))
	_hajtomu(tr)
	# a fémtest: hátul lekerekített, elöl hegyes orr
	var orr_x := size.x - 4.0
	var test := PackedVector2Array([Vector2(tr.position.x + 18, tr.position.y)])
	# az orr íve: felül hosszan lejt, a csúcs lent, a közép alatt
	for i in 13:
		var u := i / 12.0
		var x := lerpf(tr.end.x - 10, orr_x, u)
		var y := tr.position.y + (tr.size.y * 0.62) * pow(u, 1.8)
		test.append(Vector2(x, y))
	test.append_array(PackedVector2Array([Vector2(orr_x - 30, tr.end.y - 6), Vector2(tr.end.x - 10, tr.end.y),
		Vector2(tr.position.x + 18, tr.end.y), Vector2(tr.position.x, tr.end.y - 18), Vector2(tr.position.x, tr.position.y + 18)]))
	var arnyek := PackedVector2Array()
	for p in test:
		arnyek.append(p + Vector2(6, 10))
	draw_colored_polygon(arnyek, Color(0, 0, 0, 0.35))
	_sokszog(test, TEST_F, TEST_A, tr.position.y, tr.end.y)
	# felső fényél és szegecsek
	draw_line(Vector2(tr.position.x + 18, tr.position.y + 1), Vector2(tr.end.x - 70, tr.position.y + 1), Color(1, 1, 1, 0.35), 2.0, true)
	var x := tr.position.x + 30
	while x < tr.end.x - 80:
		draw_circle(Vector2(x, tr.position.y + 6), 1.4, Color(1, 1, 1, 0.18))
		x += 22
	# alsó sáv: navigációs fények
	for k in n:
		var r := modul_rect(k)
		var vil := 0.5 + 0.5 * sin(_t * 3.0 + k * 1.3)
		draw_circle(Vector2(r.get_center().x, tr.end.y - 5), 2.5, Color(Rajz.NEON_K, 0.35 + 0.5 * vil))
	# a híd üvegkabinja az orrban
	var hid := modul_rect(0)
	var kabin := PackedVector2Array([Vector2(hid.end.x + 6, tr.position.y + 12), Vector2(hid.end.x + 34, tr.position.y + 20),
		Vector2(orr_x - 26, tr.position.y + tr.size.y * 0.5), Vector2(hid.end.x + 6, tr.position.y + tr.size.y * 0.5)])
	draw_polygon(kabin, PackedColorArray([Color(0.55, 0.95, 1, 0.75), Color(0.35, 0.8, 1, 0.55), Color(0.1, 0.4, 0.8, 0.35), Color(0.1, 0.35, 0.7, 0.45)]))
	draw_line(kabin[0], kabin[1], Color(1, 1, 1, 0.7), 1.5, true)
	# antenna a hídon, parabola a 2. modulon
	var ant := Vector2(hid.position.x + hid.size.x * 0.7, tr.position.y)
	draw_line(ant, ant + Vector2(0, -22), Color("8c97b5"), 2.0, true)
	draw_circle(ant + Vector2(0, -23), 3, Color(Rajz.PIROS, 0.5 + 0.5 * sin(_t * 4.0)))
	if n > 2:
		var pr := modul_rect(2)
		var pk := Vector2(pr.position.x + pr.size.x * 0.3, tr.position.y - 2)
		draw_arc(pk + Vector2(0, -4), 10, PI * 1.05, PI * 1.95, 12, Color("a9b4d0"), 3.0, true)
		draw_line(pk, pk + Vector2(0, -6), Color("8c97b5"), 2.0)
	# a modulok kivilágított belseje
	for k in n:
		var r := modul_rect(k)
		var bel := _lekerekitett(r, 10)
		_sokszog(bel, BELSO_F, BELSO_A, r.position.y, r.end.y)
		# padló
		draw_rect(Rect2(r.position.x + 4, r.end.y - 16, r.size.x - 8, 12), Color("27365e"))
		draw_line(Vector2(r.position.x + 4, r.end.y - 16), Vector2(r.end.x - 4, r.end.y - 16), Color(Rajz.NEON_K, 0.35), 1.5)
		# hátfal-rácsozat
		for g in range(1, 5):
			var gx := r.position.x + r.size.x * g / 5.0
			draw_line(Vector2(gx, r.position.y + 8), Vector2(gx, r.end.y - 18), Color(1, 1, 1, 0.035), 2.0)
		# mennyezeti lámpa fénykúppal
		var lk := Vector2(r.get_center().x, r.position.y + 4)
		var fen := 0.6 + 0.12 * sin(_t * 2.0 + k)
		draw_polygon(PackedVector2Array([lk + Vector2(-16, 0), lk + Vector2(16, 0), lk + Vector2(r.size.x * 0.42, r.size.y - 22), lk + Vector2(-r.size.x * 0.42, r.size.y - 22)]),
			PackedColorArray([Color(0.5, 0.9, 1, 0.13 * fen), Color(0.5, 0.9, 1, 0.13 * fen), Color(0.5, 0.9, 1, 0.0), Color(0.5, 0.9, 1, 0.0)]))
		draw_rect(Rect2(lk + Vector2(-16, -1), Vector2(32, 4)), Color(0.75, 0.97, 1, 0.85))
		# keret
		var kr := StyleBoxFlat.new()
		kr.draw_center = false
		kr.border_color = Color(Rajz.NEON_K, 0.25) if k > 0 else Color(Rajz.ARANY, 0.35)
		kr.set_border_width_all(2)
		kr.set_corner_radius_all(10)
		draw_style_box(kr, r)
		# felirat a padlón
		var cim := Nyelv.t("hid") if k == 0 else str(k)
		Rajz.szoveg(self, Vector2(r.position.x, r.end.y - 5), cim, 11, Color(1, 1, 1, 0.45), r.size.x, HORIZONTAL_ALIGNMENT_CENTER, Rajz.vastag_betu)
		# kiemelés
		for h in kiemel:
			if int(h[0]) == k:
				var hr := r if not bool(h[1]) else Rect2(r.position.x, burok_y() - 52, r.size.x, 54)
				Rajz.neon(self, hr, Color(Rajz.ARANY, 0.6 + 0.4 * sin(_t * 6.0)), 2, 10)
		# zsákmány bent (a padlón) és kint (a hajó tetején)
		_zsakmany(s["vonat"][k][0], Vector2(r.position.x + 12, r.end.y - 26), r.size.x - 24)
		_zsakmany(s["vonat"][k][1], Vector2(r.position.x + 12, burok_y() - 9), r.size.x - 24)
	_robot()
	_kalozok()
	draw_set_transform(Vector2.ZERO)


func _hajtomu(tr: Rect2) -> void:
	var lang := 1.0 + 0.12 * sin(_t * 23.0) + 0.08 * sin(_t * 37.0)
	for i in 2:
		var cy := tr.position.y + tr.size.y * (0.32 if i == 0 else 0.68)
		var x0 := tr.position.x + 2
		# fúvóka
		_sokszog(PackedVector2Array([Vector2(x0, cy - 22), Vector2(x0 - 30, cy - 15), Vector2(x0 - 30, cy + 15), Vector2(x0, cy + 22)]),
			Color("6b7ba3"), Color("232c48"), cy - 22, cy + 22)
		draw_rect(Rect2(x0 - 33, cy - 15, 4, 30), Color("9fb0d6"))
		# láng: külső kék, belső fehér
		for r in 3:
			var hossz: float = [120.0, 80.0, 44.0][r] * lang
			var vast: float = [16.0, 11.0, 6.0][r]
			var sz: Color = [Color(0.2, 0.55, 1, 0.35), Color(0.35, 0.85, 1, 0.6), Color(0.9, 0.98, 1, 0.95)][r]
			draw_polygon(PackedVector2Array([Vector2(x0 - 33, cy - vast), Vector2(x0 - 33 - hossz, cy), Vector2(x0 - 33, cy + vast)]),
				PackedColorArray([sz, Color(sz, 0.0), sz]))
	for p in _szikrak:
		draw_circle(Vector2(p[0], p[1]), 1.6, Color(0.6, 0.9, 1, clampf(p[4] * 2.0, 0, 1)))


func _robot() -> void:
	var rr := modul_rect(int(s["robot"]))
	var lb := sin(_t * 2.6) * 3.0
	var rk := Vector2(rr.end.x - 30, rr.position.y + rr.size.y * 0.47 + lb)
	# árnyék a padlón
	draw_set_transform(Vector2(rk.x, rr.end.y - 18 + sin(_t * 1.3) * 2.0), 0, Vector2(1, 0.3))
	draw_circle(Vector2.ZERO, 14 - lb, Color(0, 0, 0, 0.4))
	draw_set_transform(Vector2(0, sin(_t * 1.3) * 2.0))
	# test és fej
	var testr := Rect2(rk - Vector2(14, 4), Vector2(28, 22))
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("8e9aba")
	sb.set_corner_radius_all(7)
	sb.border_color = Color("c8d2ea")
	sb.border_width_top = 2
	draw_style_box(sb, testr)
	var fej := StyleBoxFlat.new()
	fej.bg_color = Color("a7b3d1")
	fej.set_corner_radius_all(9)
	draw_style_box(fej, Rect2(rk - Vector2(13, 26), Vector2(26, 20)))
	draw_rect(Rect2(rk - Vector2(10, 21), Vector2(20, 9)), Color("1a1f33"))
	# vörös pásztázó szem
	var szem := rk + Vector2(-6 + 12 * (0.5 + 0.5 * sin(_t * 2.2)), -16.5)
	for g in 3:
		draw_circle(szem, 6 - g * 2, Color(1, 0.15, 0.15, [0.15, 0.35, 1.0][g]))
	draw_line(rk + Vector2(0, -26), rk + Vector2(0, -34), Color("8c97b5"), 2.0)
	draw_circle(rk + Vector2(0, -35), 3, Color(1, 0.2, 0.2, 0.6 + 0.4 * sin(_t * 5.0)))
	# hajtósugár alatta
	draw_polygon(PackedVector2Array([rk + Vector2(-8, 18), rk + Vector2(8, 18), rk + Vector2(0, 30 + lb)]),
		PackedColorArray([Color(0.4, 0.85, 1, 0.6), Color(0.4, 0.85, 1, 0.6), Color(0.4, 0.85, 1, 0.0)]))


func _kalozok() -> void:
	var hol := {}
	for i in s["poz"].size():
		var key := "%d_%s" % [int(s["poz"][i][0]), str(s["poz"][i][1])]
		if not hol.has(key):
			hol[key] = []
		hol[key].append(i)
	for key in hol:
		var lista: Array = hol[key]
		var k := int(str(key).split("_")[0])
		var kint := str(key).split("_")[1] == "true"
		var r := modul_rect(k)
		var y := burok_y() - 22 if kint else r.position.y + r.size.y * 0.45
		var lep := minf(38.0, (r.size.x - 56) / maxf(lista.size(), 1))
		for x in lista.size():
			var i: int = lista[x]
			var kp := Vector2(r.position.x + 26 + x * lep, y + sin(_t * 2.0 + i) * 1.5)
			# árnyék a talpánál
			draw_set_transform(Vector2(kp.x, (burok_y() if kint else r.end.y - 16) + sin(_t * 1.3) * 2.0), 0, Vector2(1, 0.28))
			draw_circle(Vector2.ZERO, 15, Color(0, 0, 0, 0.4))
			draw_set_transform(Vector2(0, sin(_t * 1.3) * 2.0))
			var sz := Rajz.szin(i)
			if i == aktiv:
				for g in 3:
					draw_circle(kp, 30 - g * 4 + 2 * sin(_t * 8.0), Color(sz, 0.12 + g * 0.08))
				draw_arc(kp, 23, _t * 3.0, _t * 3.0 + PI * 1.4, 24, Color(Rajz.ARANY, 0.9), 2.5, true)
			else:
				draw_circle(kp, 22, Color(sz, 0.15))
			var kar: int = int(karok[i]) if i < karok.size() else -1
			Rajz.jelolo(self, kp, 17, i, false, kar)


func _zsakmany(db: Array, bal: Vector2, szel: float) -> void:
	var x := 0.0
	var lep := 16.0
	var osszes := int(db[0]) + int(db[1]) + int(db[2]) + int(db[3])
	if osszes * lep > szel:
		lep = szel / osszes
	for i in int(db[2]):
		draw_circle(bal + Vector2(x + 9, 0), 13, Color(1, 0.8, 0.3, 0.15))
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color("ffc94a")
		sb.set_corner_radius_all(3)
		draw_style_box(sb, Rect2(bal + Vector2(x, -8), Vector2(18, 16)))
		draw_circle(bal + Vector2(x + 9, 0), 4, Color("7a5a10"))
		x += lep + 4
	for i in int(db[1]):
		draw_circle(bal + Vector2(x + 5, 0), 10, Color(0.36, 1, 0.6, 0.15))
		draw_rect(Rect2(bal + Vector2(x, -9), Vector2(10, 18)), Color("5dff9a"))
		draw_rect(Rect2(bal + Vector2(x + 3, -12), Vector2(4, 3)), Color("5dff9a"))
		draw_rect(Rect2(bal + Vector2(x + 2, -6), Vector2(2, 12)), Color(1, 1, 1, 0.45))
		x += lep
	for i in int(db[0]):
		var c := bal + Vector2(x + 6, 0)
		draw_circle(c, 10, Color(0.76, 0.55, 1, 0.12 + 0.06 * sin(_t * 3.0 + x)))
		Lap.kristaly(self, c, 9, Color("c38bff"))
		x += lep
