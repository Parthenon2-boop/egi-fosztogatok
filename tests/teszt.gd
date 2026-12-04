extends SceneTree
## godot --headless --path . -s res://tests/teszt.gd

var hibak := 0


func ell(felt: bool, uz: String) -> void:
	if not felt:
		hibak += 1
		print("HIBA: ", uz)


func _init() -> void:
	# célpontok: burkon a legközelebbi foglalt burok mindkét irányban
	var a := Szabaly.uj([{"nev": "A", "kar": 0}, {"nev": "B", "kar": 1}, {"nev": "C", "kar": 3}, {"nev": "D", "kar": 4}], 5)
	for x in 4:
		a["jatekosok"][x]["f"] = true
	a["jatekosok"][0]["k"] = 1
	a["jatekosok"][1]["k"] = 3
	a["jatekosok"][2]["k"] = 3
	a["jatekosok"][3]["k"] = 4
	var c := Szabaly.celpontok(a, 0)
	ell(c.size() == 2 and 1 in c and 2 in c, "burok-célpontok: %s" % [c])
	ell(Szabaly.celpontok(a, 3).size() == 2, "hátulról is a legközelebbi burok")
	ell(not 2 in Szabaly.celpontok(a, 1), "egy burkon állóra nem lőhet")
	# belül csak a szomszéd modulba
	for x in 4:
		a["jatekosok"][x]["f"] = false
	ell(Szabaly.celpontok(a, 0).is_empty(), "belül két modulra nem lő")
	ell(Szabaly.celpontok(a, 3) == [1, 2], "belül a szomszéd modulba lő")
	# a robot: aki vele egy modulba lép, felmenekül
	a["robot"] = 2
	a["jatekosok"][0]["k"] = 2
	Szabaly._robot_ellenoriz(a)
	ell(bool(a["jatekosok"][0]["f"]), "a robot elől fel kell menekülni")
	# teljes gépi játékok
	for n in range(2, 7):
		for mag in [1, 7, 42]:
			var js: Array = []
			for i in n:
				js.append({"nev": "G%d" % i, "gep": true, "kar": (i + mag) % 6})
			a = Szabaly.uj(js, mag * 100 + n)
			var lepes := 0
			while a["nyertes"] == "" and lepes < 3000:
				var v := Szabaly.varunk(a)
				if v.is_empty():
					ell(false, "%d fő: senkire sem várunk, de nincs vége (%s)" % [n, a["fazis"]])
					break
				var i: int = v[0]
				var lm := Szabaly.gep_lepes(a, i)
				var h := Szabaly.lep(a, i, lm)
				if h != "":
					ell(false, "%d fő: hibás gépi lépés %s: %s" % [n, lm, h])
					break
				lepes += 1
				if lepes % 7 == 0:
					a = Szabaly.normalizal(JSON.parse_string(JSON.stringify(a)))
				for j in a["jatekosok"]:
					ell(int(j["k"]) >= 0 and int(j["k"]) < a["vonat"].size(), "kilépett a hajóból")
					ell(not (int(j["k"]) == int(a["robot"]) and not bool(j["f"])), "a robottal egy helyen bent")
					ell(int(j["lovedek"]) >= 0, "negatív lövedék")
			ell(a["nyertes"] != "", "%d fő (mag %d): nem ért véget" % [n, mag])
			ell(int(a["fordulo"]) == Szabaly.FORDULOK, "öt forduló")
			if mag == 7:
				print("%d fő: %d lépés, pontok %s, nyertes %s" % [n, lepes, a["eredmeny"]["pont"], a["nyertesek"]])
	print("hibák: ", hibak)
	quit()
