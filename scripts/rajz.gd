class_name Rajz
extends RefCounted
## Színek, betűk, képek – űrkalóz-stílus: mélykék űr, cián és narancs fények, arany zsákmány.

const HATTER := Color("070b1c")
const PANEL := Color(0.05, 0.08, 0.16, 0.93)
const PANEL_KERET := Color("2f5f8f")
const NEON_K := Color("4fd8ff")      # cián
const NEON_R := Color("ff8a3d")      # narancs
const ARANY := Color("ffc94a")
const ZOLD := Color("5dff9a")
const PIROS := Color("ff5a5a")
const SZOVEG := Color("eef4ff")
const HALVANY := Color("93a6c8")
const TABLA := Color("f4f7fb")
const TINTA := Color("101828")
const LILA := Color("b47cff")
# a játékosok színei
const SZINEK := [Color("ff5a7a"), Color("4fd8ff"), Color("ffc94a"), Color("5dff9a"),
	Color("b47cff"), Color("ff8a3d"), Color("3dffe0"), Color("ff5a5a")]

static var szoveg_betu: Font
static var vastag_betu: Font
static var fekete_betu: Font
static var _kepek := {}


static func betuk() -> void:
	if szoveg_betu:
		return
	szoveg_betu = _valtozat(600)
	vastag_betu = _valtozat(800)
	fekete_betu = _valtozat(900)


## a latin-ext (ő, ű) külön fájlban van: annak is ugyanaz a vastagsága kell
static func _valtozat(suly: int) -> Font:
	var f := load("res://fonts/Nunito-latin.woff2") as FontFile
	if f == null:
		return ThemeDB.fallback_font
	var tag := TextServerManager.get_primary_interface().name_to_tag("wght")
	var v := FontVariation.new()
	v.base_font = f
	v.variation_opentype = {tag: suly}
	var ext := load("res://fonts/Nunito-latin-ext.woff2") as FontFile
	if ext:
		var ve := FontVariation.new()
		ve.base_font = ext
		ve.variation_opentype = {tag: suly}
		v.fallbacks = [ve]
	return v


static func kep(nev: String) -> Texture2D:
	if _kepek.has(nev):
		return _kepek[nev]
	var t: Texture2D = null
	for kit in ["webp", "png", "jpg"]:
		var ut := "res://art/%s.%s" % [nev, kit]
		if ResourceLoader.exists(ut):
			t = load(ut)
			break
	_kepek[nev] = t
	return t


static func szin(i: int) -> Color:
	return SZINEK[i % SZINEK.size()]


static func szoveg(c: CanvasItem, hol: Vector2, s: String, meret: int, szin: Color, szel := -1.0,
		igazit := HORIZONTAL_ALIGNMENT_LEFT, betu: Font = null) -> void:
	var f := betu if betu else szoveg_betu
	c.draw_string(f, hol, s, igazit, szel, meret, szin)


static func korvonalas(c: CanvasItem, hol: Vector2, s: String, meret: int, szin: Color, szel := -1.0,
		igazit := HORIZONTAL_ALIGNMENT_LEFT, betu: Font = null, korv := 6, kszin := Color(0, 0, 0, 0.8)) -> void:
	var f := betu if betu else fekete_betu
	c.draw_string_outline(f, hol, s, igazit, szel, meret, korv, kszin)
	c.draw_string(f, hol, s, igazit, szel, meret, szin)


## a játékos figurája: a karakter portréja kör alakban, a játékos színével
static func jelolo(c: CanvasItem, kozep: Vector2, r: float, i: int, halvany := false, kar := -1) -> void:
	var sz := szin(i)
	c.draw_circle(kozep, r + 3, Color(0, 0, 0, 0.55))
	c.draw_circle(kozep, r, sz.darkened(0.55) if halvany else sz.darkened(0.3))
	var t := kep("kar/%d" % kar) if kar >= 0 else null
	if t:
		var m := Color(1, 1, 1, 0.45) if halvany else Color.WHITE
		c.draw_texture_rect(t, Rect2(kozep - Vector2(r, r) * 0.94, Vector2(r, r) * 1.88), false, m)
	else:
		var betu := str(i + 1) if kar < 0 else "KBZVMO"[kar % 6]
		szoveg(c, kozep + Vector2(-r, r * 0.4), betu, int(r * 1.1), Color(1, 1, 1, 0.45 if halvany else 1.0), r * 2, HORIZONTAL_ALIGNMENT_CENTER, fekete_betu)
	c.draw_arc(kozep, r, 0, TAU, 40, sz.lightened(0.2), 3.0, true)


## neon keret: több réteg egyre halványabb vonallal
static func neon(c: CanvasItem, r: Rect2, szin: Color, vastag := 3.0, sarok := 14.0) -> void:
	for k in 4:
		var sb := StyleBoxFlat.new()
		sb.draw_center = false
		sb.border_color = Color(szin, 0.18 if k < 3 else 0.95)
		sb.set_border_width_all(int(vastag + (3 - k) * 3) if k < 3 else int(vastag))
		sb.set_corner_radius_all(int(sarok + (3 - k) * 2))
		c.draw_style_box(sb, r.grow((3 - k) * 2.0))
