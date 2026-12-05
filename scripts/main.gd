extends Control
## MÉRJÜK MEG! – menük, stúdió, kérdések, animációk, online szoba.

var VERZIO: String = str(ProjectSettings.get_setting("application/config/version", "1.0.0"))  # a kiadáskor a címkéből (vX.Y.Z) íródik be
const GEP_NEVEK := ["Kalóz", "Rex", "Nova", "Ajax", "Lyra", "Orion", "Vega", "Juno"]
const CSET_DB := 8

var mod := ""                 # "helyi", "gazda", "vendeg"
var a: Dictionary = {}
var helyek: Array = []        # {tipus: ember/gep/tavoli/kiesett, nev, azon, kulcs}
var en := -1                  # online: az én helyem
var nezo := -1                # akinek a titkait mutatjuk (-1: senkiét)
var jatek_fut := false

var _kepernyo: Control
var _anim := false
var _latott := 0
var _gep_ido := 0.0
var _vege_mutatva := false
var _fedo: Control = null
var _gazda_csend := 0.0
var _latott_gazda := {}
var _el_t := 0.0
var _kuldott_lepes := -1
var _auto := false             # próbafuttatás: a saját lépéseimet is a gép teszi meg
var _ujra_frissit := false
var _fedo_gomb: Button = null
var _lat: Dictionary = {}       # a hajón éppen látszó pillanatkép (az animáció lépésenként lépteti)
var _aktiv_ki := -1
var _rejt := false
var _vendeg_var := -1
var _szunet_fedo: Control = null    # a nyitott szünetmenü (csak egy lehet)
var _szunet_szabaly: Control = null # a szünetmenüből nyitott szabálylap
var _vege_fedo: Control = null      # a végeredmény-ablak
var _vissza_cel := Callable()       # menükben: hová visz a Vissza (Esc, Android vissza-gomb); üres: a főmenüben vagyunk

# gyakorlójáték: egy gépi ellenfél, rögzített mag és fordulók, lépésenként felugró tippek
const GYAK_MAG := 21                # a játékos kezd, és a saját moduljában van zsákmány
const GYAK_FORDULOK := [
	{"k": ["n", "n", "n"], "e": ""},
	{"k": ["n", "r", "n", "n"], "e": ""},
	{"k": ["n", "n", "n", "n"], "e": ""},
]
const GYAK_TIPPEK := ["start", "lapok", "program", "kozos", "rablas", "valaszt", "zsakmany", "loves", "rejtett", "vege"]
## a tipp ablaka hol álljon: fent (a kéz és a lehetőségek látsszanak), lent (a hajó látsszon) vagy középen
const GYAK_HELY := {"lapok": "fent", "program": "fent", "rejtett": "fent", "valaszt": "fent", "vege": "kozep"}
var _gyak := false
var _gyak_ki := false               # a játékos kikapcsolta a tippeket
var _gyak_lattuk := {}
var _gyak_sor: Array = []           # eseményből fakadó, még meg nem mutatott tippek
var _tipp_fedo: Control = null
var _tipp_id := ""

# a játéktér elemei
var _kozep: Control
var _hajo: Hajo
var _panelek: Array = []
var _pakli_sor: HBoxContainer
var _fordulo_cimke: RichTextLabel
var _naplo: RichTextLabel
var _akcio: VBoxContainer
var _ido: Label
var _cset_kinek: OptionButton


func _ready() -> void:
	Rajz.betuk()
	theme = _tema()
	Halo.uzenet.connect(_halo_uzenet)
	Halo.allapot_valtozott.connect(_halo_allapot)
	get_tree().auto_accept_quit = true
	get_tree().quit_on_go_back = false   # az Android vissza-gombját magunk kezeljük (_vissza_gomb)
	if bool(Adat.beall["teljes"]) and not OS.has_feature("web"):
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	var args := OS.get_cmdline_user_args()
	for p in args:
		if p.begins_with("--kep="):
			_kepernyokep(p.trim_prefix("--kep="), args)
			return
		if p == "--proba-helyi":
			_helyi_proba()
			return
		if p.begins_with("--proba-gazda="):
			_halo_proba(p.trim_prefix("--proba-gazda="), true)
			return
		if p.begins_with("--proba-vendeg="):
			_halo_proba(p.trim_prefix("--proba-vendeg="), false)
			return
	_fomenu()


# ── Kinézet ────────────────────────────────────────────────

func _stilus(szin: Color, keret: Color, sarok := 8, vastag := 2, ragyogas := Color(0, 0, 0, 0), ragy_meret := 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = szin
	s.border_color = keret
	s.set_border_width_all(vastag)
	s.set_corner_radius_all(sarok)
	s.set_content_margin_all(8)
	s.shadow_color = ragyogas
	s.shadow_size = ragy_meret
	s.anti_aliasing = true
	return s


func _tema() -> Theme:
	var t := Theme.new()
	t.default_font = Rajz.szoveg_betu
	t.default_font_size = 20
	for o in ["Button", "OptionButton", "MenuButton"]:
		t.set_stylebox("normal", o, _stilus(Color(0.07, 0.15, 0.3, 0.82), Color(Rajz.NEON_K, 0.45), 14, 1))
		t.set_stylebox("hover", o, _stilus(Color(0.1, 0.26, 0.46, 0.92), Rajz.NEON_K, 14, 1, Color(Rajz.NEON_K, 0.35), 10))
		t.set_stylebox("pressed", o, _stilus(Color(0.04, 0.1, 0.2, 0.95), Rajz.NEON_K, 14, 2, Color(Rajz.NEON_K, 0.25), 6))
		t.set_stylebox("disabled", o, _stilus(Color(0.08, 0.11, 0.18, 0.7), Color(0.3, 0.4, 0.55, 0.4), 14, 1))
		t.set_stylebox("focus", o, StyleBoxEmpty.new())
		t.set_color("font_color", o, Color.WHITE)
		t.set_color("font_hover_color", o, Color.WHITE)
		t.set_color("font_pressed_color", o, Rajz.NEON_K)
		t.set_color("font_disabled_color", o, Color(0.7, 0.78, 0.88))
		t.set_font("font", o, Rajz.vastag_betu)
		t.set_font_size("font_size", o, 19)
	var pn := _stilus(Color(0.025, 0.04, 0.1, 0.78), Color(Rajz.NEON_K, 0.22), 20, 1, Color(0, 0, 0, 0.45), 18)
	pn.set_content_margin_all(12)
	t.set_stylebox("panel", "PanelContainer", pn)
	t.set_stylebox("normal", "LineEdit", _stilus(Color("fbfbf6"), Rajz.NEON_K, 10))
	t.set_stylebox("focus", "LineEdit", _stilus(Color("ffffff"), Rajz.NEON_R, 10))
	t.set_color("font_color", "LineEdit", Rajz.TINTA)
	t.set_color("font_placeholder_color", "LineEdit", Color(0.3, 0.3, 0.45, 0.5))
	t.set_color("caret_color", "LineEdit", Rajz.TINTA)
	t.set_color("font_color", "Label", Rajz.SZOVEG)
	t.set_color("default_color", "RichTextLabel", Rajz.SZOVEG)
	for o in ["CheckBox"]:
		t.set_color("font_color", o, Rajz.SZOVEG)
		t.set_color("font_hover_color", o, Rajz.NEON_K)
		t.set_color("font_pressed_color", o, Rajz.SZOVEG)
	t.set_font("normal_font", "RichTextLabel", Rajz.szoveg_betu)
	t.set_font("italics_font", "RichTextLabel", Rajz.szoveg_betu)
	t.set_font("bold_font", "RichTextLabel", Rajz.fekete_betu)
	t.set_font_size("normal_font_size", "RichTextLabel", 17)
	t.set_font_size("bold_font_size", "RichTextLabel", 17)
	t.set_font_size("italics_font_size", "RichTextLabel", 17)
	t.set_stylebox("panel", "PopupMenu", _stilus(Color(0.04, 0.08, 0.16, 0.97), Color(Rajz.NEON_K, 0.35), 12, 1))
	t.set_color("font_color", "PopupMenu", Rajz.SZOVEG)
	t.set_color("font_hover_color", "PopupMenu", Rajz.NEON_K)
	t.set_stylebox("hover", "PopupMenu", _stilus(Color(0.1, 0.26, 0.46), Color(0.1, 0.26, 0.46), 8, 0))
	return t


func _uj_kepernyo(hatter := true) -> Control:
	if _kepernyo:
		_kepernyo.queue_free()
	# a képernyő fölötti ablakok (átadás, szünet, végeredmény, tipp) a régi képernyővel együtt mennek
	for o in [_fedo, _szunet_fedo, _vege_fedo, _tipp_fedo]:
		if is_instance_valid(o):
			o.queue_free()
	_fedo = null
	_szunet_fedo = null
	_szunet_szabaly = null
	_vege_fedo = null
	_tipp_fedo = null
	_vissza_cel = _fomenu
	_kepernyo = Control.new()
	_kepernyo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_kepernyo)
	if hatter:
		var h := TextureRect.new()
		h.set_anchors_preset(Control.PRESET_FULL_RECT)
		h.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		h.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		h.texture = Rajz.kep("hatter")
		h.modulate = Color(0.8, 0.8, 0.9)
		_kepernyo.add_child(h)
		if h.texture == null:
			var cr := ColorRect.new()
			cr.set_anchors_preset(Control.PRESET_FULL_RECT)
			cr.color = Rajz.HATTER
			_kepernyo.add_child(cr)
		var cs := Csillagok.new()
		cs.set_anchors_preset(Control.PRESET_FULL_RECT)
		_kepernyo.add_child(cs)
	return _kepernyo


func _panel(szulo: Control, szel := 480.0) -> VBoxContainer:
	var kozep := CenterContainer.new()
	kozep.set_anchors_preset(Control.PRESET_FULL_RECT)
	szulo.add_child(kozep)
	var p := PanelContainer.new()
	p.custom_minimum_size.x = szel
	kozep.add_child(p)
	var m := MarginContainer.new()
	for o in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + o, 18)
	p.add_child(m)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	m.add_child(v)
	return v


func _cimke(szulo: Node, s: String, meret := 20, kozepre := true, cim := false) -> Label:
	var l := Label.new()
	l.text = s
	l.add_theme_font_size_override("font_size", meret)
	if cim:
		l.add_theme_font_override("font", Rajz.fekete_betu)
		l.add_theme_color_override("font_color", Rajz.NEON_K)
	if kozepre:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	szulo.add_child(l)
	return l


func _gomb(szulo: Node, s: String, mit: Callable) -> Button:
	var b := Button.new()
	b.text = s
	b.pressed.connect(func():
		Hang.szol("kattint")
		mit.call())
	szulo.add_child(b)
	return b


func _sor(szulo: Node, felirat: String, elem: Control) -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	szulo.add_child(h)
	var l := _cimke(h, felirat, 19, false)
	l.custom_minimum_size.x = 170
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	elem.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(elem)


func _valaszto(elemek: Array, kiv: int) -> OptionButton:
	var o := OptionButton.new()
	for e in elemek:
		o.add_item(str(e))
	o.select(kiv)
	return o


func _csuszka(ertek: float) -> HSlider:
	var s := HSlider.new()
	s.min_value = 0.0
	s.max_value = 1.0
	s.step = 0.05
	s.value = ertek
	s.custom_minimum_size.x = 200
	return s


static func _ido_szoveg(mp: float) -> String:
	var m := int(mp) / 60
	return "%d:%02d" % [m, int(mp) % 60]


# ── Menük ──────────────────────────────────────────────────

func _fomenu(hiba := "") -> void:
	Halo.bezar()
	jatek_fut = false
	mod = ""
	_gyak = false
	var k := _uj_kepernyo()
	_vissza_cel = Callable()
	var v := _panel(k, 560)
	var cim := _cimke(v, Nyelv.t("cim").to_upper(), 46, true, true)
	cim.autowrap_mode = TextServer.AUTOWRAP_OFF
	cim.add_theme_color_override("font_color", Color.WHITE)
	cim.add_theme_constant_override("outline_size", 10)
	cim.add_theme_color_override("font_outline_color", Color(Rajz.NEON_R, 0.85))
	cim.add_theme_constant_override("shadow_outline_size", 22)
	cim.add_theme_color_override("font_shadow_color", Color(Rajz.NEON_R, 0.35))
	cim.add_theme_constant_override("shadow_offset_x", 0)
	cim.add_theme_constant_override("shadow_offset_y", 0)
	var csik := ColorRect.new()
	csik.custom_minimum_size = Vector2(0, 2)
	csik.color = Color(Rajz.NEON_K, 0.5)
	v.add_child(csik)
	_cimke(v, Nyelv.t("alcim"), 17).add_theme_color_override("font_color", Rajz.NEON_K)
	if hiba != "":
		_cimke(v, hiba, 18).add_theme_color_override("font_color", Rajz.PIROS)
	# első indításkor: ajánló a gyakorlójátékhoz
	if hiba == "" and not bool(Adat.beall["gyak_kesz"]) and not bool(Adat.beall["gyak_nem"]) and float(Adat.stat["jatszott"]) == 0.0:
		var doboz := PanelContainer.new()
		doboz.add_theme_stylebox_override("panel", _stilus(Color(0.2, 0.12, 0.03, 0.85), Rajz.ARANY, 14, 1, Color(Rajz.ARANY, 0.3), 10))
		v.add_child(doboz)
		var dv := VBoxContainer.new()
		dv.add_theme_constant_override("separation", 6)
		doboz.add_child(dv)
		_cimke(dv, Nyelv.t("gy_ajanl"), 19).add_theme_color_override("font_color", Rajz.ARANY)
		var dh := HBoxContainer.new()
		dh.alignment = BoxContainer.ALIGNMENT_CENTER
		dh.add_theme_constant_override("separation", 14)
		dv.add_child(dh)
		_gomb(dh, Nyelv.t("gy_igen"), _gyakorlo).custom_minimum_size.x = 200
		_gomb(dh, Nyelv.t("gy_nem"), func():
			Adat.beall["gyak_nem"] = true
			Adat.ment_beall()
			_fomenu()).custom_minimum_size.x = 160
	var sz := _gomb(v, Nyelv.t("szabaly"), _szabaly_menu)
	sz.add_theme_stylebox_override("normal", _stilus(Color(0.75, 0.32, 0.1, 0.9), Rajz.NEON_R, 14, 1, Color(Rajz.NEON_R, 0.35), 10))
	sz.add_theme_stylebox_override("hover", _stilus(Color(0.88, 0.42, 0.14, 0.95), Color("ffc08a"), 14, 1, Color(Rajz.NEON_R, 0.5), 14))
	_gomb(v, Nyelv.t("gyakorlo"), _gyakorlo)
	if not Adat.mentett_jatek().is_empty():
		_gomb(v, Nyelv.t("folytat"), _folytat)
	_gomb(v, Nyelv.t("uj_jatek"), _uj_jatek_menu)
	_gomb(v, Nyelv.t("online"), _online_menu)
	_gomb(v, Nyelv.t("stat"), _stat_menu)
	_gomb(v, Nyelv.t("beall"), _beall_menu)
	if not OS.has_feature("web"):
		_gomb(v, Nyelv.t("kilep"), func(): get_tree().quit())
	_cimke(v, "v" + VERZIO, 13).modulate = Color(1, 1, 1, 0.5)


func _szabaly_menu(vissza := Callable()) -> void:
	var k := _uj_kepernyo()
	_vissza_cel = vissza if vissza.is_valid() else _fomenu
	var v := _panel(k, 900)
	_cimke(v, Nyelv.t("szabaly"), 32, true, true)
	v.add_child(_szabaly_doboz(520))
	_gomb(v, Nyelv.t("vissza"), vissza if vissza.is_valid() else _fomenu)


func _szabaly_doboz(mag: float) -> ScrollContainer:
	var g := ScrollContainer.new()
	g.custom_minimum_size = Vector2(860, mag)
	g.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var r := RichTextLabel.new()
	r.bbcode_enabled = true
	r.fit_content = true
	r.custom_minimum_size.x = 840
	r.text = Nyelv.t("szabaly_szoveg")
	g.add_child(r)
	return g


func _uj_jatek_menu() -> void:
	_gyak = false
	var k := _uj_kepernyo()
	var v := _panel(k, 1180)
	_cimke(v, Nyelv.t("uj_jatek"), 30, true, true)
	_cimke(v, Nyelv.t("uj_magyaraz"), 16)
	var racs := GridContainer.new()
	racs.columns = 2
	racs.add_theme_constant_override("h_separation", 24)
	racs.add_theme_constant_override("v_separation", 6)
	v.add_child(racs)
	var sorok: Array = []
	for i in Szabaly.MAX_JATEKOS:
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 8)
		racs.add_child(h)
		_cimke(h, "%d." % (i + 1), 18, false).custom_minimum_size.x = 30
		var tip := _valaszto([Nyelv.t("ember"), Nyelv.t("gep"), Nyelv.t("ures")], 0 if i == 0 else (1 if i < 4 else 2))
		tip.custom_minimum_size.x = 140
		h.add_child(tip)
		var n := LineEdit.new()
		n.max_length = 14
		n.text = Adat.nev() if i == 0 else GEP_NEVEK[i]
		n.custom_minimum_size.x = 150
		h.add_child(n)
		var kv := _valaszto([Nyelv.t("veletlen")] + range(Szabaly.KARAKTEREK).map(func(x): return Nyelv.t("k%d" % x)), 0)
		kv.custom_minimum_size.x = 150
		kv.tooltip_text = "
".join(range(Szabaly.KARAKTEREK).map(func(x): return Nyelv.t("k%d" % x) + " – " + Nyelv.t("kk%d" % x)))
		h.add_child(kv)
		sorok.append([tip, n, kv])
	var info := _cimke(v, "", 16)
	var indit := Button.new()
	var ellenoriz := func():
		var db := 0
		var ember := 0
		for s in sorok:
			if s[0].selected != 2:
				db += 1
			if s[0].selected == 0:
				ember += 1
		indit.disabled = db < Szabaly.MIN_JATEKOS or ember == 0
		if db >= Szabaly.MIN_JATEKOS:
			info.text = Nyelv.t("letszam") % [db, maxi(db, 3)]
		else:
			info.text = Nyelv.t("keves")
	for s in sorok:
		s[0].item_selected.connect(func(_x): ellenoriz.call())
	ellenoriz.call()
	indit.text = Nyelv.t("indit")
	indit.pressed.connect(func():
		helyek = []
		for s in sorok:
			if s[0].selected == 2:
				continue
			var nev: String = s[1].text.strip_edges()
			if nev == "":
				nev = GEP_NEVEK[helyek.size()]
			helyek.append({"tipus": "ember" if s[0].selected == 0 else "gep", "nev": nev.left(14), "azon": "", "kar": s[2].selected - 1})
		if helyek[0]["tipus"] == "ember" and str(helyek[0]["nev"]) != Adat.nev():
			Adat.beall["nev"] = helyek[0]["nev"]
			Adat.ment_beall()
		mod = "helyi"
		_indit_uj())
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 20)
	v.add_child(h)
	indit.custom_minimum_size.x = 220
	h.add_child(indit)
	_gomb(h, Nyelv.t("vissza"), _fomenu).custom_minimum_size.x = 220


func _beall_menu(vissza := Callable()) -> void:
	var k := _uj_kepernyo()
	_vissza_cel = vissza if vissza.is_valid() else _fomenu
	var v := _panel(k, 560)
	_cimke(v, Nyelv.t("beall"), 32, true, true)
	var nev := LineEdit.new()
	nev.max_length = 14
	nev.text = Adat.nev() if str(Adat.beall["nev"]).strip_edges() != "" or Fiok.nev != "" else ""
	nev.placeholder_text = Nyelv.t("jatekos")
	_sor(v, Nyelv.t("nev"), nev)
	var ny := _valaszto(Nyelv.NYELVEK.map(func(x): return Nyelv.NEVEK[x]), maxi(Nyelv.NYELVEK.find(Adat.beall["nyelv"]), 0))
	_sor(v, Nyelv.t("nyelv"), ny)
	var z := _csuszka(float(Adat.beall["zene"]))
	_sor(v, Nyelv.t("zene"), z)
	z.value_changed.connect(func(x): Adat.beall["zene"] = x; Hang.hangero())
	var h := _csuszka(float(Adat.beall["hang"]))
	_sor(v, Nyelv.t("hangok"), h)
	h.value_changed.connect(func(x): Adat.beall["hang"] = x; Hang.szol("kattint"))
	var tempok := [0.7, 1.0, 1.5]
	var te := _valaszto([Nyelv.t("lassu"), Nyelv.t("normal"), Nyelv.t("gyors")], maxi(tempok.find(float(Adat.beall["tempo"])), 1))
	_sor(v, Nyelv.t("tempo"), te)
	var tk := CheckBox.new()
	tk.button_pressed = bool(Adat.beall["teljes"])
	tk.text = Nyelv.t("teljes")
	if not OS.has_feature("web"):
		v.add_child(tk)
	_gomb(v, Nyelv.t("ment"), func():
		Adat.beall["nev"] = nev.text.strip_edges().left(14)
		Adat.beall["nyelv"] = Nyelv.NYELVEK[ny.selected]
		Nyelv.aktualis = Adat.beall["nyelv"]
		Adat.beall["tempo"] = tempok[te.selected]
		if not OS.has_feature("web") and tk.button_pressed != bool(Adat.beall["teljes"]):
			Adat.beall["teljes"] = tk.button_pressed
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if tk.button_pressed else DisplayServer.WINDOW_MODE_WINDOWED)
		Adat.ment_beall()
		if vissza.is_valid():
			vissza.call()
		else:
			_fomenu())


func _stat_menu() -> void:
	var k := _uj_kepernyo()
	var v := _panel(k, 640)
	_cimke(v, Nyelv.t("stat"), 32, true, true)
	var s := Adat.stat
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 30)
	v.add_child(g)
	var sorok := [["s_jatszott", int(s["jatszott"])],
		["s_nyert", "%d (%d%%)" % [int(s["nyert"]), int(100.0 * s["nyert"] / maxf(s["jatszott"], 1))]],
		["s_penz", int(s["penz"])],
		["s_legtobb", int(s["legtobb"])],
		["s_lovesek", int(s["lovesek"])],
		["s_lovesz", int(s["lovesz"])],
		["s_ido", _ido_szoveg(float(s["ido"]))]]
	for sor in sorok:
		_cimke(g, Nyelv.t(sor[0]), 19, false)
		var l := _cimke(g, str(sor[1]), 19, false)
		l.add_theme_color_override("font_color", Rajz.ARANY)
	# érmek
	var megvan := Adat.eremek()
	_cimke(v, "%s  ·  %d / %d" % [Nyelv.t("eremek"), megvan.size(), Adat.EREMEK.size()], 22, true, true)
	var gorg := ScrollContainer.new()
	gorg.custom_minimum_size = Vector2(600, 220)
	gorg.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(gorg)
	var lista := VBoxContainer.new()
	lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lista.add_theme_constant_override("separation", 4)
	gorg.add_child(lista)
	for e in Adat.EREMEK:
		var kesz: bool = e["id"] in megvan
		var sor := HBoxContainer.new()
		sor.add_theme_constant_override("separation", 10)
		lista.add_child(sor)
		var ikon := Control.new()
		ikon.custom_minimum_size = Vector2(26, 26)
		ikon.draw.connect(func(): _erem_ikon(ikon, Vector2(13, 13), 11, kesz))
		sor.add_child(ikon)
		var nv := VBoxContainer.new()
		nv.add_theme_constant_override("separation", 0)
		nv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sor.add_child(nv)
		var nl := _cimke(nv, _erem_nev(str(e["id"])), 17, false)
		nl.add_theme_font_override("font", Rajz.vastag_betu)
		nl.add_theme_color_override("font_color", Rajz.ARANY if kesz else Rajz.HALVANY)
		_cimke(nv, _erem_leiras(str(e["id"])), 13, false).add_theme_color_override("font_color", Rajz.SZOVEG if kesz else Rajz.HALVANY)
		var al := Adat.erem_allas(e)
		var pl := _cimke(sor, "✓" if kesz else "%d / %d" % [int(minf(al[0], al[1])), int(al[1])], 15, false)
		pl.add_theme_color_override("font_color", Rajz.ZOLD if kesz else Rajz.HALVANY)
		pl.custom_minimum_size.x = 90
		pl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		var hezag := Control.new()
		hezag.custom_minimum_size.x = 14
		sor.add_child(hezag)
	var torol: Button
	torol = _gomb(v, Nyelv.t("stat_torol"), func():
		if torol.text != Nyelv.t("biztos"):
			torol.text = Nyelv.t("biztos")
		else:
			Adat.stat_torol()
			_stat_menu())
	_gomb(v, Nyelv.t("vissza"), _fomenu)


# ── Online szoba ───────────────────────────────────────────

func _online_menu() -> void:
	_gyak = false
	var v := _panel(_uj_kepernyo(), 500)
	_cimke(v, Nyelv.t("online"), 32, true, true)
	Fiok.beolvas()
	if not Fiok.belepve():
		_cimke(v, Nyelv.t("belepes_kell_web" if OS.has_feature("web") else "belepes_kell"), 17).custom_minimum_size.x = 460
		if OS.has_feature("web"):
			_gomb(v, Nyelv.t("belepes"), func(): JavaScriptBridge.eval("window.open('../../fiok.html', '_blank')", true))
		else:
			var fn := LineEdit.new()
			fn.placeholder_text = Nyelv.t("fioknev_email")
			v.add_child(fn)
			var jsz := LineEdit.new()
			jsz.placeholder_text = Nyelv.t("jelszo")
			jsz.secret = true
			v.add_child(jsz)
			var uz := _cimke(v, "", 15)
			var bg: Button
			bg = _gomb(v, Nyelv.t("belep_itt"), func():
				if fn.text.strip_edges() == "" or jsz.text == "":
					return
				bg.disabled = true
				uz.text = "…"
				Fiok.belep(fn.text.strip_edges(), jsz.text, func(hiba: String):
					if hiba == "":
						_online_menu()
					else:
						bg.disabled = false
						uz.text = Nyelv.t("belep_rossz" if hiba == "rossz" else "h_szerver")))
		_gomb(v, Nyelv.t("ujra_nez"), _online_menu)
		_gomb(v, Nyelv.t("vissza"), _fomenu)
		return
	if str(Adat.beall["nev"]).strip_edges() == "" and Fiok.nev != "":
		Adat.beall["nev"] = Fiok.nev.left(14)
		Adat.ment_beall()
	var nev := LineEdit.new()
	nev.max_length = 14
	nev.text = str(Adat.beall["nev"])
	nev.placeholder_text = Nyelv.t("jatekos")
	_sor(v, Nyelv.t("nev"), nev)
	var ment := func():
		Adat.beall["nev"] = nev.text.strip_edges()
		Adat.ment_beall()
	_gomb(v, Nyelv.t("szoba_uj"), func():
		ment.call()
		_szoba_nyit(Halo.uj_kod()))
	var kod := LineEdit.new()
	kod.max_length = 7
	kod.placeholder_text = "ABC234"
	_sor(v, Nyelv.t("kod"), kod)
	_gomb(v, Nyelv.t("szoba_be"), func():
		ment.call()
		if kod.text.strip_edges().replace("-", "").length() >= 6:
			_csatlakozas(kod.text))
	_gomb(v, Nyelv.t("vissza"), _fomenu)


func _szoba_nyit(kod: String) -> void:
	mod = "gazda"
	en = 0
	jatek_fut = false
	helyek = [{"tipus": "ember", "nev": Adat.nev(), "azon": Adat.beall["azon"], "kulcs": true}]
	_latott_gazda = {}
	_varakozo()
	await get_tree().process_frame
	Halo.gazda_kulcs()
	Halo.csatlakozik(kod)


func _csatlakozas(kod: String) -> void:
	mod = "vendeg"
	helyek = []
	a = {}
	en = -1
	jatek_fut = false
	_gazda_csend = 0.0
	Halo.csatlakozik(kod)
	_varakozo()


func _varakozo() -> void:
	var v := _panel(_uj_kepernyo(), 420)
	_cimke(v, Nyelv.t("kapcsol"), 24)
	_gomb(v, Nyelv.t("vissza"), _fomenu)


func _lobbi() -> void:
	var v := _panel(_uj_kepernyo(), 700)
	_cimke(v, Nyelv.t("kod_kuld" if mod == "gazda" else "varunk"), 18)
	var kl := _cimke(v, Halo.kod.substr(0, 3) + "-" + Halo.kod.substr(3), 46, true, true)
	kl.add_theme_color_override("font_color", Rajz.ARANY)
	if mod == "gazda":
		_gomb(v, Nyelv.t("masol"), func(): DisplayServer.clipboard_set(Halo.kod))
	var racs := GridContainer.new()
	racs.columns = 2
	racs.add_theme_constant_override("h_separation", 40)
	v.add_child(racs)
	for i in Szabaly.MAX_JATEKOS:
		var s: String = Nyelv.t("ures")
		if i < helyek.size():
			s = str(helyek[i]["nev"])
			if helyek[i]["tipus"] == "gep":
				s += "  (%s)" % Nyelv.t("gep")
			elif not bool(helyek[i].get("kulcs", true)):
				s += "  …"
		_cimke(racs, "%d.  %s" % [i + 1, s], 18, false)
	if mod == "gazda":
		var h := HBoxContainer.new()
		h.alignment = BoxContainer.ALIGNMENT_CENTER
		v.add_child(h)
		_gomb(h, Nyelv.t("gep_be"), func():
			if helyek.size() < Szabaly.MAX_JATEKOS:
				helyek.append({"tipus": "gep", "nev": GEP_NEVEK[helyek.size()], "azon": "", "kulcs": true})
				_lobbi_kuld()
				_lobbi())
		_gomb(h, Nyelv.t("gep_ki"), func():
			for i in range(helyek.size() - 1, 0, -1):
				if helyek[i]["tipus"] == "gep":
					helyek.remove_at(i)
					break
			_lobbi_kuld()
			_lobbi())
		var kesz := true
		for x in helyek:
			if not bool(x.get("kulcs", true)):
				kesz = false
		var indit := _gomb(v, Nyelv.t("indit"), func():
			_indit_uj())
		indit.disabled = helyek.size() < Szabaly.MIN_JATEKOS or not kesz
		if helyek.size() < Szabaly.MIN_JATEKOS:
			_cimke(v, Nyelv.t("keves"), 15)
	_gomb(v, Nyelv.t("vissza"), _fomenu)


func _helyek_lista() -> Array:
	return helyek.map(func(h): return {"nev": h["nev"], "tipus": h["tipus"], "azon": h["azon"], "kulcs": bool(h.get("kulcs", true))})


func _lobbi_kuld() -> void:
	Halo.kuld({"t": "lobbi", "helyek": _helyek_lista(), "pem": Halo.rsa_nyilvanos})


func _halo_allapot(s: String) -> void:
	if s == "kesz":
		if mod == "gazda":
			if jatek_fut:
				_allapot_kuld()
			else:
				_lobbi_kuld()
				_lobbi()
		elif mod == "vendeg":
			Halo.kuld({"t": "be", "azon": Adat.beall["azon"], "nev": Adat.nev(), "v": Halo.PROTOKOLL})
	else:
		_fomenu(Nyelv.t("h_bontva" if s == "bontva" else "h_szerver"))


func _hely_azon(azon: String) -> int:
	for i in helyek.size():
		if azon != "" and str(helyek[i]["azon"]) == azon:
			return i
	return -1


const TITKOK := ["kez", "pakli", "zsak"]


func _halo_uzenet(m: Dictionary) -> void:
	var t := str(m.get("t", ""))
	var azon := str(m.get("azon", ""))
	if t == "cset":
		if jatek_fut:
			_cset_mutat(int(m.get("i", -1)), int(m.get("k", 0)), int(m.get("cel", -1)))
		return
	if mod == "gazda":
		var i := _hely_azon(azon)
		if i >= 0:
			_latott_gazda[azon] = 0.0
			if helyek[i]["tipus"] == "kiesett":
				helyek[i]["tipus"] = "tavoli"
				_naplo_ir(Nyelv.t("n_visszajott") % helyek[i]["nev"], Rajz.ZOLD)
		match t:
			"be":
				if int(m.get("v", 0)) != Halo.PROTOKOLL:
					Halo.kuld({"t": "nem", "azon": azon, "ok": "h_verzio"})
				elif i >= 0:
					if jatek_fut:
						Halo.kuld({"t": "lobbi", "helyek": _helyek_lista(), "pem": Halo.rsa_nyilvanos})
						_allapot_kuld()
					else:
						_lobbi_kuld()
				elif not jatek_fut and helyek.size() < Szabaly.MAX_JATEKOS and azon != "":
					var n := str(m.get("nev", "")).strip_edges().left(14)
					helyek.append({"tipus": "tavoli", "nev": n if n != "" else Nyelv.t("jatekos"), "azon": azon, "kulcs": false})
					_latott_gazda[azon] = 0.0
					Hang.szol("csengo")
					_lobbi_kuld()
					_lobbi()
				else:
					Halo.kuld({"t": "nem", "azon": azon, "ok": "h_tele"})
			"kulcs":
				if i >= 0 and Halo.vendeg_kulcs_fogad(azon, str(m.get("k", ""))):
					helyek[i]["kulcs"] = true
					if jatek_fut:
						_allapot_kuld()
					else:
						_lobbi_kuld()
						_lobbi()
			"lep":
				if jatek_fut and i >= 0 and Halo.vendeg_aes.has(azon):
					var lm := Halo.nyit(Halo.vendeg_aes[azon], str(m.get("z", "")))
					if not lm.is_empty():
						_lep(i, lm)
	elif mod == "vendeg":
		if t in ["lobbi", "all", "el"]:
			_gazda_csend = 0.0
		match t:
			"nem":
				if azon == Adat.beall["azon"]:
					_fomenu(Nyelv.t(str(m.get("ok", "h_tele"))))
			"lobbi":
				var pem := str(m.get("pem", ""))
				helyek = m.get("helyek", [])
				en = _hely_azon(Adat.beall["azon"])
				if en >= 0 and pem != "":
					var sajat: Dictionary = helyek[en]
					if not bool(sajat.get("kulcs", false)) or Halo.sajat_aes.is_empty():
						Halo.kuld({"t": "kulcs", "azon": Adat.beall["azon"], "k": Halo.vendeg_kulcs(pem)})
				if not jatek_fut and en >= 0:
					_lobbi()
			"all":
				helyek = m.get("helyek", [])
				var i := _hely_azon(Adat.beall["azon"])
				if i < 0 or not m.get("a") is Dictionary:
					return
				en = i
				var uj: Dictionary = m["a"]
				var titok := Halo.nyit(Halo.sajat_aes, str(m.get("titkok", {}).get(Adat.beall["azon"], "")))
				if not titok.is_empty():
					var j: Dictionary = uj["jatekosok"][en]
					for kk in TITKOK:
						if titok.has(kk):
							j[kk] = titok[kk]
				uj = Szabaly.normalizal(uj)
				var uj_jatek := not jatek_fut or int(uj.get("lepes", 0)) < int(a.get("lepes", 0))
				a = uj
				nezo = en
				if uj_jatek:
					_latott = maxi(a["naplo"].size() - 1, 0)
					_asztal()
				_ujra_frissit = true


## a gazda mindenkinek elküldi az állapotot; a titkokat vendégenként a saját kulcsával zárja le
func _allapot_kuld() -> void:
	var nyilt := _nyilvanos_allapot()
	var titkok := {}
	for h in helyek:
		var az := str(h["azon"])
		if h["tipus"] in ["tavoli", "kiesett"] and Halo.vendeg_aes.has(az):
			var i := _hely_azon(az)
			var j: Dictionary = a["jatekosok"][i]
			var t := {}
			for kk in TITKOK:
				if j.has(kk):
					t[kk] = j[kk]
			titkok[az] = Halo.zar(Halo.vendeg_aes[az], t)
	Halo.kuld({"t": "all", "a": nyilt, "helyek": _helyek_lista(), "titkok": titkok})


## a nyilvános állapot: a kézben és a pakliban lévő lapok, a kristályok értéke és a rejtett lapok titkosak
func _nyilvanos_allapot() -> Dictionary:
	var m: Dictionary = a.duplicate(true)
	m["rng"] = 0
	for j in m["jatekosok"]:
		var kez: Array = []
		kez.resize(j["kez"].size())
		kez.fill("?")
		j["kez"] = kez
		var pakli: Array = []
		pakli.resize(j["pakli"].size())
		pakli.fill("?")
		j["pakli"] = pakli
		for z in j["zsak"]:
			if z["t"] == "kristaly":
				z["v"] = 0
	for mod_ in m["vonat"]:
		for sz in ["bent", "fent"]:
			for z in mod_[sz]:
				if z["t"] == "kristaly":
					z["v"] = 0
	if m["fazis"] == "terv":
		for c in m["kozos"]:
			if bool(c.get("rejt", false)):
				c["l"] = "?"
	return m


func _kuld_lepes(lm: Dictionary) -> void:
	Halo.kuld({"t": "lep", "azon": Adat.beall["azon"], "z": Halo.zar(Halo.sajat_aes, lm)})


# ── Játék indítása ─────────────────────────────────────────

func _indit_uj() -> void:
	var jk: Array = []
	var szabad: Array = range(Szabaly.KARAKTEREK)
	for h in helyek:
		szabad.erase(int(h.get("kar", -1)))
	szabad.shuffle()
	for h in helyek:
		var kar := int(h.get("kar", -1))
		if kar < 0:
			kar = szabad.pop_back() if not szabad.is_empty() else randi() % Szabaly.KARAKTEREK
		jk.append({"nev": h["nev"], "gep": h["tipus"] == "gep", "kar": kar})
	a = Szabaly.uj(jk, GYAK_MAG if _gyak else randi(), GYAK_FORDULOK if _gyak else [])
	_vege_mutatva = false
	if mod == "gazda":
		en = 0
		nezo = 0
		_allapot_kuld()
	else:
		nezo = _egyetlen_ember()
	_latott = a["naplo"].size()
	_asztal()
	_mentes()


func _folytat() -> void:
	var m := Adat.mentett_jatek()
	if m.is_empty():
		_fomenu()
		return
	a = Szabaly.normalizal(m["a"])
	helyek = m["helyek"]
	mod = "helyi"
	_gyak = false
	_vege_mutatva = false
	nezo = _egyetlen_ember()
	_latott = a["naplo"].size()
	_asztal()


func _mentes() -> void:
	if mod == "helyi" and jatek_fut and a["nyertes"] == "" and not _gyak:
		Adat.ment_jatek({"a": a, "helyek": helyek})


func _emberek() -> Array:
	var r: Array = []
	for i in helyek.size():
		if helyek[i]["tipus"] == "ember":
			r.append(i)
	return r


func _egyetlen_ember() -> int:
	var e := _emberek()
	return e[0] if e.size() == 1 else -1


func _helyi_ember(i: int) -> bool:
	if i < 0 or i >= helyek.size():
		return false
	if mod == "helyi":
		return helyek[i]["tipus"] == "ember"
	return i == en


## kinek a nevében lép a gép: gépi játékos, vagy kiesett online játékos (a gazdánál)
func _gepi(i: int) -> bool:
	var t: String = helyek[i]["tipus"]
	return t == "gep" or (mod == "gazda" and t == "kiesett") or (_auto and _helyi_ember(i))


# ── A játéktér ─────────────────────────────────────────────

func _asztal() -> void:
	jatek_fut = true
	_anim = false
	_lat = Szabaly.pillanat(a)
	_rejt = false
	var k := _uj_kepernyo()
	var hatter := k.get_child(0) as TextureRect
	if hatter:
		hatter.modulate = Color(0.75, 0.75, 0.85)
	_kozep = k
	# játékospanelek
	_panelek = []
	var n: int = a["jatekosok"].size()
	var w := minf(206.0, (1256.0 - (n - 1) * 6) / n)
	var x0 := 640.0 - (n * w + (n - 1) * 6) / 2.0
	for i in n:
		var p := Control.new()
		p.position = Vector2(x0 + i * (w + 6), 6)
		p.size = Vector2(w, 84)
		var ii := i
		p.draw.connect(func(): _panel_rajz(p, ii))
		k.add_child(p)
		_panelek.append(p)
	# forduló-sáv
	_fordulo_cimke = RichTextLabel.new()
	_fordulo_cimke.bbcode_enabled = true
	_fordulo_cimke.fit_content = true
	_fordulo_cimke.scroll_active = false
	_fordulo_cimke.position = Vector2(14, 96)
	_fordulo_cimke.size = Vector2(1252, 28)
	_fordulo_cimke.add_theme_font_size_override("normal_font_size", 16)
	_fordulo_cimke.add_theme_font_size_override("bold_font_size", 16)
	_fordulo_cimke.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	_fordulo_cimke.add_theme_constant_override("shadow_offset_y", 1)
	k.add_child(_fordulo_cimke)
	# a hajó
	_hajo = Hajo.new()
	_hajo.position = Vector2(12, 122)
	_hajo.size = Vector2(1256, 262)
	_hajo.karok = a["jatekosok"].map(func(j): return int(j["kar"]))
	k.add_child(_hajo)
	# közös pakli
	var kp := Label.new()
	kp.text = Nyelv.t("kozos")
	kp.position = Vector2(16, 390)
	kp.add_theme_font_size_override("font_size", 14)
	kp.add_theme_color_override("font_color", Rajz.HALVANY)
	k.add_child(kp)
	_pakli_sor = HBoxContainer.new()
	_pakli_sor.position = Vector2(14, 408)
	_pakli_sor.size = Vector2(1252, 66)
	_pakli_sor.add_theme_constant_override("separation", 5)
	k.add_child(_pakli_sor)
	# lent balra: kéz / lehetőségek
	var ap := PanelContainer.new()
	ap.position = Vector2(12, 480)
	ap.size = Vector2(800, 232)
	k.add_child(ap)
	_akcio = VBoxContainer.new()
	_akcio.add_theme_constant_override("separation", 6)
	_akcio.alignment = BoxContainer.ALIGNMENT_CENTER
	ap.add_child(_akcio)
	# lent jobbra: menü, idő, napló, üzenetek
	var np := PanelContainer.new()
	np.position = Vector2(822, 480)
	np.size = Vector2(446, 232)
	k.add_child(np)
	var nv := VBoxContainer.new()
	nv.add_theme_constant_override("separation", 3)
	np.add_child(nv)
	var fej := HBoxContainer.new()
	fej.add_theme_constant_override("separation", 8)
	nv.add_child(fej)
	var szunet := Button.new()
	szunet.custom_minimum_size = Vector2(40, 30)
	szunet.tooltip_text = Nyelv.t("szunet")
	var ikon := Control.new()
	ikon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ikon.set_anchors_preset(Control.PRESET_FULL_RECT)
	ikon.draw.connect(func():
		for i in 3:
			ikon.draw_line(Vector2(11, 9 + i * 6), Vector2(29, 9 + i * 6), Color.WHITE, 3.0, true))
	szunet.add_child(ikon)
	szunet.pressed.connect(_szunet_menu)
	fej.add_child(szunet)
	_ido = Label.new()
	_ido.add_theme_font_size_override("font_size", 15)
	_ido.add_theme_font_override("font", Rajz.vastag_betu)
	_ido.add_theme_color_override("font_color", Rajz.ARANY)
	_ido.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ido.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	fej.add_child(_ido)
	_naplo = RichTextLabel.new()
	_naplo.bbcode_enabled = true
	_naplo.scroll_following = true
	_naplo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_naplo.add_theme_font_size_override("normal_font_size", 13)
	_naplo.add_theme_font_size_override("bold_font_size", 13)
	nv.add_child(_naplo)
	var cs := HBoxContainer.new()
	cs.add_theme_constant_override("separation", 4)
	nv.add_child(cs)
	_cset_kinek = OptionButton.new()
	_cset_kinek.add_theme_font_size_override("font_size", 13)
	_cset_kinek.custom_minimum_size.x = 120
	_cset_kinek.add_item(Nyelv.t("mindenki"))
	for i in n:
		_cset_kinek.add_item(str(a["jatekosok"][i]["nev"]))
	cs.add_child(_cset_kinek)
	var cm := MenuButton.new()
	cm.text = Nyelv.t("mondd")
	cm.flat = false
	cm.add_theme_font_size_override("font_size", 14)
	for c in CSET_DB:
		cm.get_popup().add_item(Nyelv.t("cs%d" % c), c)
	cm.get_popup().id_pressed.connect(_cset_kuld)
	cm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cs.add_child(cm)
	_frissit()


func _naplo_ir(s: String, szin := Rajz.SZOVEG) -> void:
	if _naplo:
		_naplo.append_text("[color=#%s]%s[/color]\n" % [szin.to_html(false), s])


func _jnev(i: int) -> String:
	if i < 0 or i >= a["jatekosok"].size():
		return "?"
	return str(a["jatekosok"][i]["nev"])


func _hely_nev(k: int) -> String:
	return Nyelv.t("hid") if k == 0 else Nyelv.t("modul") % k


func _lapnev(l: String) -> String:
	return Nyelv.t("l_" + l)


## a játékos panelje: portré, név, karakter, zsákmány, lövedékek
func _panel_rajz(p: Control, i: int) -> void:
	if i >= a["jatekosok"].size():
		return
	var j: Dictionary = a["jatekosok"][i]
	var sz := Rajz.szin(i)
	var soron := i in Szabaly.varunk(a) and not _anim
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.025, 0.045, 0.11, 0.8)
	sb.set_corner_radius_all(16)
	sb.border_color = sz if (soron or i == nezo) else Color(sz, 0.3)
	sb.set_border_width_all(2 if soron else 1)
	sb.shadow_color = Color(sz, 0.45) if soron else Color(0, 0, 0, 0.35)
	sb.shadow_size = 12 if soron else 6
	p.draw_style_box(sb, Rect2(Vector2.ZERO, p.size))
	# felül a játékos színével halvány fény
	p.draw_polygon(PackedVector2Array([Vector2(14, 1), Vector2(p.size.x - 14, 1), Vector2(p.size.x - 2, 30), Vector2(2, 30)]),
		PackedColorArray([Color(sz, 0.22), Color(sz, 0.22), Color(sz, 0.0), Color(sz, 0.0)]))
	Rajz.jelolo(p, Vector2(32, 34), 24, i, false, int(j["kar"]))
	var w := p.size.x - 66
	Rajz.szoveg(p, Vector2(62, 22), str(j["nev"]), 16, Rajz.SZOVEG, w, HORIZONTAL_ALIGNMENT_LEFT, Rajz.vastag_betu)
	var al := Nyelv.t("k%d" % int(j["kar"]))
	if i < helyek.size() and helyek[i]["tipus"] == "gep":
		al += " · " + Nyelv.t("gep_rov")
	Rajz.szoveg(p, Vector2(62, 38), al, 12, sz.lightened(0.2), w)
	# zsákmány (a pillanatképből)
	var db: Array = _lat["zsak"][i] if _lat.has("zsak") and i < _lat["zsak"].size() else [0, 0, 0, 0]
	var x := 62.0
	Lap.kristaly(p, Vector2(x + 5, 53), 7, Color("c38bff"))
	Rajz.szoveg(p, Vector2(x + 12, 58), str(db[0]), 13, Rajz.SZOVEG)
	x += 30
	p.draw_rect(Rect2(x, 46, 8, 14), Color("5dff9a"))
	Rajz.szoveg(p, Vector2(x + 11, 58), str(db[1]), 13, Rajz.SZOVEG)
	x += 28
	p.draw_rect(Rect2(x, 47, 13, 12), Color("ffc94a"))
	Rajz.szoveg(p, Vector2(x + 16, 58), str(int(db[2]) + int(db[3])), 13, Rajz.SZOVEG)
	# a saját zsákmány értéke csak nekem látszik
	if i == nezo and _helyi_ember(i):
		Rajz.szoveg(p, Vector2(x + 30, 58), "%d" % Szabaly.zsak_ertek(j), 13, Rajz.ARANY, 60, HORIZONTAL_ALIGNMENT_LEFT, Rajz.vastag_betu)
	# lövedékek
	for b in Szabaly.LOVEDEK:
		var c := Color("ff5a5a") if b < int(j["lovedek"]) else Color(1, 1, 1, 0.15)
		p.draw_rect(Rect2(8 + b * 9, 70, 6, 8), c)
	Rajz.szoveg(p, Vector2(66, 79), Nyelv.t("pakli_db") % [j["pakli"].size(), j["kez"].size()], 11, Rajz.HALVANY, p.size.x - 70)


func _lathato_lap(c: Dictionary) -> String:
	if str(a["fazis"]) == "terv" and bool(c.get("rejt", false)) and int(c["ki"]) != nezo:
		return "?"
	return str(c["l"])


func _frissit() -> void:
	if not jatek_fut or _kozep == null or _hajo == null:
		return
	var f: Dictionary = Szabaly.fordulo(a)
	var korok: Array = []
	for x in f["k"].size():
		var t := Nyelv.t("kt_" + str(f["k"][x]))
		if x == int(a["kor"]) and str(a["fazis"]) == "terv":
			t = "[b][color=#ffc94a]%s[/color][/b]" % t
		korok.append(t)
	var fazis := Nyelv.t("terv") if str(a["fazis"]) == "terv" else Nyelv.t("rablas")
	var esem := str(f["e"])
	_fordulo_cimke.text = ("[b]%s[/b]  ·  [color=#4fd8ff]%s[/color]  ·  %s  ·  [color=#ff8a3d]%s[/color]" + (": %s" if esem != "" else "%s")) % [
		Nyelv.t("fordulo_n") % [mini(int(a["fordulo"]), a["fordulok"].size() - 1) + 1, a["fordulok"].size()], fazis, " › ".join(korok),
		Nyelv.t("e_" + str(f["e"])), Nyelv.t("ee_" + str(f["e"]))]
	_ido.text = _ido_szoveg(float(a["ido"]))
	_hajo.s = _lat
	_hajo.aktiv = _aktiv_ki if _anim else (int(a["kozos"][int(a["vegre"])]["ki"]) if str(a["fazis"]) == "rablas" and int(a["vegre"]) < a["kozos"].size() else -1)
	_hajo.kiemel = []
	for p in _panelek:
		p.queue_redraw()
	# közös pakli
	for c in _pakli_sor.get_children():
		c.queue_free()
	for x in a["kozos"].size():
		var c: Dictionary = a["kozos"][x]
		var l := Lap.new()
		l.kicsi = true
		l.l = _lathato_lap(c)
		l.gazda = int(c["ki"])
		l.custom_minimum_size = Vector2(50, 62)
		l.halvany = str(a["fazis"]) == "rablas" and x < int(a["vegre"])
		l.kijelolt = str(a["fazis"]) == "rablas" and x == int(a["vegre"])
		l.tooltip_text = "%s: %s" % [_jnev(int(c["ki"])), _lapnev(l.l)]
		_pakli_sor.add_child(l)
	_akcio_frissit()


func _en_lepek() -> bool:
	return jatek_fut and nezo >= 0 and _helyi_ember(nezo) and nezo in Szabaly.varunk(a) and a["nyertes"] == "" \
		and _fedo == null and not _gepi(nezo) and not _anim and not _megallitva() 		and not (_gyak and _latott < a["naplo"].size())   # gyakorláskor előbb lemegy minden esemény (és a tippje)


func _akcio_frissit() -> void:
	for c in _akcio.get_children():
		c.queue_free()
	if a["nyertes"] != "" or _anim:
		return
	var fazis := str(a["fazis"])
	var var_ra := Szabaly.varunk(a)
	if not _en_lepek():
		var ki: int = var_ra[0] if not var_ra.is_empty() else -1
		if fazis == "terv":
			_cimke(_akcio, Nyelv.t("k_terv") % _jnev(ki), 19)
		elif ki >= 0:
			var c: Dictionary = a["kozos"][int(a["vegre"])]
			_cimke(_akcio, Nyelv.t("k_rablas") % [_jnev(ki), _lapnev(str(c["l"]))], 19)
		# a saját kéz (ha van kinek mutatni) tervezés közben is látszik
		if nezo >= 0 and _helyi_ember(nezo) and fazis == "terv":
			_kez(false)
		return
	if fazis == "terv":
		var cim := Nyelv.t("a_terv")
		if Szabaly.kor_tipus(a) == "d":
			cim += "  " + Nyelv.t("a_dupla")
		_cimke(_akcio, cim, 17, true, true)
		_kez(true)
		var h := HBoxContainer.new()
		h.alignment = BoxContainer.ALIGNMENT_CENTER
		h.add_theme_constant_override("separation", 16)
		_akcio.add_child(h)
		var huz := _gomb(h, Nyelv.t("huz"), func(): _lepes_kuld({"t": "huz"}))
		huz.disabled = a["jatekosok"][nezo]["pakli"].is_empty()
		if Szabaly.rejtheto(a, nezo) and Szabaly.kor_tipus(a) != "r":
			var cb := CheckBox.new()
			cb.text = Nyelv.t("rejtve")
			cb.button_pressed = _rejt
			cb.toggled.connect(func(x): _rejt = x)
			h.add_child(cb)
	else:
		var c: Dictionary = a["kozos"][int(a["vegre"])]
		_cimke(_akcio, Nyelv.t("a_valassz") % _lapnev(str(c["l"])), 18, true, true)
		var g := GridContainer.new()
		g.columns = 3
		g.add_theme_constant_override("h_separation", 8)
		g.add_theme_constant_override("v_separation", 6)
		_akcio.add_child(g)
		for o in Szabaly.lehetosegek(a):
			var b := Button.new()
			b.text = _opcio_szoveg(str(c["l"]), o)
			b.custom_minimum_size = Vector2(250, 40)
			b.clip_text = true
			b.add_theme_font_size_override("font_size", 15)
			b.mouse_entered.connect(func(): _hajo.kiemel = _opcio_hely(str(c["l"]), o))
			b.mouse_exited.connect(func(): _hajo.kiemel = [])
			b.pressed.connect(func(): _lepes_kuld(o))
			g.add_child(b)


func _kez(lephet: bool) -> void:
	var j: Dictionary = a["jatekosok"][nezo]
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 8)
	_akcio.add_child(h)
	for x in j["kez"].size():
		var l := Lap.new()
		l.l = str(j["kez"][x])
		l.custom_minimum_size = Vector2(86, 112)
		l.kattinthato = lephet and l.l != "seb"
		l.halvany = l.l == "seb"
		l.tooltip_text = Nyelv.t("ll_" + l.l)
		var xx: int = x
		l.kattint.connect(func():
			Hang.szol("lap")
			_lepes_kuld({"t": "kijatsz", "i": xx, "rejt": _rejt}))
		h.add_child(l)


func _opcio_szoveg(l: String, o: Dictionary) -> String:
	match l:
		"mozog":
			return Nyelv.t("o_mozog") % _hely_nev(int(o["k"]))
		"szint":
			return Nyelv.t("o_szint")
		"lo":
			return Nyelv.t("o_lo") % _jnev(int(o["cel"]))
		"rabol":
			return Nyelv.t("o_rabol") % Nyelv.t("z_" + str(o["z"]))
		"ut":
			return Nyelv.t("o_ut") % [_jnev(int(o["cel"])), Nyelv.t("z_" + str(o["z"])), _hely_nev(int(o["irany"]))]
		"robot":
			return Nyelv.t("o_robot") % _hely_nev(int(o["k"]))
	return "?"


func _opcio_hely(l: String, o: Dictionary) -> Array:
	var i: int = int(a["kozos"][int(a["vegre"])]["ki"])
	var j: Dictionary = a["jatekosok"][i]
	match l:
		"mozog":
			return [[int(o["k"]), bool(j["f"])]]
		"robot":
			return [[int(o["k"]), false]]
		"lo":
			var t: Dictionary = a["jatekosok"][int(o["cel"])]
			return [[int(t["k"]), bool(t["f"])]]
		"ut":
			return [[int(o["irany"]), bool(j["f"])]]
	return []


## egy saját (emberi) lépés: helyben/gazdaként azonnal, vendégként a gazdának küldve
func _lepes_kuld(lm: Dictionary) -> void:
	if nezo < 0 or not _en_lepek():
		return
	if mod == "vendeg":
		_kuld_lepes(lm)
		_vendeg_var = int(a["lepes"])
		_akcio_frissit_var()
		return
	var ki := nezo
	_rejt = false
	_lep(nezo, lm)
	if mod == "helyi" and _emberek().size() > 1 and not ki in Szabaly.varunk(a):
		nezo = -1
	_frissit()


func _akcio_frissit_var() -> void:
	for c in _akcio.get_children():
		c.queue_free()
	_cimke(_akcio, "…", 22)


func _lep(i: int, lm: Dictionary) -> void:
	var h := Szabaly.lep(a, i, lm)
	if h != "":
		return
	if mod == "gazda":
		_allapot_kuld()
	_mentes()
	_ujra_frissit = true


# ── Események animálása ────────────────────────────────────

func _esemeny(e: Dictionary) -> void:
	var tempo := float(Adat.beall["tempo"])
	var t := str(e.get("t", ""))
	_aktiv_ki = int(e.get("ki", -1))
	match t:
		"fordulo":
			var korok: Array = e["k"].map(func(x): return Nyelv.t("kt_" + str(x)))
			_naplo_ir(Nyelv.t("n_fordulo") % [int(e["n"]) + 1, ", ".join(korok), Nyelv.t("e_" + str(e["e"]))], Rajz.ARANY)
			Hang.szol("csengo")
			_felirat(Nyelv.t("fordulo_n") % [int(e["n"]) + 1, a["fordulok"].size()], Rajz.NEON_K, 1.4 / tempo)
			await _var(0.9 / tempo)
		"kijatsz":
			var l := str(e["l"])
			if l == "?" or bool(e.get("rejt", false)):
				l = "?"
			_naplo_ir(Nyelv.t("n_kijatsz") % [_jnev(_aktiv_ki), _lapnev(l)], Rajz.szin(_aktiv_ki).lightened(0.2))
			Hang.szol("lap", randf_range(0.9, 1.1))
			await _var(0.25 / tempo)
		"huz":
			_naplo_ir(Nyelv.t("n_huz") % [_jnev(_aktiv_ki), int(e["db"])], Rajz.HALVANY)
			Hang.szol("lap", 0.8)
			await _var(0.2 / tempo)
		"passz":
			_naplo_ir(Nyelv.t("n_passz") % _jnev(_aktiv_ki), Rajz.HALVANY)
		"rablas":
			_naplo_ir(Nyelv.t("n_rablas"), Rajz.NEON_R)
			Hang.szol("kerdes")
			_felirat(Nyelv.t("rablas"), Rajz.NEON_R, 1.2 / tempo)
			await _var(0.9 / tempo)
		"lap":
			_naplo_ir(Nyelv.t("n_lap") % [_jnev(_aktiv_ki), _lapnev(str(e["l"]))], Rajz.szin(_aktiv_ki).lightened(0.2))
			Hang.szol("fordit")
			await _var(0.35 / tempo)
		"hatastalan":
			_naplo_ir(Nyelv.t("n_hatastalan") % [_jnev(_aktiv_ki), _lapnev(str(e["l"]))], Rajz.HALVANY)
			await _var(0.25 / tempo)
		"mozog":
			_naplo_ir(Nyelv.t("n_mozog") % [_jnev(_aktiv_ki), _hely_nev(int(e["k"])), Nyelv.t("kint" if bool(e["f"]) else "bent")])
			Hang.szol("lepes")
		"szint":
			_naplo_ir(Nyelv.t("n_szint") % [_jnev(_aktiv_ki), Nyelv.t("kint" if bool(e["f"]) else "bent")])
			Hang.szol("lepes", 1.2)
		"lo":
			_naplo_ir(Nyelv.t("n_lo") % [_jnev(_aktiv_ki), _jnev(int(e["cel"]))], Rajz.PIROS)
			Hang.szol("loves")
			if int(e.get("lokes", -1)) >= 0:
				_naplo_ir(Nyelv.t("n_lokes") % _jnev(int(e["cel"])), Rajz.PIROS)
		"rabol":
			_naplo_ir(Nyelv.t("n_rabol") % [_jnev(_aktiv_ki), Nyelv.t("z_" + str(e["z"]))], Rajz.ARANY)
			Hang.szol("pont")
		"ut":
			var z := str(e.get("z", ""))
			var ejt := ""
			if z == "mira":
				ejt = Nyelv.t("n_mira")
			elif z != "":
				ejt = Nyelv.t("n_ejt") % Nyelv.t("z_" + z)
			_naplo_ir(Nyelv.t("n_ut") % [_jnev(_aktiv_ki), _jnev(int(e["cel"])), ejt], Rajz.NEON_R)
			Hang.szol("utes")
		"robot":
			_naplo_ir(Nyelv.t("n_robot") % _hely_nev(int(e["k"])), Rajz.LILA)
			Hang.szol("robot")
		"menekul":
			_naplo_ir(Nyelv.t("n_menekul") % [_jnev(_aktiv_ki), Nyelv.t("n_seb") if bool(e.get("seb", false)) else ""], Rajz.LILA)
			Hang.szol("riaszt")
		"esemeny":
			var en_ := str(e["e"])
			_naplo_ir(Nyelv.t("n_esemeny") % [Nyelv.t("e_" + en_), Nyelv.t("ee_" + en_)], Rajz.NEON_R)
			Hang.szol("riaszt")
			_felirat(Nyelv.t("e_" + en_), Rajz.NEON_R, 1.6 / tempo)
		"vege":
			pass
	if e.has("s"):
		_lat = e["s"]
		if _hajo:
			_hajo.s = _lat
		for p in _panelek:
			p.queue_redraw()
		if t in ["mozog", "szint", "lo", "rabol", "ut", "robot", "menekul", "esemeny"]:
			await _var(0.55 / tempo)
	if _gyak:
		_gyak_esemeny(t)
	_aktiv_ki = -1


## várakozás az animációban; helyi játékban a szünet (szünetmenü, tipp) alatt nem megy tovább
func _var(mp: float) -> void:
	await get_tree().create_timer(maxf(mp, 0.01)).timeout
	while _megallitva():
		await get_tree().process_frame


func _felirat(s: String, szin: Color, ido: float) -> void:
	var l := Label.new()
	l.text = s
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", Rajz.fekete_betu)
	l.add_theme_font_size_override("font_size", 54)
	l.add_theme_color_override("font_color", szin)
	l.add_theme_constant_override("outline_size", 12)
	l.add_theme_color_override("font_outline_color", Color(0.02, 0.03, 0.1, 0.9))
	l.size = Vector2(1280, 160)
	l.position = Vector2(0, 180)
	l.pivot_offset = l.size / 2
	l.scale = Vector2(0.5, 0.5)
	l.modulate.a = 0.0
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	var tw := create_tween()
	tw.set_parallel()
	tw.tween_property(l, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "modulate:a", 1.0, 0.25)
	tw.chain().tween_interval(maxf(ido - 0.6, 0.2))
	tw.chain().tween_property(l, "modulate:a", 0.0, 0.3)
	await tw.finished
	l.queue_free()


# ── Üzenetek (gyors mondatok) ─────────────────────────────

func _cset_kuld(k: int) -> void:
	var ki := nezo
	if ki < 0 and mod != "helyi":
		ki = en
	if ki < 0 and not _emberek().is_empty():
		ki = _emberek()[0]
	if ki < 0:
		return
	var cel := _cset_kinek.selected - 1
	_cset_mutat(ki, k, cel)
	if mod != "helyi":
		Halo.kuld({"t": "cset", "i": ki, "k": k, "cel": cel})


func _cset_mutat(i: int, k: int, cel: int) -> void:
	if i < 0 or not jatek_fut or i >= a["jatekosok"].size():
		return
	var s := Nyelv.t("cs%d" % k)
	if cel >= 0:
		s = _jnev(cel) + ", " + s.left(1).to_lower() + s.substr(1)
	_naplo_ir("[b]%s:[/b] „%s”" % [_jnev(i), s], Rajz.szin(i).lightened(0.3))
	Hang.szol("kattint", 1.3)
	if i < _panelek.size():
		var b := Label.new()
		b.text = s
		b.add_theme_font_size_override("font_size", 14)
		b.add_theme_color_override("font_color", Rajz.TINTA)
		b.add_theme_stylebox_override("normal", _stilus(Color.WHITE, Rajz.szin(i), 12))
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.custom_minimum_size.x = 170
		var p: Control = _panelek[i]
		b.position = p.position + Vector2(10, 86)
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(b)
		var tw := create_tween()
		tw.tween_property(b, "position:y", b.position.y + 14, 2.4)
		tw.parallel().tween_property(b, "modulate:a", 0.0, 0.6).set_delay(1.8)
		tw.tween_callback(b.queue_free)


func _gep_beszelhet(i: int) -> bool:
	return mod != "vendeg" and i >= 0 and i < helyek.size() and helyek[i]["tipus"] == "gep"


func _cset_gep(i: int, k: int, cel: int) -> void:
	_cset_mutat(i, k, cel)
	if mod == "gazda":
		Halo.kuld({"t": "cset", "i": i, "k": k, "cel": cel})


# ── Fő ciklus ──────────────────────────────────────────────

func _process(delta: float) -> void:
	if mod == "vendeg" and Halo.aktiv:
		_gazda_csend += delta
		if _gazda_csend > 30.0:
			_fomenu(Nyelv.t("h_gazda"))
			return
	if mod == "gazda" and Halo.aktiv:
		_el_t += delta
		if _el_t > 4.0:
			_el_t = 0.0
			Halo.kuld({"t": "el"})
			for h in helyek:
				if h["tipus"] in ["tavoli", "kiesett"]:
					var az := str(h["azon"])
					_latott_gazda[az] = float(_latott_gazda.get(az, 0.0)) + 4.0
					if h["tipus"] == "tavoli" and jatek_fut and float(_latott_gazda[az]) > 30.0:
						h["tipus"] = "kiesett"
						_naplo_ir(Nyelv.t("n_kiesett") % h["nev"], Color("ff8a6a"))
	if not jatek_fut or _kozep == null:
		return
	# helyi játékban a szünetmenü és a tipp tényleg megállítja a játékot (gép, animáció, óra);
	# online a közös játék megy tovább, ott a menü csak megjelenik
	if _megallitva():
		return
	if a["nyertes"] == "":
		a["ido"] = float(a["ido"]) + delta
	if _anim:
		return
	if _gyak and not _gyak_sor.is_empty():
		if _gyak_tipp(str(_gyak_sor.pop_front())):
			return
	if _latott < a["naplo"].size():
		_anim = true
		_frissit()
		var e: Dictionary = a["naplo"][_latott]
		_latott += 1
		await _esemeny(e)
		_anim = false
		_frissit()
		# gyakorláskor az állapot-tipp azonnal jöjjön, mielőtt a játékos léphetne
		if _gyak and jatek_fut and _latott >= a["naplo"].size() and _gyak_sor.is_empty():
			_gyak_allapot()
		return
	if _ujra_frissit:
		_ujra_frissit = false
		_frissit()
	if _gyak and _gyak_allapot():
		return
	if a["nyertes"] != "":
		if not _vege_mutatva:
			_vege_mutatva = true
			_vege_kepernyo()
		return
	if mod == "vendeg":
		_auto_lepes(delta)
		return
	# gépi játékosok (egyenként, emberi tempóban)
	var var_ra := Szabaly.varunk(a)
	for i in var_ra:
		if _gepi(i):
			_gep_ido += delta
			var kell := (0.7 + randf() * 0.6 if str(a["fazis"]) == "terv" else 1.1) / float(Adat.beall["tempo"])
			if _gep_ido >= kell:
				_gep_ido = 0.0
				var lm := Szabaly.gep_lepes(a, i)
				_lep(i, lm)
			return
	_gep_ido = 0.0
	# több ember egy gépen: a következő embernek át kell adni a gépet
	if mod == "helyi" and _emberek().size() > 1 and _fedo == null:
		for i in var_ra:
			if _helyi_ember(i):
				if nezo != i:
					_atadas(i)
				return


func _auto_lepes(delta: float) -> void:
	if not _auto or en < 0 or not en in Szabaly.varunk(a):
		return
	_gep_ido += delta
	if _gep_ido < 0.3 or _kuldott_lepes == int(a["lepes"]):
		return
	_gep_ido = 0.0
	_kuldott_lepes = int(a["lepes"])
	_kuld_lepes(Szabaly.gep_lepes(a, en))


## eltakarja a képernyőt, amíg a következő játékos át nem veszi a gépet
func _atadas(i: int) -> void:
	nezo = -1
	_frissit()
	_fedo = ColorRect.new()
	(_fedo as ColorRect).color = Color("060a18")
	_fedo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_fedo)
	var v := _panel(_fedo, 520)
	_cimke(v, Nyelv.t("atadas") % _jnev(i), 30, true, true)
	_cimke(v, Nyelv.t("atadas_magyaraz"), 17)
	_fedo_gomb = _gomb(v, Nyelv.t("en_vagyok") % _jnev(i), func():
		_fedo.queue_free()
		_fedo = null
		nezo = i
		Hang.szol("csengo")
		_frissit())


func _vege_kepernyo() -> void:
	var ny: Array = a.get("nyertesek", []).map(func(x): return int(x))
	var sajat: int = en if mod != "helyi" else (_emberek()[0] if _emberek().size() == 1 else -1)
	Hang.szol("gyozelem" if sajat < 0 or sajat in ny else "vereseg")
	var uj_eremek: Array = []
	if _gyak:
		uj_eremek = Adat.gyakorlo_kesz()
	elif mod == "helyi":
		Adat.torol_mentes()
		if _emberek().size() == 1:
			uj_eremek = Adat.meccs_vege(a, _emberek()[0])
	else:
		uj_eremek = Adat.meccs_vege(a, en)
	var jatek := a
	await _var(1.2)
	if not jatek_fut or not is_same(a, jatek):
		return
	var f := ColorRect.new()
	f.color = Color(0.02, 0.03, 0.08, 0.9)
	f.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(f)
	_vege_fedo = f
	var v := _panel(f, 640)
	_cimke(v, Nyelv.t("vege_cim"), 40, true, true)
	var nevek: Array = ny.map(func(x): return _jnev(x))
	var gy := _cimke(v, (Nyelv.t("gyoz") % nevek[0]) if nevek.size() == 1 else (Nyelv.t("gyoz_tobb") % ", ".join(nevek)), 30, true, true)
	gy.add_theme_color_override("font_color", Rajz.ARANY)
	_cimke(v, Nyelv.t("eredmeny"), 18).add_theme_color_override("font_color", Rajz.HALVANY)
	var pont: Dictionary = a["eredmeny"].get("pont", {})
	var lovesz: Array = a["eredmeny"].get("lovesz", []).map(func(x): return int(x))
	var sorrend: Array = range(a["jatekosok"].size())
	sorrend.sort_custom(func(x, y): return int(pont.get(str(x), 0)) > int(pont.get(str(y), 0)))
	var g := GridContainer.new()
	g.columns = 4
	g.add_theme_constant_override("h_separation", 26)
	v.add_child(g)
	var hely := 0
	var elozo := -1
	for k in sorrend.size():
		var i: int = sorrend[k]
		var p := int(pont.get(str(i), 0))
		if p != elozo:
			hely = k + 1
			elozo = p
		_cimke(g, "%d." % hely, 22, false)
		var n := _cimke(g, _jnev(i), 22, false)
		n.add_theme_color_override("font_color", Rajz.szin(i).lightened(0.3))
		_cimke(g, Nyelv.t("k%d" % int(a["jatekosok"][i]["kar"])), 16, false).add_theme_color_override("font_color", Rajz.HALVANY)
		var pl := _cimke(g, "%d" % p, 22, false)
		pl.add_theme_color_override("font_color", Rajz.ARANY)
	if not lovesz.is_empty():
		_cimke(v, Nyelv.t("lovesz") % ", ".join(lovesz.map(func(x): return _jnev(x))), 17).add_theme_color_override("font_color", Rajz.PIROS)
	_cimke(v, Nyelv.t("jatekido") % _ido_szoveg(float(a["ido"])), 16)
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 14)
	v.add_child(h)
	if _gyak:
		_gomb(h, Nyelv.t("gy_igazi"), _uj_jatek_menu)
	elif mod != "vendeg":
		_gomb(h, Nyelv.t("ujra"), func():
			f.queue_free()
			_indit_uj())
	_gomb(h, Nyelv.t("fomenu"), _fomenu)
	_erem_toast(uj_eremek)


# ── Szünet, vissza-gomb ────────────────────────────────────

func _el(n: Node) -> bool:
	return n != null and is_instance_valid(n) and not n.is_queued_for_deletion()


## helyi játékban (gép ellen, egy gépen) a nyitott szünetmenü vagy tipp megállítja a játékot
func _megallitva() -> bool:
	return mod == "helyi" and jatek_fut and (_el(_szunet_fedo) or _el(_tipp_fedo))


## egyszerre csak egy szünetmenü lehet nyitva: ha már nyitva van, ez becsukja
func _szunet_menu() -> void:
	if _el(_szunet_fedo):
		_szunet_bezar()
		return
	var f := ColorRect.new()
	f.color = Color(0, 0, 0, 0.7)
	f.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(f)
	_szunet_fedo = f
	var v := _panel(f, 420)
	_cimke(v, Nyelv.t("szunet"), 30, true, true)
	if mod != "helyi":
		_cimke(v, Nyelv.t("szunet_online"), 15).add_theme_color_override("font_color", Rajz.HALVANY)
	_gomb(v, Nyelv.t("folytat"), _szunet_bezar)
	_gomb(v, Nyelv.t("szabaly"), func():
		if _el(_szunet_szabaly):
			return
		var r := ColorRect.new()
		r.color = Color(0, 0, 0, 0.85)
		r.set_anchors_preset(Control.PRESET_FULL_RECT)
		f.add_child(r)
		_szunet_szabaly = r
		var v2 := _panel(r, 900)
		v2.add_child(_szabaly_doboz(560))
		_gomb(v2, Nyelv.t("vissza"), func(): r.queue_free()))
	var z := _csuszka(float(Adat.beall["zene"]))
	_sor(v, Nyelv.t("zene"), z)
	z.value_changed.connect(func(x): Adat.beall["zene"] = x; Hang.hangero(); Adat.ment_beall())
	var hs := _csuszka(float(Adat.beall["hang"]))
	_sor(v, Nyelv.t("hangok"), hs)
	hs.value_changed.connect(func(x): Adat.beall["hang"] = x; Adat.ment_beall())
	_gomb(v, Nyelv.t("ment_kilep") if mod == "helyi" and not _gyak else Nyelv.t("kilep_jatek"), func():
		_mentes()
		_fomenu())


func _szunet_bezar() -> void:
	if _el(_szunet_fedo):
		_szunet_fedo.queue_free()
	_szunet_fedo = null
	_szunet_szabaly = null


func _unhandled_key_input(e: InputEvent) -> void:
	var k := e as InputEventKey
	if k and k.pressed and not k.echo and k.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		_vissza_gomb(false)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_vissza_gomb(true)


## Esc és az Android vissza-gombja: játékban a szünetmenü (ki-be), menüben egy képernyővel vissza,
## a főmenüben (csak Androidon) kilépés
func _vissza_gomb(android: bool) -> void:
	if _el(_tipp_fedo):
		_tipp_bezar()
		return
	if jatek_fut:
		if _el(_vege_fedo):
			_fomenu()
		elif _el(_szunet_szabaly):
			_szunet_szabaly.queue_free()
			_szunet_szabaly = null
		else:
			_szunet_menu()
		return
	if _vissza_cel.is_valid():
		_vissza_cel.call()
	elif android:
		get_tree().quit()


# ── Gyakorlójáték ──────────────────────────────────────────

## vezetett első játék egy gépi kalóz ellen: rögzített mag és fordulók, így a lapok és a gép lépései
## mindig ugyanazok (amíg a játékos is ugyanúgy lép); a tippek az állapotból és az eseményekből jönnek
func _gyakorlo() -> void:
	mod = "helyi"
	_gyak = true
	_gyak_ki = false
	_gyak_lattuk = {}
	_gyak_sor = ["start"]
	helyek = [{"tipus": "ember", "nev": Adat.nev(), "azon": "", "kar": 3},
		{"tipus": "gep", "nev": "Rex", "azon": "", "kar": 1}]
	_indit_uj()


## eseményből fakadó tippek (a lejátszott esemény után jönnek)
func _gyak_esemeny(t: String) -> void:
	var id := ""
	match t:
		"rablas":
			id = "rablas"
		"rabol":
			id = "zsakmany"
		"lo":
			id = "loves"
	if id != "" and not _gyak_lattuk.has(id) and not id in _gyak_sor:
		_gyak_sor.append(id)


## állapotból fakadó tippek (amikor minden esemény lement); igaz, ha most nyílt egy tipp
func _gyak_allapot() -> bool:
	if a["nyertes"] != "":
		return _gyak_tipp("vege")
	var sajat := 0 in Szabaly.varunk(a)
	match str(a["fazis"]):
		"terv":
			if sajat and (_gyak_tipp("lapok") or _gyak_tipp("program")):
				return true
			if sajat and Szabaly.kor_tipus(a) == "r" and _gyak_tipp("rejtett"):
				return true
			for c in a["kozos"]:
				if int(c["ki"]) == 0:
					return _gyak_tipp("kozos")
		"rablas":
			if sajat:
				return _gyak_tipp("valaszt")
	return false


func _gyak_tipp(id: String) -> bool:
	if _gyak_ki or _gyak_lattuk.has(id):
		return false
	_gyak_lattuk[id] = true
	_tipp_id = id
	var f := ColorRect.new()
	f.color = Color(0.01, 0.02, 0.06, 0.35)
	f.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(f)
	_tipp_fedo = f
	var m := MarginContainer.new()
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	m.add_theme_constant_override("margin_top", 112)
	m.add_theme_constant_override("margin_bottom", 12)
	f.add_child(m)
	var oszlop := VBoxContainer.new()
	var hely: String = GYAK_HELY.get(id, "lent")
	oszlop.alignment = BoxContainer.ALIGNMENT_BEGIN if hely == "fent" else (BoxContainer.ALIGNMENT_CENTER if hely == "kozep" else BoxContainer.ALIGNMENT_END)
	m.add_child(oszlop)
	var cc := CenterContainer.new()
	oszlop.add_child(cc)
	var p := PanelContainer.new()
	p.custom_minimum_size.x = 760
	var st := _stilus(Color(0.03, 0.07, 0.16, 0.96), Rajz.NEON_K, 18, 2, Color(Rajz.NEON_K, 0.35), 16)
	st.set_content_margin_all(18)
	p.add_theme_stylebox_override("panel", st)
	cc.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	p.add_child(v)
	var fej := _cimke(v, "%s  ·  %d / %d" % [Nyelv.t("gy_tipp"), GYAK_TIPPEK.find(id) + 1, GYAK_TIPPEK.size()], 14, true)
	fej.add_theme_color_override("font_color", Rajz.NEON_K)
	_cimke(v, Nyelv.t("gy_%s_c" % id), 28, true, true)
	var r := RichTextLabel.new()
	r.bbcode_enabled = true
	r.fit_content = true
	r.scroll_active = false
	r.custom_minimum_size.x = 720
	r.add_theme_font_size_override("normal_font_size", 18)
	r.add_theme_font_size_override("bold_font_size", 18)
	r.text = Nyelv.t("gy_" + id)
	v.add_child(r)
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 16)
	v.add_child(h)
	_gomb(h, Nyelv.t("gy_tovabb"), _tipp_bezar).custom_minimum_size.x = 200
	if id != "vege":
		_gomb(h, Nyelv.t("gy_ki"), func():
			_gyak_ki = true
			_gyak_sor = []
			_tipp_bezar())
	Hang.szol("csengo", 1.2)
	p.modulate.a = 0.0
	create_tween().tween_property(p, "modulate:a", 1.0, 0.25)
	return true


func _tipp_bezar() -> void:
	if _el(_tipp_fedo):
		_tipp_fedo.queue_free()
	_tipp_fedo = null


# ── Érmek ──────────────────────────────────────────────────

func _erem_nev(id: String) -> String:
	if id.length() == 2 and id.begins_with("k"):
		return Nyelv.t("er_kar") % Nyelv.t(id)
	return Nyelv.t("er_" + id)


func _erem_leiras(id: String) -> String:
	if id.length() == 2 and id.begins_with("k"):
		return Nyelv.t("erl_kar") % Nyelv.t(id)
	return Nyelv.t("erl_" + id)


func _erem_ikon(c: CanvasItem, p: Vector2, r: float, kesz: bool) -> void:
	var sz := Rajz.ARANY if kesz else Color(0.4, 0.45, 0.55, 0.6)
	if kesz:
		c.draw_circle(p, r + 3, Color(Rajz.ARANY, 0.25))
	c.draw_circle(p, r, sz.darkened(0.35))
	c.draw_circle(p, r - 3, sz)
	var pts := PackedVector2Array()
	for i in 10:
		pts.append(p + Vector2.from_angle(-PI / 2 + i * PI / 5) * ((r - 4) if i % 2 == 0 else (r - 4) * 0.45))
	c.draw_colored_polygon(pts, sz.darkened(0.5) if kesz else Color(0.2, 0.22, 0.3))


## felugró értesítés az újonnan megszerzett érmekről (jobb felül, egymás alatt)
func _erem_toast(ids: Array) -> void:
	for x in ids.size():
		var p := PanelContainer.new()
		p.add_theme_stylebox_override("panel", _stilus(Color(0.12, 0.09, 0.02, 0.95), Rajz.ARANY, 14, 2, Color(Rajz.ARANY, 0.4), 14))
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.z_index = 50
		p.custom_minimum_size = Vector2(340, 0)
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 10)
		p.add_child(h)
		var ikon := Control.new()
		ikon.custom_minimum_size = Vector2(34, 34)
		ikon.draw.connect(func(): _erem_ikon(ikon, Vector2(17, 17), 15, true))
		h.add_child(ikon)
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 0)
		h.add_child(v)
		_cimke(v, Nyelv.t("uj_erem"), 13, false).add_theme_color_override("font_color", Rajz.HALVANY)
		var n := _cimke(v, _erem_nev(str(ids[x])), 19, false)
		n.add_theme_font_override("font", Rajz.vastag_betu)
		n.add_theme_color_override("font_color", Rajz.ARANY)
		add_child(p)
		p.position = Vector2(1300, 16 + x * 74)
		var tw := create_tween()
		tw.tween_interval(0.4 + x * 0.5)
		tw.tween_callback(func(): Hang.szol("pont", 1.3))
		tw.tween_property(p, "position:x", 1280.0 - 356.0, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_interval(3.5)
		tw.tween_property(p, "modulate:a", 0.0, 0.5)
		tw.tween_callback(p.queue_free)


# ── Fejlesztői segédek ─────────────────────────────────────

## 960×720-as borító a launcherbe és a honlapra
func _borito() -> void:
	get_window().size = Vector2i(960, 720)
	get_window().content_scale_size = Vector2i(960, 720)
	var k := _uj_kepernyo()
	var cim := Label.new()
	cim.text = Nyelv.t("cim").to_upper()
	cim.add_theme_font_override("font", Rajz.fekete_betu)
	cim.add_theme_font_size_override("font_size", 92)
	cim.add_theme_color_override("font_color", Color.WHITE)
	cim.add_theme_constant_override("outline_size", 24)
	cim.add_theme_color_override("font_outline_color", Rajz.NEON_R.darkened(0.35))
	cim.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
	cim.add_theme_constant_override("shadow_offset_y", 8)
	cim.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cim.position = Vector2(0, 30)
	cim.size = Vector2(960, 130)
	k.add_child(cim)
	var al := Label.new()
	al.text = Nyelv.t("alcim")
	al.add_theme_font_override("font", Rajz.vastag_betu)
	al.add_theme_font_size_override("font_size", 26)
	al.add_theme_color_override("font_color", Rajz.NEON_K)
	al.add_theme_constant_override("outline_size", 8)
	al.add_theme_color_override("font_outline_color", Color(0.02, 0.03, 0.1))
	al.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	al.position = Vector2(0, 150)
	al.size = Vector2(960, 40)
	k.add_child(al)
	for n in 6:
		var j := Control.new()
		j.position = Vector2(130 + n * 140, 620)
		var i := n
		j.draw.connect(func(): Rajz.jelolo(j, Vector2.ZERO, 52, i, false, i))
		k.add_child(j)
	var lapok := ["lo", "rabol", "mozog", "robot", "ut"]
	for n in lapok.size():
		var l := Lap.new()
		l.l = lapok[n]
		l.size = Vector2(110, 144)
		l.pivot_offset = l.size / 2
		l.position = Vector2(220 + n * 110, 300 + absi(n - 2) * 22)
		l.rotation = deg_to_rad((n - 2) * 9)
		k.add_child(l)


## --kep=fajl.png [--asztal] [--lepes=N] [--n=fő] [--szabaly|--uj]: képernyőkép
func _kepernyokep(fajl: String, args: PackedStringArray) -> void:
	Adat.mappa = "user://proba_"
	if "--asztal" in args:
		var lepes := 40
		var db := 7
		for p in args:
			if p.begins_with("--lepes="):
				lepes = int(p.trim_prefix("--lepes="))
			if p.begins_with("--n="):
				db = int(p.trim_prefix("--n="))
		mod = "helyi"
		helyek = [{"tipus": "ember", "nev": "Anna", "azon": "", "kar": 0}]
		for n in db - 1:
			helyek.append({"tipus": "gep", "nev": GEP_NEVEK[n + 1], "azon": "", "kar": n + 1})
		seed(7)
		_indit_uj()
		var x := 0
		while x < lepes and a["nyertes"] == "":
			var v := Szabaly.varunk(a)
			if v.is_empty():
				break
			Szabaly.lep(a, v[0], Szabaly.gep_lepes(a, v[0]))
			x += 1
		# ha az én lépésem jön, ott álljunk meg (hogy a kezem/lehetőségeim látsszanak)
		while a["nyertes"] == "" and not 0 in Szabaly.varunk(a) and x < lepes + 40:
			var v := Szabaly.varunk(a)
			if v.is_empty():
				break
			Szabaly.lep(a, v[0], Szabaly.gep_lepes(a, v[0]))
			x += 1
		_latott = a["naplo"].size()
		_lat = Szabaly.pillanat(a)
		nezo = 0
		_asztal()
		_frissit()
	elif "--borito" in args:
		_borito()
	elif "--szabaly" in args:
		_szabaly_menu()
	elif "--uj" in args:
		_uj_jatek_menu()
	else:
		_fomenu()
	await get_tree().create_timer(3.5).timeout
	get_viewport().get_texture().get_image().save_png(fajl)
	get_tree().quit()


## --proba-helyi: két ember egy gépen + négy gép; az emberek lépéseit a felület útján teszi meg a próba
func _helyi_proba() -> void:
	Adat.mappa = "user://proba_h_"
	Adat.beall["tempo"] = 4.0
	mod = "helyi"
	helyek = [{"tipus": "ember", "nev": "Anna", "azon": "", "kar": -1}, {"tipus": "ember", "nev": "Bence", "azon": "", "kar": -1}]
	for n in 4:
		helyek.append({"tipus": "gep", "nev": GEP_NEVEK[n + 2], "azon": ""})
	_indit_uj()
	var fedok := 0
	var t := 0.0
	var fazisok := {}
	while t < 400.0 and not _vege_mutatva:
		await get_tree().create_timer(0.12).timeout
		t += 0.12
		if _fedo != null and _fedo_gomb != null:
			fedok += 1
			_fedo_gomb.pressed.emit()
			continue
		if not _en_lepek() or _anim:
			continue
		var lm := Szabaly.gep_lepes(a, nezo)
		var fazis := str(a["fazis"])
		if not fazisok.has(fazis):
			fazisok[fazis] = true
			get_viewport().get_texture().get_image().save_png("user://proba_%s.png" % fazis)
		if str(lm.get("t", "")) == "kijatsz":
			_rejt = bool(lm.get("rejt", false))
		_lepes_kuld(lm)
	await get_tree().create_timer(2.5).timeout
	get_viewport().get_texture().get_image().save_png("user://proba_vege.png")
	print("[proba-helyi] vege: ", a.get("nyertes", "?"), " pontok=", a.get("eredmeny", {}).get("pont", {}), " lepes=", a.get("lepes", -1),
		" atadasok=", fedok, " ido=", int(t), " fazisok=", fazisok.keys())
	get_tree().quit()


## --proba-gazda=KOD / --proba-vendeg=KOD (--jelzo=ws://127.0.0.1:27031): két példány önjáró online meccse
func _halo_proba(kod: String, gazda: bool) -> void:
	Adat.mappa = "user://proba_%s_" % ("g" if gazda else "v")
	Adat.beall["azon"] = "proba_" + ("g" if gazda else "v")
	Adat.beall["nev"] = "Gazda" if gazda else "Vendeg"
	Adat.beall["tempo"] = 3.0
	_auto = true
	if gazda:
		await _szoba_nyit(kod)
		while helyek.size() < 2 or not bool(helyek[1].get("kulcs", false)):
			await get_tree().create_timer(0.5).timeout
		for n in 4:
			helyek.append({"tipus": "gep", "nev": GEP_NEVEK[n + 2], "azon": "", "kulcs": true})
		_indit_uj()
	else:
		await get_tree().create_timer(2.0).timeout
		_csatlakozas(kod)
	var t := 0.0
	while t < 300.0:
		await get_tree().create_timer(1.0).timeout
		t += 1.0
		if jatek_fut and a.get("nyertes", "") != "" and not _anim and _latott >= a["naplo"].size():
			break
	print("[proba] ", "gazda" if gazda else "vendeg", " vege: ", a.get("nyertes", "?"), " lepes=", a.get("lepes", -1),
		" pontok=", a.get("eredmeny", {}).get("pont", {}), " en=", en)
	get_tree().quit()
