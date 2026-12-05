extends Node
## Beállítások, statisztika, érmek és mentés (user://).
## Minden írás atomikus: előbb egy .tmp fájlba írunk, a régi változat .bak lesz, aztán az új a helyére kerül.
## Olvasáskor, ha a fő fájl hiányzik vagy sérült, a .bak-ot vesszük elő.

var mappa := "user://"
var beall := {"nev": "", "nyelv": "", "zene": 0.45, "hang": 0.8, "teljes": false,
	"azon": "", "tempo": 1.0, "gyak_kesz": false, "gyak_nem": false}
var stat := {}
const STAT_ALAP := {"jatszott": 0, "nyert": 0, "penz": 0, "legtobb": 0, "lovesek": 0, "lovesz": 0, "ido": 0.0,
	"nk0": 0, "nk1": 0, "nk2": 0, "nk3": 0, "nk4": 0, "nk5": 0, "gyak": 0}

## érmek (csak díszítés): mind egy statisztikai értékhez kötött küszöb; „karok” = hány karakterrel nyert már
const EREMEK := [
	{"id": "gyakorlo", "s": "gyak", "n": 1},
	{"id": "elso", "s": "nyert", "n": 1},
	{"id": "veteran", "s": "jatszott", "n": 10},
	{"id": "gazdag", "s": "legtobb", "n": 3000},
	{"id": "lovesz", "s": "lovesz", "n": 3},
	{"id": "kincstar", "s": "penz", "n": 20000},
	{"id": "k0", "s": "nk0", "n": 1},
	{"id": "k1", "s": "nk1", "n": 1},
	{"id": "k2", "s": "nk2", "n": 1},
	{"id": "k3", "s": "nk3", "n": 1},
	{"id": "k4", "s": "nk4", "n": 1},
	{"id": "k5", "s": "nk5", "n": 1},
	{"id": "legenyseg", "s": "karok", "n": 6},
]


func _ready() -> void:
	betolt()


func betolt() -> void:
	var b := _olvas("beallitas.json")
	for k in beall:
		if b.has(k) and (typeof(b[k]) == typeof(beall[k]) or (typeof(beall[k]) in [TYPE_INT, TYPE_FLOAT] and typeof(b[k]) in [TYPE_INT, TYPE_FLOAT])):
			beall[k] = type_convert(b[k], typeof(beall[k]))
	if not beall["nyelv"] in Nyelv.NYELVEK:
		var n := OS.get_locale_language()
		beall["nyelv"] = n if n in Nyelv.NYELVEK else "en"
	if beall["azon"] == "":
		beall["azon"] = "%08x%08x" % [randi(), randi()]
		ment_beall()
	Nyelv.aktualis = beall["nyelv"]
	stat = STAT_ALAP.duplicate()
	var s := _olvas("statisztika.json")
	for k in stat:
		if s.has(k) and typeof(s[k]) in [TYPE_INT, TYPE_FLOAT] and is_finite(float(s[k])):
			stat[k] = maxf(float(s[k]), 0.0)


## a játékos neve: amit beírt (átírható a Beállításokban és az Új játék menüben); ha nem írt semmit,
## a fiókja neve (a launcher vagy a honlap belépése adja); végső esetben „Játékos”
func nev() -> String:
	var n: String = str(beall["nev"]).strip_edges()
	if n != "":
		return n
	if Fiok.nev.strip_edges() != "":
		return Fiok.nev.strip_edges().left(16)
	return Nyelv.t("jatekos")


# ── Fájlok ─────────────────────────────────────────────────

func _olvas(f: String) -> Dictionary:
	var p := mappa + f
	for jelolt in [p, p + ".bak"]:
		if not FileAccess.file_exists(jelolt):
			continue
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(jelolt))
		if d is Dictionary:
			return d
	return {}


## atomikus írás: f.tmp → (f → f.bak) → f; igazat ad, ha sikerült
func _ir(f: String, d: Dictionary) -> bool:
	var p := mappa + f
	var tmp := p + ".tmp"
	var fa := FileAccess.open(tmp, FileAccess.WRITE)
	if fa == null:
		return false
	fa.store_string(JSON.stringify(d))
	fa.flush()
	var ok := fa.get_error() == OK
	fa.close()
	if not ok:
		DirAccess.remove_absolute(tmp)
		return false
	if FileAccess.file_exists(p):
		if FileAccess.file_exists(p + ".bak"):
			DirAccess.remove_absolute(p + ".bak")
		DirAccess.rename_absolute(p, p + ".bak")
	return DirAccess.rename_absolute(tmp, p) == OK


func _torol(f: String) -> void:
	for x in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(mappa + f + x):
			DirAccess.remove_absolute(mappa + f + x)


func ment_beall() -> void:
	_ir("beallitas.json", beall)


# ── Statisztika és érmek ───────────────────────────────────

## a meccs végén, az „én” szemszögéből; visszaadja az újonnan megszerzett érmeket
func meccs_vege(a: Dictionary, en: int) -> Array:
	if en < 0 or en >= a["jatekosok"].size():
		return []
	var elotte := eremek()
	var p := int(a["eredmeny"].get("pont", {}).get(str(en), 0))
	stat["jatszott"] += 1
	if en in a.get("nyertesek", []).map(func(x): return int(x)):
		stat["nyert"] += 1
		var kar := int(a["jatekosok"][en].get("kar", -1))
		if kar >= 0 and kar < 6:
			stat["nk%d" % kar] += 1
	stat["penz"] += p
	stat["legtobb"] = maxf(float(stat["legtobb"]), p)
	stat["lovesek"] += 6 - int(a["jatekosok"][en]["lovedek"])
	if en in a["eredmeny"].get("lovesz", []).map(func(x): return int(x)):
		stat["lovesz"] += 1
	stat["ido"] += float(a.get("ido", 0.0))
	_ir("statisztika.json", stat)
	return _uj_eremek(elotte)


## a gyakorlójáték végigjátszva
func gyakorlo_kesz() -> Array:
	var elotte := eremek()
	stat["gyak"] = 1
	_ir("statisztika.json", stat)
	if not bool(beall["gyak_kesz"]):
		beall["gyak_kesz"] = true
		ment_beall()
	return _uj_eremek(elotte)


func _uj_eremek(elotte: Array) -> Array:
	return eremek().filter(func(x): return not x in elotte)


## egy érem állása: [jelenlegi érték, cél]
func erem_allas(e: Dictionary) -> Array:
	var ert := 0.0
	if str(e["s"]) == "karok":
		for k in 6:
			if float(stat.get("nk%d" % k, 0)) > 0:
				ert += 1
	else:
		ert = float(stat.get(str(e["s"]), 0))
	return [ert, float(e["n"])]


## a megszerzett érmek azonosítói
func eremek() -> Array:
	var r: Array = []
	for e in EREMEK:
		var al := erem_allas(e)
		if al[0] >= al[1]:
			r.append(e["id"])
	return r


func stat_torol() -> void:
	stat = STAT_ALAP.duplicate()
	_ir("statisztika.json", stat)


# ── A félbehagyott helyi játék ─────────────────────────────

func ment_jatek(mentes: Dictionary) -> void:
	_ir("mentes.json", mentes)


func mentett_jatek() -> Dictionary:
	var d := _olvas("mentes.json")
	if not _jo_mentes(d):
		# a fő fájl lehet épp, de hibás szerkezetű: próbáljuk a tartalékot
		var bak: Variant = JSON.parse_string(FileAccess.get_file_as_string(mappa + "mentes.json.bak")) \
			if FileAccess.file_exists(mappa + "mentes.json.bak") else null
		if bak is Dictionary and _jo_mentes(bak):
			return bak
		return {}
	return d


## a mentés szerkezetének (típusainak) ellenőrzése, hogy egy sérült fájl ne döntse el a játékot
static func _jo_mentes(d: Dictionary) -> bool:
	if not (d.get("a") is Dictionary and d.get("helyek") is Array):
		return false
	var a: Dictionary = d["a"]
	for k in ["jatekosok", "vonat", "fordulok", "sorrend", "kozos", "naplo", "nyertesek"]:
		if not a.get(k) is Array:
			return false
	for k in ["robot", "fordulo", "kezdo", "kor", "hely", "vegre", "rng", "lepes"]:
		if not typeof(a.get(k)) in [TYPE_INT, TYPE_FLOAT]:
			return false
	if not a.get("fazis") is String or str(a.get("nyertes", "x")) != "":
		return false
	var n: int = a["jatekosok"].size()
	if n < 2 or n > 6 or d["helyek"].size() != n or a["vonat"].is_empty() or a["fordulok"].is_empty():
		return false
	for j in a["jatekosok"]:
		if not j is Dictionary:
			return false
		for k in ["kez", "pakli", "zsak"]:
			if not j.get(k) is Array:
				return false
		for k in ["kar", "k", "lovedek", "kapott"]:
			if not typeof(j.get(k)) in [TYPE_INT, TYPE_FLOAT]:
				return false
		if not (int(j["k"]) >= 0 and int(j["k"]) < a["vonat"].size()):
			return false
	for h in d["helyek"]:
		if not (h is Dictionary and h.get("tipus") is String):
			return false
	for m in a["vonat"]:
		if not (m is Dictionary and m.get("bent") is Array and m.get("fent") is Array):
			return false
	return true


func torol_mentes() -> void:
	_torol("mentes.json")
