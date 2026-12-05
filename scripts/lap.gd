class_name Lap
extends Control
## Egy akciókártya: színes keret, ikon, név. "?" = képpel lefelé.

signal kattint

const SZINEK := {"mozog": Color("3f8cff"), "szint": Color("27c4b0"), "lo": Color("ff5a5a"), "rabol": Color("ffc94a"),
	"ut": Color("ff8a3d"), "robot": Color("b47cff"), "seb": Color("5a6378"), "?": Color("24345a")}

var l := "?"
var gazda := -1          # a kijátszó (a pakliban a színes sávhoz)
var kijelolt := false
var halvany := false
var kattinthato := false
var kicsi := false
var _folotte := false


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_entered.connect(func(): _folotte = true; queue_redraw())
	mouse_exited.connect(func(): _folotte = false; queue_redraw())


func _gui_input(e: InputEvent) -> void:
	if kattinthato and e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		kattint.emit()


func _draw() -> void:
	Rajz.betuk()
	var r := Rect2(Vector2.ZERO, size)
	var emel := kattinthato and _folotte
	if emel:
		r = Rect2(Vector2(0, -8), size)
	var sz: Color = SZINEK.get(l, Color.GRAY)
	var m := Color(1, 1, 1, 0.4) if halvany else Color.WHITE
	var sarok := 8 if kicsi else 14
	# árnyék / ragyogás
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("0c1428") if l != "?" else Color("17223f")
	sb.set_corner_radius_all(sarok)
	sb.border_color = Color.WHITE if kijelolt else Color(sz, 0.85 if not halvany else 0.35)
	sb.set_border_width_all(3 if kijelolt else (1 if kicsi else 2))
	sb.shadow_color = Color(sz, 0.55) if (kijelolt or emel) else Color(0, 0, 0, 0.45)
	sb.shadow_size = 14 if (kijelolt or emel) else 5
	sb.shadow_offset = Vector2(0, 3)
	draw_style_box(sb, r)
	# belső színátmenet: felül a lap színe halványan
	var bel := r.grow(-2)
	draw_polygon(PackedVector2Array([bel.position + Vector2(sarok * 0.6, 0), Vector2(bel.end.x - sarok * 0.6, bel.position.y),
		Vector2(bel.end.x, bel.position.y + bel.size.y * 0.6), Vector2(bel.position.x, bel.position.y + bel.size.y * 0.6)]),
		PackedColorArray([Color(sz, 0.28 * m.a), Color(sz, 0.28 * m.a), Color(sz, 0.0), Color(sz, 0.0)]))
	# a kijátszó színe: kis sáv felül
	if gazda >= 0:
		var gs := StyleBoxFlat.new()
		gs.bg_color = Rajz.szin(gazda) * m
		gs.set_corner_radius_all(2)
		draw_style_box(gs, Rect2(r.position + Vector2(r.size.x * 0.25, 4), Vector2(r.size.x * 0.5, 4)))
	var k := r.get_center() + Vector2(0, -r.size.y * (0.1 if not kicsi else 0.02))
	var s := minf(r.size.x, r.size.y) * (0.22 if not kicsi else 0.25)
	# ragyogó kör az ikon mögött
	for g in 3:
		draw_circle(k, s * (1.55 - g * 0.3), Color(sz, (0.06 + g * 0.05) * m.a))
	ikon(self, l, k, s, Color(sz.lightened(0.3), m.a))
	if not kicsi:
		Rajz.szoveg(self, Vector2(r.position.x, r.end.y - 11), Nyelv.t("l_" + l), 14, Color(Rajz.SZOVEG, m.a), r.size.x,
			HORIZONTAL_ALIGNMENT_CENTER, Rajz.vastag_betu)


## egyszerű vektoros ikonok
static func ikon(c: CanvasItem, l: String, k: Vector2, s: float, f: Color) -> void:
	match l:
		"mozog":   # dupla nyíl
			c.draw_line(k + Vector2(-s, 0), k + Vector2(s, 0), f, s * 0.22)
			c.draw_colored_polygon(PackedVector2Array([k + Vector2(s * 1.3, 0), k + Vector2(s * 0.6, -s * 0.55), k + Vector2(s * 0.6, s * 0.55)]), f)
			c.draw_colored_polygon(PackedVector2Array([k + Vector2(-s * 1.3, 0), k + Vector2(-s * 0.6, -s * 0.55), k + Vector2(-s * 0.6, s * 0.55)]), f)
		"szint":   # fel-le nyíl és vonal
			c.draw_line(k + Vector2(-s, 0), k + Vector2(s, 0), Color(f, 0.5), s * 0.12)
			c.draw_colored_polygon(PackedVector2Array([k + Vector2(-s * 0.35, -s * 0.3), k + Vector2(0, -s * 1.1), k + Vector2(s * 0.35, -s * 0.3)]), f)
			c.draw_colored_polygon(PackedVector2Array([k + Vector2(-s * 0.35, s * 0.3), k + Vector2(0, s * 1.1), k + Vector2(s * 0.35, s * 0.3)]), f)
		"lo":      # sugárvető-villanás
			var p := PackedVector2Array()
			for i in 16:
				var rr := s * (1.15 if i % 2 == 0 else 0.5)
				p.append(k + Vector2.from_angle(i * TAU / 16.0) * rr)
			c.draw_colored_polygon(p, f)
			c.draw_circle(k, s * 0.3, Color.WHITE)
		"rabol":   # kristály
			kristaly(c, k, s * 1.1, f)
		"ut":      # ököl
			c.draw_rect(Rect2(k + Vector2(-s * 0.8, -s * 0.6), Vector2(s * 1.6, s * 1.1)), f)
			for i in 4:
				c.draw_line(k + Vector2(-s * 0.8 + i * s * 0.4, -s * 0.6), k + Vector2(-s * 0.8 + i * s * 0.4, -s * 0.1), Color(0, 0, 0, 0.5), 2.0)
			c.draw_rect(Rect2(k + Vector2(-s * 0.5, s * 0.5), Vector2(s, s * 0.5)), f)
		"robot":   # robotfej
			c.draw_rect(Rect2(k + Vector2(-s * 0.8, -s * 0.7), Vector2(s * 1.6, s * 1.3)), f)
			c.draw_circle(k + Vector2(0, -s * 0.1), s * 0.32, Color("ff3030"))
			c.draw_line(k + Vector2(0, -s * 0.7), k + Vector2(0, -s * 1.1), f, 2.0)
			c.draw_circle(k + Vector2(0, -s * 1.15), s * 0.12, f)
		"seb":     # repedés
			c.draw_polyline(PackedVector2Array([k + Vector2(-s, -s), k + Vector2(-s * 0.2, -s * 0.2), k + Vector2(-s * 0.5, s * 0.2), k + Vector2(s, s)]), f, s * 0.18)
		_:         # hátlap: logó
			c.draw_arc(k, s * 0.9, 0, TAU, 32, f.lightened(0.4), 2.0)
			Rajz.szoveg(c, k + Vector2(-s, s * 0.45), "?", int(s * 1.4), f.lightened(0.6), s * 2, HORIZONTAL_ALIGNMENT_CENTER, Rajz.fekete_betu)


static func kristaly(c: CanvasItem, k: Vector2, s: float, f: Color) -> void:
	c.draw_colored_polygon(PackedVector2Array([k + Vector2(0, -s), k + Vector2(s * 0.7, -s * 0.2), k + Vector2(0, s), k + Vector2(-s * 0.7, -s * 0.2)]), f)
	c.draw_line(k + Vector2(-s * 0.7, -s * 0.2), k + Vector2(s * 0.7, -s * 0.2), Color(1, 1, 1, 0.5), 1.0)
