class_name Hajo
extends Control
## A teherhajó oldalnézetben: jobbra a híd, balra a hátsó modulok. Minden modulnak van belseje és burka.
## Egy pillanatképből rajzol (Szabaly.pillanat), hogy az animáció közben a régi állapot látsszon.

var s: Dictionary = {}             # pillanatkép: poz, zsak, vonat, robot
var karok: Array = []              # játékosonként a karakter
var kiemel := []                   # [[k, f]] – kiemelt helyek (lehetőségek)
var aktiv := -1                    # akinek a lapja éppen jön
var _t := 0.0


func _process(d: float) -> void:
	_t += d
	queue_redraw()


func modul_rect(k: int) -> Rect2:
	var n: int = s["vonat"].size()
	var w := size.x / n
	var x := size.x - (k + 1) * w
	return Rect2(x + 6, size.y * 0.3, w - 12, size.y * 0.62)


func burok_y() -> float:
	return size.y * 0.3 - 4


func _draw() -> void:
	if s.is_empty():
		return
	Rajz.betuk()
	var n: int = s["vonat"].size()
	# csatlakozók
	for k in n - 1:
		var a := modul_rect(k)
		var b := modul_rect(k + 1)
		draw_rect(Rect2(b.end.x - 2, a.position.y + a.size.y * 0.35, a.position.x - b.end.x + 4, a.size.y * 0.3), Color("2a3550"))
	# hajtómű a hátulján
	var hatso := modul_rect(n - 1)
	var lang := 30.0 + 10.0 * sin(_t * 12.0)
	draw_colored_polygon(PackedVector2Array([hatso.position + Vector2(0, hatso.size.y * 0.3), hatso.position + Vector2(-lang, hatso.size.y * 0.5),
		hatso.position + Vector2(0, hatso.size.y * 0.7)]), Color("4fd8ff", 0.7))
	for k in n:
		var r := modul_rect(k)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color("1b2540") if k > 0 else Color("22304f")
		sb.border_color = Color("6f86b8")
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(10)
		if k == 0:
			sb.corner_radius_top_right = 40
			sb.corner_radius_bottom_right = 26
		draw_style_box(sb, r)
		# ablakok
		for x in 3:
			var wr := Rect2(r.position + Vector2(12 + x * (r.size.x - 24) / 3.0, 10), Vector2((r.size.x - 24) / 3.0 - 8, 8))
			draw_rect(wr, Color("4fd8ff", 0.25))
		if k == 0:
			draw_colored_polygon(PackedVector2Array([r.end - Vector2(34, r.size.y - 14), r.end - Vector2(8, r.size.y - 34), r.end - Vector2(34, r.size.y - 44)]), Color("4fd8ff", 0.5))
		# felirat
		var cim := Nyelv.t("hid") if k == 0 else str(k)
		Rajz.szoveg(self, Vector2(r.position.x, r.end.y - 6), cim, 13, Color(1, 1, 1, 0.35), r.size.x, HORIZONTAL_ALIGNMENT_CENTER, Rajz.vastag_betu)
		# kiemelés
		for h in kiemel:
			if int(h[0]) == k:
				var hr := r if not bool(h[1]) else Rect2(r.position.x, burok_y() - 50, r.size.x, 54)
				Rajz.neon(self, hr, Color(Rajz.ARANY, 0.6 + 0.4 * sin(_t * 6.0)), 2, 10)
		# zsákmány bent (lent) és kint (a burkon)
		_zsakmany(s["vonat"][k][0], Vector2(r.position.x + 14, r.end.y - 34), r.size.x - 28)
		_zsakmany(s["vonat"][k][1], Vector2(r.position.x + 14, burok_y() - 4), r.size.x - 28)
	# a robot
	var rr := modul_rect(int(s["robot"]))
	var rk := Vector2(rr.end.x - 26, rr.position.y + rr.size.y * 0.45)
	draw_rect(Rect2(rk - Vector2(14, 16), Vector2(28, 30)), Color("8c97b5"))
	draw_circle(rk + Vector2(0, -3), 6, Color("ff2a2a").lerp(Color.WHITE, 0.2 + 0.2 * sin(_t * 5.0)))
	draw_line(rk + Vector2(0, -16), rk + Vector2(0, -24), Color("8c97b5"), 2.0)
	draw_circle(rk + Vector2(0, -25), 3, Color("ff2a2a"))
	# a kalózok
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
		var lep := minf(34.0, (r.size.x - 50) / maxf(lista.size(), 1))
		for x in lista.size():
			var i: int = lista[x]
			var kp := Vector2(r.position.x + 24 + x * lep, y)
			if i == aktiv:
				draw_circle(kp, 22 + 2 * sin(_t * 8.0), Color(Rajz.ARANY, 0.5))
			var kar: int = int(karok[i]) if i < karok.size() else -1
			Rajz.jelolo(self, kp, 17, i, false, kar)


func _zsakmany(db: Array, bal: Vector2, szel: float) -> void:
	var x := 0.0
	var lep := 16.0
	var osszes := int(db[0]) + int(db[1]) + int(db[2]) + int(db[3])
	if osszes * lep > szel:
		lep = szel / osszes
	for i in int(db[2]):
		draw_rect(Rect2(bal + Vector2(x, -8), Vector2(18, 16)), Color("ffc94a"))
		draw_circle(bal + Vector2(x + 9, 0), 4, Color("7a5a10"))
		x += lep + 4
	for i in int(db[1]):
		draw_rect(Rect2(bal + Vector2(x, -9), Vector2(10, 18)), Color("5dff9a"))
		draw_rect(Rect2(bal + Vector2(x + 3, -12), Vector2(4, 3)), Color("5dff9a"))
		x += lep
	for i in int(db[0]):
		Lap.kristaly(self, bal + Vector2(x + 6, 0), 9, Color("c38bff"))
		x += lep
