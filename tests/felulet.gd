extends SceneTree
## A felület próbái (szünet, Esc/vissza-gomb, atomikus mentés, gyakorlójáték), fej nélkül:
##   godot --headless --audio-driver Dummy --path . -s res://tests/felulet.gd
## Az adatokat user://teszt_* fájlokba írja (a valódi mentéshez nem nyúl), és a végén letörli.

var hibak := 0
var adat: Node
var main: Control


func ell(felt: bool, uz: String) -> void:
	if not felt:
		hibak += 1
		print("HIBA: ", uz)


func varj(mp: float) -> void:
	await create_timer(mp).timeout


func _initialize() -> void:
	await process_frame
	adat = root.get_node("Adat")
	adat.mappa = "user://teszt_"
	_takarit()
	adat.stat = adat.STAT_ALAP.duplicate()
	adat.beall["tempo"] = 4.0
	adat.beall["gyak_kesz"] = false
	_mentes_teszt()
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await _szunet_teszt()
	await _esc_teszt()
	await _gyakorlo_teszt()
	print("felület-hibák: ", hibak)
	main._fomenu()
	_takarit()
	quit(1 if hibak > 0 else 0)


func _takarit() -> void:
	var d := DirAccess.open("user://")
	if d == null:
		return
	for f in d.get_files():
		if f.begins_with("teszt_"):
			d.remove(f)


# ── Atomikus mentés ────────────────────────────────────────

func _mentes_teszt() -> void:
	ell(adat._ir("x.json", {"v": 1}), "első írás")
	ell(adat._ir("x.json", {"v": 2}), "második írás")
	ell(int(adat._olvas("x.json").get("v", 0)) == 2, "az új változat olvasható")
	ell(FileAccess.file_exists("user://teszt_x.json.bak"), "van tartalék (.bak)")
	ell(not FileAccess.file_exists("user://teszt_x.json.tmp"), "nem marad .tmp")
	# félbeszakadt írás: sérült fő fájl → a tartalékból olvasunk
	var f := FileAccess.open("user://teszt_x.json", FileAccess.WRITE)
	f.store_string("{\"v\": 3, ")
	f.close()
	ell(int(adat._olvas("x.json").get("v", 0)) == 1, "sérült fájlnál a .bak jön")
	# a fő fájl hiányzik (az átnevezés előtt állt le): szintén a .bak
	DirAccess.remove_absolute("user://teszt_x.json")
	ell(int(adat._olvas("x.json").get("v", 0)) == 1, "hiányzó fájlnál a .bak jön")
	adat._torol("x.json")
	# a mentett játék szerkezeti ellenőrzése
	var js := [{"nev": "A", "kar": 0}, {"nev": "B", "gep": true, "kar": 1}]
	var jo := {"a": Szabaly.uj(js, 5), "helyek": [{"tipus": "ember", "nev": "A"}, {"tipus": "gep", "nev": "B"}]}
	adat.ment_jatek(jo)
	ell(not adat.mentett_jatek().is_empty(), "jó mentés betölthető")
	adat.ment_jatek({"a": {"jatekosok": "rossz"}, "helyek": []})
	var vissza: Dictionary = adat.mentett_jatek()
	ell(not vissza.is_empty() and vissza["a"]["jatekosok"] is Array, "hibás szerkezetű mentésnél a tartalék jön")
	adat.torol_mentes()
	adat.ment_jatek({"a": {"jatekosok": [], "vonat": 7}, "helyek": "x"})
	ell(adat.mentett_jatek().is_empty(), "hibás mentés tartalék nélkül: nincs folytatás")
	ell(not FileAccess.file_exists("user://teszt_mentes.json.bak") or adat.mentett_jatek().is_empty(), "nincs összeomlás")
	adat.torol_mentes()
	ell(not FileAccess.file_exists("user://teszt_mentes.json") and not FileAccess.file_exists("user://teszt_mentes.json.bak"), "a törlés a tartalékot is viszi")
	# beállítások: rossz típusú értékek nem kerülnek be
	var regi_beall: Dictionary = adat.beall.duplicate()
	adat._ir("beallitas.json", {"zene": "hangos", "tempo": 1.5, "teljes": "igen", "nyelv": 42, "azon": "abc"})
	adat.betolt()
	ell(typeof(adat.beall["zene"]) == TYPE_FLOAT and is_equal_approx(adat.beall["zene"], float(regi_beall["zene"])), "rossz típusú zene kimarad")
	ell(is_equal_approx(adat.beall["tempo"], 1.5), "a jó tempó betöltődik")
	ell(adat.beall["teljes"] is bool, "a teljes képernyő bool marad")
	ell(adat.beall["nyelv"] in ["hu", "en"], "a nyelv érvényes")
	adat._ir("statisztika.json", {"jatszott": "sok", "nyert": [1], "penz": 500})
	adat.betolt()
	ell(adat.stat["jatszott"] == 0.0 and adat.stat["nyert"] == 0.0 and adat.stat["penz"] == 500.0, "a statisztika típusellenőrzése")
	adat.beall = regi_beall
	adat.beall["tempo"] = 4.0
	adat.stat = adat.STAT_ALAP.duplicate()


# ── Szünet: helyben tényleg megáll ─────────────────────────

func _szunet_teszt() -> void:
	main.mod = "helyi"
	main.helyek = [{"tipus": "gep", "nev": "G1", "azon": "", "kar": 0}, {"tipus": "gep", "nev": "G2", "azon": "", "kar": 1}]
	main._gyak = false
	main._indit_uj()
	await varj(2.5)
	ell(int(main.a["lepes"]) > 0, "a gépek lépnek (szünet nélkül)")
	main._szunet_menu()
	await process_frame
	var lepes := int(main.a["lepes"])
	var latott: int = main._latott
	var ido := float(main.a["ido"])
	await varj(3.0)
	ell(int(main.a["lepes"]) == lepes, "szünetben a gép nem lép (%d → %d)" % [lepes, int(main.a["lepes"])])
	ell(main._latott == latott, "szünetben az események lejátszása áll")
	ell(is_equal_approx(float(main.a["ido"]), ido), "szünetben az óra áll")
	# online a közös játék nem áll meg
	main.mod = "gazda"
	ell(not main._megallitva(), "online a szünetmenü nem állítja meg a játékot")
	main.mod = "helyi"
	main._szunet_bezar()
	await varj(2.5)
	ell(int(main.a["lepes"]) > lepes, "a szünet után a gép újra lép")
	# az átadásos ablak, a szünet és a végeredmény a főmenübe lépéskor eltűnik
	main._szunet_menu()
	main._fomenu()
	await process_frame
	ell(_fedo_db() == 0, "a főmenüben nem marad ablak")


func _fedo_db() -> int:
	var n := 0
	for c in main.get_children():
		if c is ColorRect and not c.is_queued_for_deletion():
			n += 1
	return n


func _esc() -> void:
	var e := InputEventKey.new()
	e.keycode = KEY_ESCAPE
	e.physical_keycode = KEY_ESCAPE
	e.pressed = true
	root.push_input(e)
	var f := InputEventKey.new()
	f.keycode = KEY_ESCAPE
	f.physical_keycode = KEY_ESCAPE
	f.pressed = false
	root.push_input(f)


# ── Esc és vissza-gomb ─────────────────────────────────────

func _esc_teszt() -> void:
	ell(not quit_on_go_back, "az Android vissza-gomb nem lép ki magától")
	main.mod = "helyi"
	main.helyek = [{"tipus": "gep", "nev": "G1", "azon": "", "kar": 0}, {"tipus": "gep", "nev": "G2", "azon": "", "kar": 1}]
	main._indit_uj()
	await process_frame
	_esc()
	await process_frame
	ell(_fedo_db() == 1 and main._el(main._szunet_fedo), "Esc: kinyílik a szünetmenü")
	_esc()
	await process_frame
	ell(_fedo_db() == 0, "a második Esc becsukja (nem halmoz): %d ablak" % _fedo_db())
	for x in 5:
		_esc()
		await process_frame
	ell(_fedo_db() == 1, "páratlan számú Esc után pontosan egy szünetmenü")
	# a szabálylap a szünetmenüben: Esc előbb azt csukja be
	main._vissza_gomb(false)
	main._szunet_menu()
	await process_frame
	main._szunet_szabaly = ColorRect.new()
	main._szunet_fedo.add_child(main._szunet_szabaly)
	_esc()
	await process_frame
	ell(main._el(main._szunet_fedo) and not main._el(main._szunet_szabaly), "Esc: előbb a szabálylap csukódik")
	main._szunet_bezar()
	# Android vissza: játékban szünet, menüben egy képernyővel vissza
	main.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await process_frame
	ell(main._el(main._szunet_fedo), "vissza-gomb játékban: szünetmenü")
	main._fomenu()
	main._stat_menu()
	ell(main._vissza_cel.is_valid(), "a statisztikából van hová visszalépni")
	main.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await process_frame
	ell(not main._vissza_cel.is_valid() and not main.jatek_fut, "vissza-gomb a menüben: főmenü")


# ── Gyakorlójáték végig ────────────────────────────────────

func _gyakorlo_egyszer() -> Dictionary:
	main._gyakorlo()
	ell(int(main.a["kezdo"]) == 0, "a gyakorlásban a játékos kezd")
	ell(main.a["fordulok"].size() == 3, "három forduló")
	var tippek: Array = []
	var t := 0.0
	while t < 600.0 and not main._el(main._vege_fedo):
		await varj(0.05)
		t += 0.05
		if main._el(main._tipp_fedo):
			tippek.append(main._tipp_id)
			main._tipp_bezar()
			continue
		if main._en_lepek() and main._latott >= main.a["naplo"].size():
			main._lepes_kuld(Szabaly.gep_lepes(main.a, main.nezo))
	return {"tippek": tippek, "pont": main.a.get("eredmeny", {}).get("pont", {}), "lepes": int(main.a["lepes"]), "t": t}


func _gyakorlo_teszt() -> void:
	Engine.time_scale = 4.0
	adat.torol_mentes()
	var r1 := await _gyakorlo_egyszer()
	print("gyakorlás: tippek=", r1["tippek"], " pontok=", r1["pont"], " lépés=", r1["lepes"])
	ell(main._el(main._vege_fedo), "a gyakorlójáték végigér")
	for id in ["start", "lapok", "program", "kozos", "rablas", "valaszt", "zsakmany", "vege"]:
		ell(id in r1["tippek"], "a(z) %s tipp megjelent" % id)
	ell(r1["tippek"].size() >= 8 and r1["tippek"].size() <= 10, "6–10 lépéses gyakorlás")
	ell(r1["tippek"][0] == "start", "az első tipp az üdvözlés")
	ell(adat.stat["gyak"] == 1.0 and "gyakorlo" in adat.eremek(), "a gyakorlás érme megvan")
	ell(bool(adat.beall["gyak_kesz"]), "a gyakorlás készre jelölve")
	ell(adat.stat["jatszott"] == 0.0, "a gyakorlás nem számít a statisztikába")
	ell(not FileAccess.file_exists("user://teszt_mentes.json"), "a gyakorlás nem ment")
	# ugyanazok a lépések → ugyanaz a játék (rögzített mag)
	main._fomenu()
	var r2 := await _gyakorlo_egyszer()
	ell(r2["pont"] == r1["pont"] and r2["lepes"] == r1["lepes"], "a gyakorlás determinisztikus")
	# kikapcsolt tippekkel is végigmegy
	main._fomenu()
	main._gyakorlo()
	main._gyak_ki = true
	main._tipp_bezar()
	var t := 0.0
	while t < 600.0 and not main._el(main._vege_fedo):
		await varj(0.05)
		t += 0.05
		ell(not main._el(main._tipp_fedo), "kikapcsolt tippeknél nincs tipp")
		if main._en_lepek() and main._latott >= main.a["naplo"].size():
			main._lepes_kuld(Szabaly.gep_lepes(main.a, main.nezo))
	ell(main._el(main._vege_fedo), "tippek nélkül is végigér")
	Engine.time_scale = 1.0
