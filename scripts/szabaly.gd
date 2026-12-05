class_name Szabaly
extends RefCounted
## ÉGI FOSZTOGATÓK – a szabálymotor. Az állapot egy JSON-ba írható szótár; a véletlen a saját LCG-je.
##
## A teherhajó modulok sora: a 0. a híd (elöl), a többi mögötte. Minden modulnak van belseje (f = false)
## és külső burka (f = true, űrséta). A forduló két fázisa:
##   terv   – sorban mindenki kijátszik egy akciólapot a közös paklira (vagy húz 3 lapot);
##   rablas – a közös pakli lapjai sorban végrehajtódnak; a lap gazdája választ a lehetőségek közül.

const MIN_JATEKOS := 2
const MAX_JATEKOS := 6
const KEZ := 6
const LOVEDEK := 6
const SEMLEGES := 13
const FORDULOK := 5

## a saját 10 lapos pakli
const ALAP_PAKLI := ["mozog", "mozog", "szint", "szint", "lo", "lo", "rabol", "rabol", "ut", "robot"]

## zsákmány: kristály (értéke rejtett), energiacella (500), széf (1000)
const CELLA := 500
const SZEF := 1000
const KRISTALYOK := [250, 250, 250, 250, 300, 300, 350, 400, 450, 500]

## a modulok berendezése: [kristály, energiacella] a belsejében
const MODULOK := [[3, 0], [1, 1], [2, 1], [4, 0], [0, 2], [1, 2], [2, 0], [3, 1]]

## karakterek – mind saját: 0 Kira, 1 Bruno, 2 Zéta, 3 Volt, 4 Mira, 5 Oszi
const KARAKTEREK := 6

## fordulókártyák: kör-típusok: n = nyílt, r = rejtett (képpel lefelé), d = dupla (két lépés egymás után),
## f = fordított sorrend. A végén egy esemény.
const FORD_KIS := [
	{"k": ["n", "r", "n", "n"], "e": "meteor"},
	{"k": ["n", "n", "r", "n", "n"], "e": "gravitacio"},
	{"k": ["n", "d", "n"], "e": ""},
	{"k": ["n", "r", "d", "n"], "e": "riasztas"},
	{"k": ["n", "n", "f", "n"], "e": "veszfek"},
	{"k": ["r", "n", "r", "n"], "e": "csempesz"},
	{"k": ["n", "n", "n", "f"], "e": "lazadas"},
]
const FORD_NAGY := [
	{"k": ["n", "r", "n"], "e": "meteor"},
	{"k": ["n", "n", "r", "n"], "e": "gravitacio"},
	{"k": ["n", "d"], "e": ""},
	{"k": ["r", "n", "n"], "e": "riasztas"},
	{"k": ["n", "f", "n"], "e": "veszfek"},
	{"k": ["n", "r", "r"], "e": "csempesz"},
	{"k": ["n", "n", "f"], "e": "lazadas"},
]
## az utolsó forduló: dokkolás az állomáson
const FORD_VEG := [
	{"k": ["n", "n", "r", "f"], "e": "valtsag"},
	{"k": ["n", "r", "n", "n"], "e": "bosszu"},
	{"k": ["n", "d", "r"], "e": "dokkolas"},
]


# ── Véletlen ───────────────────────────────────────────────

static func _rnd(a: Dictionary) -> float:
	var r := int(a["rng"])
	r = (r * 48271) % 2147483647
	if r <= 0:
		r += 2147483646
	a["rng"] = r
	return float(r) / 2147483647.0


static func _rnd_int(a: Dictionary, n: int) -> int:
	return mini(int(_rnd(a) * n), n - 1)


static func _kever(a: Dictionary, t: Array) -> void:
	for i in range(t.size() - 1, 0, -1):
		var k := _rnd_int(a, i + 1)
		var x = t[i]
		t[i] = t[k]
		t[k] = x


static func _kristaly(a: Dictionary) -> Dictionary:
	return {"t": "kristaly", "v": KRISTALYOK[_rnd_int(a, KRISTALYOK.size())]}


# ── Új játék ───────────────────────────────────────────────

## jatekosok: [{nev, gep, kar}]; fordulok: ha nem üres, ezek a fordulókártyák (a gyakorlójátékhoz)
static func uj(jatekosok: Array, mag: int, fordulok: Array = []) -> Dictionary:
	var n := jatekosok.size()
	var a := {
		"jatekosok": [], "vonat": [], "robot": 0, "fordulok": [], "fordulo": 0, "kezdo": 0,
		"fazis": "terv", "kor": 0, "sorrend": [], "hely": 0, "dupla": 0, "kozos": [], "vegre": 0,
		"semleges": SEMLEGES, "rng": absi(mag) % 2147483646 + 1, "naplo": [], "lepes": 0, "ido": 0.0,
		"nyertes": "", "nyertesek": [], "eredmeny": {},
	}
	# a hajó: híd + legalább 3 modul
	var modul_db := maxi(n, 3)
	var tipusok: Array = range(MODULOK.size())
	_kever(a, tipusok)
	a["vonat"].append({"bent": [{"t": "szef", "v": SZEF}], "fent": []})
	for m in modul_db:
		var t: Array = MODULOK[tipusok[m % tipusok.size()]]
		var bent: Array = []
		for x in t[0]:
			bent.append(_kristaly(a))
		for x in t[1]:
			bent.append({"t": "cella", "v": CELLA})
		a["vonat"].append({"bent": bent, "fent": []})
	var utolso: int = a["vonat"].size() - 1
	for i in n:
		var j: Dictionary = jatekosok[i]
		a["jatekosok"].append({
			"nev": str(j["nev"]), "gep": bool(j.get("gep", false)), "kar": int(j.get("kar", i % KARAKTEREK)),
			"k": utolso if i % 2 == 0 else utolso - 1, "f": false,
			"pakli": ALAP_PAKLI.duplicate(), "kez": [], "zsak": [{"t": "kristaly", "v": 250}],
			"lovedek": LOVEDEK, "kapott": 0, "elso": true, "kesz": false,
		})
	# fordulókártyák
	var kis := n <= 4
	var lista: Array = (FORD_KIS if kis else FORD_NAGY).duplicate(true)
	_kever(a, lista)
	for x in FORDULOK - 1:
		a["fordulok"].append(lista[x])
	a["fordulok"].append(FORD_VEG[_rnd_int(a, FORD_VEG.size())].duplicate(true))
	if not fordulok.is_empty():
		a["fordulok"] = fordulok.duplicate(true)
	a["kezdo"] = _rnd_int(a, n)
	_fordulo_indul(a)
	return a


## a JSON-oda-vissza után a számok floatok lesznek – visszaalakítás
static func normalizal(a: Dictionary) -> Dictionary:
	for k in ["robot", "fordulo", "kezdo", "kor", "hely", "dupla", "vegre", "semleges", "rng", "lepes"]:
		if a.has(k):
			a[k] = int(a[k])
	for j in a["jatekosok"]:
		for k in ["kar", "k", "lovedek", "kapott"]:
			j[k] = int(j[k])
		for z in j["zsak"]:
			z["v"] = int(z["v"])
	for m in a["vonat"]:
		for sz in ["bent", "fent"]:
			for z in m[sz]:
				z["v"] = int(z["v"])
	a["sorrend"] = a["sorrend"].map(func(x): return int(x))
	for c in a["kozos"]:
		c["ki"] = int(c["ki"])
	a["nyertesek"] = a["nyertesek"].map(func(x): return int(x))
	return a


# ── Lekérdezések ───────────────────────────────────────────

static func n_jatekos(a: Dictionary) -> int:
	return a["jatekosok"].size()


static func fordulo(a: Dictionary) -> Dictionary:
	return a["fordulok"][mini(int(a["fordulo"]), a["fordulok"].size() - 1)]


static func kor_tipus(a: Dictionary) -> String:
	var k: Array = fordulo(a)["k"]
	return str(k[mini(int(a["kor"]), k.size() - 1)])


## kire várunk
static func varunk(a: Dictionary) -> Array:
	if a["nyertes"] != "":
		return []
	match str(a["fazis"]):
		"terv":
			if int(a["hely"]) < a["sorrend"].size():
				return [int(a["sorrend"][int(a["hely"])])]
		"rablas":
			if int(a["vegre"]) < a["kozos"].size():
				return [int(a["kozos"][int(a["vegre"])]["ki"])]
	return []


static func helyen(a: Dictionary, k: int, f: bool, kiveve := -1) -> Array:
	var r: Array = []
	for i in n_jatekos(a):
		var j: Dictionary = a["jatekosok"][i]
		if i != kiveve and int(j["k"]) == k and bool(j["f"]) == f:
			r.append(i)
	return r


static func zsak_ertek(j: Dictionary) -> int:
	var s := 0
	for z in j["zsak"]:
		s += int(z["v"])
	return s


static func hely_ertek(a: Dictionary, k: int, f: bool) -> int:
	var s := 0
	for z in a["vonat"][k]["fent" if f else "bent"]:
		s += int(z["v"]) if z["t"] != "kristaly" else 340
	return s


static func kijatszhato(a: Dictionary, i: int) -> bool:
	for l in a["jatekosok"][i]["kez"]:
		if l != "seb":
			return true
	return false


static func rejtheto(a: Dictionary, i: int) -> bool:
	var j: Dictionary = a["jatekosok"][i]
	return kor_tipus(a) == "r" or (int(j["kar"]) == 0 and bool(j["elso"]))


# ── A forduló menete ───────────────────────────────────────

static func _fordulo_indul(a: Dictionary) -> void:
	var n := n_jatekos(a)
	a["fazis"] = "terv"
	a["kor"] = 0
	a["kozos"] = []
	a["vegre"] = 0
	for j in a["jatekosok"]:
		# minden lap vissza a pakliba, keverés, húzás
		j["pakli"].append_array(j["kez"])
		j["kez"] = []
		_kever(a, j["pakli"])
		var db := KEZ + (1 if int(j["kar"]) == 1 else 0)
		for x in mini(db, j["pakli"].size()):
			j["kez"].append(j["pakli"].pop_back())
		j["elso"] = true
		j["kesz"] = false
	var f: Dictionary = fordulo(a)
	a["naplo"].append({"t": "fordulo", "n": int(a["fordulo"]), "k": f["k"], "e": f["e"], "kezdo": int(a["kezdo"]),
		"s": pillanat(a)})
	_kor_indul(a)
	_ures_lepesek(a)


static func _kor_indul(a: Dictionary) -> void:
	var n := n_jatekos(a)
	var kezdo := int(a["kezdo"])
	var tip := kor_tipus(a)
	var s: Array = []
	for x in n:
		var i := (kezdo - x + n) % n if tip == "f" else (kezdo + x) % n
		s.append(i)
		if tip == "d":
			s.append(i)
	a["sorrend"] = s
	a["hely"] = 0


## a soron lévő játékos lépett (kijátszott vagy húzott): tovább
static func _tovabb_terv(a: Dictionary) -> void:
	a["hely"] = int(a["hely"]) + 1
	if int(a["hely"]) >= a["sorrend"].size():
		a["kor"] = int(a["kor"]) + 1
		if int(a["kor"]) >= fordulo(a)["k"].size():
			_rablas_indul(a)
			return
		_kor_indul(a)
	_ures_lepesek(a)


## akinek se kijátszható lapja, se paklija nincs, az kimarad
static func _ures_lepesek(a: Dictionary) -> void:
	var vedo := 0
	while str(a["fazis"]) == "terv" and int(a["hely"]) < a["sorrend"].size() and vedo < 200:
		vedo += 1
		var i := int(a["sorrend"][int(a["hely"])])
		var j: Dictionary = a["jatekosok"][i]
		if kijatszhato(a, i) or not j["pakli"].is_empty():
			return
		a["naplo"].append({"t": "passz", "ki": i})
		_tovabb_terv(a)


static func _rablas_indul(a: Dictionary) -> void:
	a["fazis"] = "rablas"
	a["vegre"] = 0
	for j in a["jatekosok"]:
		# a kézben maradt lapok vissza a pakli tetejére
		j["pakli"].append_array(j["kez"])
		j["kez"] = []
	a["naplo"].append({"t": "rablas", "s": pillanat(a)})
	_rablas_tovabb(a)


## végrehajtja, ami választás nélkül megy; megáll, ha valakinek választania kell
static func _rablas_tovabb(a: Dictionary) -> void:
	while int(a["vegre"]) < a["kozos"].size():
		var c: Dictionary = a["kozos"][int(a["vegre"])]
		if not bool(c.get("felfedve", false)):
			c["felfedve"] = true
			a["naplo"].append({"t": "lap", "ki": int(c["ki"]), "l": c["l"], "h": int(a["vegre"])})
		var opc := lehetosegek(a)
		if opc.is_empty():
			a["naplo"].append({"t": "hatastalan", "ki": int(c["ki"]), "l": c["l"]})
			a["vegre"] = int(a["vegre"]) + 1
			continue
		if opc.size() == 1:
			_vegrehajt(a, opc[0])
			a["vegre"] = int(a["vegre"]) + 1
			continue
		return
	_fordulo_vege(a)


static func _fordulo_vege(a: Dictionary) -> void:
	var e := str(fordulo(a)["e"])
	if e != "":
		_esemeny(a, e)
	# a kijátszott lapok vissza a gazdájukhoz
	for c in a["kozos"]:
		a["jatekosok"][int(c["ki"])]["pakli"].append(c["l"])
	a["kozos"] = []
	a["fordulo"] = int(a["fordulo"]) + 1
	if int(a["fordulo"]) >= a["fordulok"].size():
		_jatek_vege(a)
		return
	a["kezdo"] = (int(a["kezdo"]) + 1) % n_jatekos(a)
	_fordulo_indul(a)


static func _jatek_vege(a: Dictionary) -> void:
	a["fazis"] = "vege"
	var n := n_jatekos(a)
	var lott: Array = []
	var maxl := 0
	for j in a["jatekosok"]:
		var l := LOVEDEK - int(j["lovedek"])
		lott.append(l)
		maxl = maxi(maxl, l)
	var pont := {}
	var legjobb := -1
	for i in n:
		var p := zsak_ertek(a["jatekosok"][i]) + (1000 if maxl > 0 and lott[i] == maxl else 0)
		pont[str(i)] = p
		legjobb = maxi(legjobb, p)
	var jeloltek: Array = []
	for i in n:
		if int(pont[str(i)]) == legjobb:
			jeloltek.append(i)
	# döntetlennél az nyer, aki a legkevesebb sérülést kapta
	var min_kap := 999
	for i in jeloltek:
		min_kap = mini(min_kap, int(a["jatekosok"][i]["kapott"]))
	var ny: Array = []
	for i in jeloltek:
		if int(a["jatekosok"][i]["kapott"]) == min_kap:
			ny.append(i)
	var lovesz: Array = []
	for i in n:
		if maxl > 0 and lott[i] == maxl:
			lovesz.append(i)
	a["nyertesek"] = ny
	a["nyertes"] = ",".join(ny.map(func(x): return str(x)))
	a["eredmeny"] = {"pont": pont, "lovesz": lovesz}
	a["naplo"].append({"t": "vege", "nyertesek": ny, "pont": pont, "lovesz": lovesz, "s": pillanat(a)})


# ── Lépés ──────────────────────────────────────────────────

## lm: {"t":"kijatsz","i":kézindex,"rejt":bool} | {"t":"huz"} | {"t":"vegre", ...a lehetosegek egyike}
static func lep(a: Dictionary, i: int, lm: Dictionary) -> String:
	if a["nyertes"] != "":
		return "vege"
	if not i in varunk(a):
		return "nem_te"
	var j: Dictionary = a["jatekosok"][i]
	match str(lm.get("t", "")):
		"kijatsz":
			if str(a["fazis"]) != "terv":
				return "fazis"
			var k := int(lm.get("i", -1))
			if k < 0 or k >= j["kez"].size() or j["kez"][k] == "seb":
				return "lap"
			var rejt := kor_tipus(a) == "r" or (bool(lm.get("rejt", false)) and rejtheto(a, i))
			var l: String = j["kez"][k]
			j["kez"].remove_at(k)
			j["elso"] = false
			a["kozos"].append({"ki": i, "l": l, "rejt": rejt})
			a["naplo"].append({"t": "kijatsz", "ki": i, "l": "?" if rejt else l, "rejt": rejt})
			_tovabb_terv(a)
		"huz":
			if str(a["fazis"]) != "terv" or j["pakli"].is_empty():
				return "huz"
			var db := mini(3, j["pakli"].size())
			for x in db:
				j["kez"].append(j["pakli"].pop_back())
			a["naplo"].append({"t": "huz", "ki": i, "db": db})
			_tovabb_terv(a)
		"vegre":
			if str(a["fazis"]) != "rablas":
				return "fazis"
			var ok := false
			for o in lehetosegek(a):
				if _ugyanaz(o, lm):
					ok = true
					break
			if not ok:
				return "ervenytelen"
			_vegrehajt(a, lm)
			a["vegre"] = int(a["vegre"]) + 1
			_rablas_tovabb(a)
		_:
			return "ismeretlen"
	a["lepes"] = int(a["lepes"]) + 1
	return ""


static func _ugyanaz(x: Dictionary, y: Dictionary) -> bool:
	for k in x:
		if not y.has(k) or str(x[k]) != str(y[k]):
			return false
	return true


# ── A végrehajtás lehetőségei ─────────────────────────────

static func lehetosegek(a: Dictionary) -> Array:
	if str(a["fazis"]) != "rablas" or int(a["vegre"]) >= a["kozos"].size():
		return []
	var c: Dictionary = a["kozos"][int(a["vegre"])]
	var i := int(c["ki"])
	var j: Dictionary = a["jatekosok"][i]
	var k := int(j["k"])
	var f := bool(j["f"])
	var utolso: int = a["vonat"].size() - 1
	var r: Array = []
	match str(c["l"]):
		"mozog":
			var tav := 3 if f else 1
			for d in range(-tav, tav + 1):
				if d != 0 and k + d >= 0 and k + d <= utolso:
					r.append({"t": "vegre", "k": k + d})
		"szint":
			r.append({"t": "vegre", "szint": true})
		"lo":
			if int(j["lovedek"]) > 0:
				for cel in celpontok(a, i):
					r.append({"t": "vegre", "cel": cel})
		"rabol":
			var volt := {}
			for z in a["vonat"][k]["fent" if f else "bent"]:
				if not volt.has(z["t"]):
					volt[z["t"]] = true
					r.append({"t": "vegre", "z": z["t"]})
		"ut":
			for cel in helyen(a, k, f, i):
				var tj: Dictionary = a["jatekosok"][cel]
				var zt: Array = []
				for z in tj["zsak"]:
					if not z["t"] in zt:
						zt.append(z["t"])
				if zt.is_empty():
					zt.append("")
				for z in zt:
					for d in [-1, 1]:
						if k + d >= 0 and k + d <= utolso:
							r.append({"t": "vegre", "cel": cel, "z": z, "irany": k + d})
		"robot":
			for d in [-1, 1]:
				var rk: int = int(a["robot"]) + d
				if rk >= 0 and rk <= utolso:
					r.append({"t": "vegre", "k": rk})
	return r


## kire lőhet i
static func celpontok(a: Dictionary, i: int) -> Array:
	var j: Dictionary = a["jatekosok"][i]
	var k := int(j["k"])
	var f := bool(j["f"])
	var r: Array = []
	var utolso: int = a["vonat"].size() - 1
	if f:
		# a burkon: mindkét irányban a legközelebbi foglalt burok (az egy burkon állók egymás mellett állnak)
		for d in [-1, 1]:
			var x: int = k + d
			while x >= 0 and x <= utolso:
				var ott := helyen(a, x, true)
				if not ott.is_empty():
					r.append_array(ott)
					break
				x += d
	else:
		for d in [-1, 1]:
			if k + d >= 0 and k + d <= utolso:
				r.append_array(helyen(a, k + d, false))
	# Zéta a hajótesten át is lő (ugyanaz a modul, másik szint)
	if int(j["kar"]) == 2:
		r.append_array(helyen(a, k, not f))
	return r


# ── Végrehajtás ────────────────────────────────────────────

static func _vegrehajt(a: Dictionary, o: Dictionary) -> void:
	var c: Dictionary = a["kozos"][int(a["vegre"])]
	var i := int(c["ki"])
	var j: Dictionary = a["jatekosok"][i]
	match str(c["l"]):
		"mozog":
			j["k"] = int(o["k"])
			a["naplo"].append({"t": "mozog", "ki": i, "k": int(j["k"]), "f": bool(j["f"]), "s": pillanat(a)})
			_robot_ellenoriz(a)
		"szint":
			j["f"] = not bool(j["f"])
			a["naplo"].append({"t": "szint", "ki": i, "k": int(j["k"]), "f": bool(j["f"]), "s": pillanat(a)})
			_robot_ellenoriz(a)
		"lo":
			var cel := int(o["cel"])
			var tj: Dictionary = a["jatekosok"][cel]
			j["lovedek"] = int(j["lovedek"]) - 1
			tj["pakli"].append("seb")
			tj["kapott"] = int(tj["kapott"]) + 1
			# Volt lövése hátralöki a célpontot
			var lokes := -1
			if int(j["kar"]) == 3:
				var d := signi(int(tj["k"]) - int(j["k"]))
				if d == 0:
					d = 1
				var uj_k := int(tj["k"]) + d
				if uj_k >= 0 and uj_k < a["vonat"].size():
					tj["k"] = uj_k
					lokes = uj_k
			a["naplo"].append({"t": "lo", "ki": i, "cel": cel, "lokes": lokes, "s": pillanat(a)})
			if lokes >= 0:
				_robot_ellenoriz(a)
		"rabol":
			var hely: Array = a["vonat"][int(j["k"])]["fent" if bool(j["f"]) else "bent"]
			var jo: Array = []
			for x in hely.size():
				if hely[x]["t"] == str(o["z"]):
					jo.append(x)
			if not jo.is_empty():
				var z: Dictionary = hely[jo[_rnd_int(a, jo.size())]]
				hely.erase(z)
				j["zsak"].append(z)
				a["naplo"].append({"t": "rabol", "ki": i, "z": z["t"], "s": pillanat(a)})
		"ut":
			var cel := int(o["cel"])
			var tj: Dictionary = a["jatekosok"][cel]
			var zt := str(o.get("z", ""))
			var ejtett := ""
			if zt != "":
				var jo: Array = []
				for z in tj["zsak"]:
					if z["t"] == zt:
						jo.append(z)
				if not jo.is_empty():
					var z: Dictionary = jo[_rnd_int(a, jo.size())]
					tj["zsak"].erase(z)
					ejtett = zt
					# Mira elkapja a kiütött kristályt
					if int(j["kar"]) == 4 and zt == "kristaly":
						j["zsak"].append(z)
						ejtett = "mira"
					else:
						a["vonat"][int(j["k"])]["fent" if bool(j["f"]) else "bent"].append(z)
			tj["k"] = int(o["irany"])
			a["naplo"].append({"t": "ut", "ki": i, "cel": cel, "z": ejtett, "s": pillanat(a)})
			_robot_ellenoriz(a)
		"robot":
			a["robot"] = int(o["k"])
			a["naplo"].append({"t": "robot", "ki": i, "k": int(a["robot"]), "s": pillanat(a)})
			_robot_ellenoriz(a)


## aki a robottal egy modul belsejében van, kimenekül a burokra és (Oszi kivételével) sérülést kap
static func _robot_ellenoriz(a: Dictionary) -> void:
	for i in helyen(a, int(a["robot"]), false):
		var j: Dictionary = a["jatekosok"][i]
		j["f"] = true
		var seb := false
		if int(j["kar"]) != 5:
			seb = _semleges(a, i)
		a["naplo"].append({"t": "menekul", "ki": i, "seb": seb, "s": pillanat(a)})


static func _semleges(a: Dictionary, i: int) -> bool:
	if int(a["semleges"]) <= 0:
		return false
	a["semleges"] = int(a["semleges"]) - 1
	a["jatekosok"][i]["pakli"].append("seb")
	a["jatekosok"][i]["kapott"] = int(a["jatekosok"][i]["kapott"]) + 1
	return true


# ── Események (a forduló végén) ────────────────────────────

static func _esemeny(a: Dictionary, e: String) -> void:
	var n := n_jatekos(a)
	var utolso: int = a["vonat"].size() - 1
	var erint: Array = []
	match e:
		"meteor":       # meteorraj: aki kint van, sérülést kap
			for i in n:
				if bool(a["jatekosok"][i]["f"]) and _semleges(a, i):
					erint.append(i)
		"gravitacio":   # gravitációs hullám: a burkon állók egy modullal a híd felé sodródnak
			for i in n:
				var j: Dictionary = a["jatekosok"][i]
				if bool(j["f"]) and int(j["k"]) > 0:
					j["k"] = int(j["k"]) - 1
					erint.append(i)
		"veszfek":      # vészfékezés: a burkon állók a hajó végére csúsznak
			for i in n:
				var j: Dictionary = a["jatekosok"][i]
				if bool(j["f"]):
					j["k"] = utolso
					erint.append(i)
		"riasztas":     # riasztás: a robot felfelé tüzel, aztán hátrébb lép
			for i in helyen(a, int(a["robot"]), true):
				if int(a["jatekosok"][i]["kar"]) != 5 and _semleges(a, i):
					erint.append(i)
			a["robot"] = mini(int(a["robot"]) + 1, utolso)
			_robot_ellenoriz(a)
		"csempesz":     # csempészek: aki egyedül áll valahol, felvesz egy ott lévő kristályt
			for i in n:
				var j: Dictionary = a["jatekosok"][i]
				if helyen(a, int(j["k"]), bool(j["f"]), i).is_empty():
					var hely: Array = a["vonat"][int(j["k"])]["fent" if bool(j["f"]) else "bent"]
					for z in hely:
						if z["t"] == "kristaly":
							hely.erase(z)
							j["zsak"].append(z)
							erint.append(i)
							break
		"lazadas":      # a legénység fellázad: egy második széf kerül oda, ahol a robot áll
			a["vonat"][int(a["robot"])]["bent"].append({"t": "szef", "v": SZEF})
		"valtsag":      # váltságdíj: aki a hídon (bent vagy kint) áll, 250-et kap
			for i in n:
				if int(a["jatekosok"][i]["k"]) == 0:
					a["jatekosok"][i]["zsak"].append({"t": "valtsag", "v": 250})
					erint.append(i)
		"bosszu":       # a robot bosszúja: aki fölötte áll, elveszti a legolcsóbb kristályát
			for i in helyen(a, int(a["robot"]), true):
				var j: Dictionary = a["jatekosok"][i]
				var leg: Dictionary = {}
				for z in j["zsak"]:
					if z["t"] == "kristaly" and (leg.is_empty() or int(z["v"]) < int(leg["v"])):
						leg = z
				if not leg.is_empty():
					j["zsak"].erase(leg)
					erint.append(i)
		"dokkolas":     # dokkolás: aki kint maradt, a sérüléseinek számától függően veszít egy kristályt
			for i in n:
				var j: Dictionary = a["jatekosok"][i]
				if bool(j["f"]) and int(j["kapott"]) >= 3:
					for z in j["zsak"]:
						if z["t"] == "kristaly":
							j["zsak"].erase(z)
							a["vonat"][int(j["k"])]["fent"].append(z)
							erint.append(i)
							break
	a["naplo"].append({"t": "esemeny", "e": e, "erint": erint, "s": pillanat(a)})


# ── Pillanatkép a kijelzéshez (animáció közben) ────────────

static func pillanat(a: Dictionary) -> Dictionary:
	var poz: Array = []
	var zsak: Array = []
	for j in a["jatekosok"]:
		poz.append([int(j["k"]), bool(j["f"])])
		zsak.append(_db(j["zsak"]))
	var vonat: Array = []
	for m in a["vonat"]:
		vonat.append([_db(m["bent"]), _db(m["fent"])])
	return {"poz": poz, "zsak": zsak, "vonat": vonat, "robot": int(a["robot"])}


## [kristály, cella, széf, egyéb]
static func _db(t: Array) -> Array:
	var r := [0, 0, 0, 0]
	for z in t:
		match str(z["t"]):
			"kristaly": r[0] += 1
			"cella": r[1] += 1
			"szef": r[2] += 1
			_: r[3] += 1
	return r


# ── Gépi játékos ───────────────────────────────────────────

static func gep_lepes(a: Dictionary, i: int) -> Dictionary:
	var j: Dictionary = a["jatekosok"][i]
	if str(a["fazis"]) == "terv":
		return _gep_terv(a, i)
	var opc := lehetosegek(a)
	if opc.is_empty():
		return {}
	var c: Dictionary = a["kozos"][int(a["vegre"])]
	var legjobb: Dictionary = opc[0]
	var lp := -INF
	for o in opc:
		var p := _ertekel(a, i, str(c["l"]), o) + _rnd(a) * 0.5
		if p > lp:
			lp = p
			legjobb = o
	return legjobb


static func _ertekel(a: Dictionary, i: int, l: String, o: Dictionary) -> float:
	var j: Dictionary = a["jatekosok"][i]
	match l:
		"mozog":
			var k := int(o["k"])
			var p := hely_ertek(a, k, bool(j["f"])) / 100.0
			if not bool(j["f"]) and k == int(a["robot"]):
				p -= 6.0
			p += 0.4 * (int(j["k"]) - k)   # inkább a híd felé
			return p
		"lo":
			return zsak_ertek(a["jatekosok"][int(o["cel"])]) / 300.0
		"rabol":
			return {"szef": 10.0, "cella": 5.0, "kristaly": 3.0}.get(str(o["z"]), 1.0)
		"ut":
			var tj: Dictionary = a["jatekosok"][int(o["cel"])]
			var p: float = zsak_ertek(tj) / 400.0 + {"szef": 6.0, "cella": 3.0, "kristaly": 2.0}.get(str(o["z"]), 0.0)
			if int(o["irany"]) == int(a["robot"]) and not bool(tj["f"]):
				p += 2.0
			return p
		"robot":
			var k := int(o["k"])
			var p := 0.0
			for x in helyen(a, k, false, i):
				p += 1.0 + zsak_ertek(a["jatekosok"][x]) / 1000.0
			if k == int(j["k"]) and not bool(j["f"]):
				p -= 5.0
			return p
	return 0.0


## tervezés: kivetíti, hol lesz a saját lapjai után, és ahhoz illő lapot játszik
static func _gep_terv(a: Dictionary, i: int) -> Dictionary:
	var j: Dictionary = a["jatekosok"][i]
	var k := int(j["k"])
	var f := bool(j["f"])
	var rabolt := false
	for c in a["kozos"]:
		if int(c["ki"]) != i:
			continue
		match str(c["l"]):
			"mozog":
				k = _cel_modul(a, k, f)
			"szint":
				f = not f
			"rabol":
				rabolt = true
	var kez: Array = j["kez"]
	var van := func(l): return l in kez
	var kivan := ""
	var itt := hely_ertek(a, k, f)
	var r := _rnd(a)
	if itt > 0 and van.call("rabol") and (not rabolt or r < 0.4):
		kivan = "rabol"
	elif r < 0.25 and van.call("lo") and int(j["lovedek"]) > 0:
		kivan = "lo"
	elif itt == 0 and _szint_jobb(a, k, f) and van.call("szint"):
		kivan = "szint"
	elif van.call("mozog") and r < 0.75:
		kivan = "mozog"
	elif van.call("ut") and helyen(a, k, f, i).size() > 0:
		kivan = "ut"
	elif r < 0.15 and van.call("robot"):
		kivan = "robot"
	var hasznos := 0
	for l in kez:
		if l != "seb":
			hasznos += 1
	if kivan == "" or not van.call(kivan):
		# ha alig van jó lapja, inkább húz
		if (hasznos <= 1 or r < 0.12) and not j["pakli"].is_empty():
			return {"t": "huz"}
		var jok: Array = []
		for x in kez.size():
			if kez[x] != "seb":
				jok.append(x)
		if jok.is_empty():
			return {"t": "huz"}
		return {"t": "kijatsz", "i": jok[_rnd_int(a, jok.size())], "rejt": rejtheto(a, i) and _rnd(a) < 0.6}
	return {"t": "kijatsz", "i": kez.find(kivan), "rejt": rejtheto(a, i) and _rnd(a) < 0.6}


static func _cel_modul(a: Dictionary, k: int, f: bool) -> int:
	var tav := 3 if f else 1
	var leg := k
	var lp := -INF
	for d in range(-tav, tav + 1):
		var x := k + d
		if d == 0 or x < 0 or x >= a["vonat"].size():
			continue
		var p := hely_ertek(a, x, f) - (600 if not f and x == int(a["robot"]) else 0) - x * 20
		if p > lp:
			lp = p
			leg = x
	return leg


static func _szint_jobb(a: Dictionary, k: int, f: bool) -> bool:
	if f:
		return k != int(a["robot"]) and hely_ertek(a, k, false) > 0
	return hely_ertek(a, k, true) > 0
