extends Node2D

const SIRKA = 6
const VYSKA = 6
const VELIKOST = 75
const POCET_TAHU_START = 20
const COMBO_CAS_LIMIT = 4.5
const COMBO_ZKRACENI = 0.4
const COMBO_MIN_CAS = 1.5
const MIN_TAH_PIXELY = 28.0

const HORECKA_COMBO_CIL = 5
const HORECKA_TRVANI = 6.0
const POCET_LEDU_START = 6

const CAS_PROHOZENI = 0.24
const CAS_ZMIZENI = 0.30
const CAS_PADANI = 0.32

const OBRAZKY = [
	preload("res://1.png"),
	preload("res://2.png"),
	preload("res://3.png"),
	preload("res://4.png"),
	preload("res://5.png")
]

const BARVY_JISKER = [
	Color(1.0, 0.4, 0.3),
	Color(0.3, 0.9, 0.4),
	Color(1.0, 0.7, 0.2),
	Color(0.3, 0.7, 1.0),
	Color(0.9, 0.4, 1.0)
]

enum Special { ZADNY, BOMBA_KRIZ, DUHOVA_KOULE }

var mrizka = []
var tlacitka = []
var vybrane = null
var skore = 0
var tahy = POCET_TAHU_START
var blokovano = true
var hra_bezi = false

var tazeni_aktivni = false
var tazeni_start_pos = Vector2.ZERO
var tazeni_policko = Vector2i(-1, -1)

var aktualni_combo = 0
var zbyvajici_combo_cas = 0.0
var horecka_aktivni = false
var horecka_cas = 0.0
var sila_otresu = 0.0
var cas_pulzu = 0.0

var hraci_deska: Panel
var skore_text: Label
var tahy_text: Label
var combo_text: Label
var combo_lista: ProgressBar
var uvodni_panel: ColorRect
var konec_panel: ColorRect
var konec_skore_text: Label

func _ready():
	vytvor_ui()
	vytvor_mrizku()
	vytvor_uvodni_obrazovku()

func vytvor_ui():
	skore_text = Label.new()
	skore_text.position = Vector2(45, 25)
	skore_text.add_theme_font_size_override("font_size", 28)
	add_child(skore_text)

	tahy_text = Label.new()
	tahy_text.position = Vector2(330, 25)
	tahy_text.add_theme_font_size_override("font_size", 28)
	add_child(tahy_text)

	combo_text = Label.new()
	combo_text.position = Vector2(45, 570)
	combo_text.size = Vector2(450, 50)
	combo_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	combo_text.add_theme_font_size_override("font_size", 30)
	combo_text.modulate = Color(1, 0.85, 0.2)
	add_child(combo_text)

	combo_lista = ProgressBar.new()
	combo_lista.position = Vector2(95, 625)
	combo_lista.size = Vector2(350, 22)
	combo_lista.max_value = COMBO_CAS_LIMIT
	combo_lista.show_percentage = false
	combo_lista.visible = false
	add_child(combo_lista)

	konec_panel = ColorRect.new()
	konec_panel.size = Vector2(460, 320)
	konec_panel.position = Vector2(40, 250)
	konec_panel.color = Color(0.1, 0.12, 0.16, 0.96)
	konec_panel.z_index = 15
	konec_panel.visible = false
	add_child(konec_panel)

	var nadpis = Label.new()
	nadpis.text = "KONEC HRY"
	nadpis.size = Vector2(460, 60)
	nadpis.position = Vector2(0, 30)
	nadpis.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nadpis.add_theme_font_size_override("font_size", 40)
	konec_panel.add_child(nadpis)

	konec_skore_text = Label.new()
	konec_skore_text.size = Vector2(460, 50)
	konec_skore_text.position = Vector2(0, 110)
	konec_skore_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	konec_skore_text.add_theme_font_size_override("font_size", 28)
	konec_panel.add_child(konec_skore_text)

	var tlacitko_restart = Button.new()
	tlacitko_restart.text = "HRAT ZNOVU"
	tlacitko_restart.size = Vector2(240, 65)
	tlacitko_restart.position = Vector2(110, 195)
	tlacitko_restart.add_theme_font_size_override("font_size", 24)
	tlacitko_restart.pressed.connect(nova_hra)
	konec_panel.add_child(tlacitko_restart)
func vytvor_uvodni_obrazovku():
	uvodni_panel = ColorRect.new()
	uvodni_panel.size = Vector2(540, 960)
	uvodni_panel.position = Vector2.ZERO
	uvodni_panel.color = Color(0.11, 0.14, 0.19, 0.98)
	uvodni_panel.z_index = 25
	add_child(uvodni_panel)

	var logo_obr = TextureRect.new()
	logo_obr.texture = OBRAZKY.front()
	logo_obr.size = Vector2(130, 130)
	logo_obr.position = Vector2(205, 110)
	logo_obr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo_obr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	uvodni_panel.add_child(logo_obr)

	var titul = Label.new()
	titul.text = "ZVIRATKOVE\nMATCH 3"
	titul.size = Vector2(540, 130)
	titul.position = Vector2(0, 255)
	titul.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titul.add_theme_font_size_override("font_size", 46)
	titul.modulate = Color(1, 0.85, 0.2)
	uvodni_panel.add_child(titul)

	var pravidla = Label.new()
	pravidla.text = "4 v rade = Krizova bomba (B)\n5 v rade = Duhova koule (S)\n\nLED (*): Nejde posunout, rozbij ho spojenim!\nKOMBO x5 = REZIM HORECKA (3x3 exploze)!"
	pravidla.size = Vector2(480, 220)
	pravidla.position = Vector2(30, 405)
	pravidla.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pravidla.add_theme_font_size_override("font_size", 21)
	pravidla.modulate = Color(0.85, 0.92, 0.98)
	uvodni_panel.add_child(pravidla)

	var tlacitko_start = Button.new()
	tlacitko_start.text = "HRAT"
	tlacitko_start.size = Vector2(260, 80)
	tlacitko_start.position = Vector2(140, 660)
	tlacitko_start.add_theme_font_size_override("font_size", 32)
	tlacitko_start.pressed.connect(spust_z_menu)
	uvodni_panel.add_child(tlacitko_start)

func spust_z_menu():
	uvodni_panel.visible = false
	hra_bezi = true
	nova_hra()

func nastav_novy_combo_cas():
	aktualni_combo += 1
	
	if aktualni_combo >= HORECKA_COMBO_CIL and not horecka_aktivni:
		horecka_aktivni = true
		horecka_cas = HORECKA_TRVANI
		sila_otresu = 12.0
		combo_lista.max_value = HORECKA_TRVANI
		combo_lista.value = HORECKA_TRVANI
		combo_lista.visible = true
		return

	if not horecka_aktivni:
		var novy_limit = max(COMBO_MIN_CAS, COMBO_CAS_LIMIT - (aktualni_combo - 1) * COMBO_ZKRACENI)
		zbyvajici_combo_cas = novy_limit
		combo_lista.max_value = novy_limit
		combo_lista.value = novy_limit
		combo_lista.visible = true

func _process(delta: float):
	if sila_otresu > 0:
		position = Vector2(randf_range(-sila_otresu, sila_otresu), randf_range(-sila_otresu, sila_otresu))
		sila_otresu = lerp(sila_otresu, 0.0, 12.0 * delta)
		if sila_otresu < 0.3:
			sila_otresu = 0.0
			position = Vector2.ZERO

	if hra_bezi:
		cas_pulzu += delta * 6.0
		var pulz_scale = 1.0 + sin(cas_pulzu) * 0.06
		for x in range(SIRKA):
			for y in range(VYSKA):
				if mrizka[x][y]["special"] != Special.ZADNY and not blokovano and not tazeni_aktivni:
					tlacitka[x][y]["kamen"].scale = Vector2(pulz_scale, pulz_scale)

	if hra_bezi and horecka_aktivni and tahy > 0:
		if not blokovano:
			horecka_cas -= delta
			combo_lista.value = horecka_cas
			var blik = 0.8 + sin(cas_pulzu * 2.5) * 0.2
			combo_lista.modulate = Color(1.0, 0.85 * blik, 0.1)
			combo_text.text = "HORECKA! EXPLODUJI TROJICE!"
			
		if horecka_cas <= 0:
			horecka_aktivni = false
			aktualni_combo = 0
			combo_lista.visible = false
			combo_text.text = ""
		return

	if hra_bezi and aktualni_combo > 0 and tahy > 0:
		if not blokovano:
			zbyvajici_combo_cas -= delta
			combo_lista.value = zbyvajici_combo_cas
			
			var pomer = zbyvajici_combo_cas / combo_lista.max_value
			if pomer > 0.5:
				var t = (1.0 - pomer) * 2.0
				combo_lista.modulate = Color(0.2, 0.9, 0.3).lerp(Color(1.0, 0.65, 0.1), t)
			else:
				var t = (0.5 - pomer) * 2.0
				combo_lista.modulate = Color(1.0, 0.65, 0.1).lerp(Color(1.0, 0.15, 0.15), t)
			
		if zbyvajici_combo_cas <= 0:
			aktualni_combo = 0
			combo_lista.visible = false
			combo_text.text = ""

func vytvor_styl_policka(barva: Color, je_led: bool = false) -> StyleBoxFlat:
	var styl = StyleBoxFlat.new()
	styl.bg_color = barva
	styl.set_corner_radius_all(12)
	if je_led:
		styl.set_border_width_all(4)
		styl.border_color = Color(0.55, 0.9, 1.0)
	else:
		styl.shadow_color = Color(0, 0, 0, 0.3)
		styl.shadow_size = 3
		styl.shadow_offset = Vector2(0, 2)
	return styl

func vytvor_mrizku():
	hraci_deska = Panel.new()
	hraci_deska.position = Vector2(39, 84)
	hraci_deska.size = Vector2(SIRKA * VELIKOST + 12, VYSKA * VELIKOST + 12)
	hraci_deska.clip_contents = true
	hraci_deska.mouse_filter = Control.MOUSE_FILTER_IGNORE
	
	var styl_desky = StyleBoxFlat.new()
	styl_desky.bg_color = Color(0.11, 0.13, 0.17, 0.85)
	styl_desky.set_corner_radius_all(18)
	hraci_deska.add_theme_stylebox_override("panel", styl_desky)
	add_child(hraci_deska)

	for x in range(SIRKA):
		mrizka.append([])
		tlacitka.append([])
		for y in range(VYSKA):
			mrizka[x].append({"typ": -1, "special": Special.ZADNY, "led": false})
			
			var podklad = Panel.new()
			podklad.size = Vector2(VELIKOST - 6, VELIKOST - 6)
			podklad.position = Vector2(x * VELIKOST + 9, y * VELIKOST + 9)
			podklad.add_theme_stylebox_override("panel", vytvor_styl_policka(Color(0.16, 0.18, 0.22), false))
			podklad.mouse_filter = Control.MOUSE_FILTER_IGNORE
			hraci_deska.add_child(podklad)
			
			var kamen = Panel.new()
			kamen.size = podklad.size
			kamen.position = Vector2.ZERO
			kamen.pivot_offset = kamen.size / 2.0
			kamen.add_theme_stylebox_override("panel", vytvor_styl_policka(Color(0.20, 0.23, 0.29), false))
			kamen.mouse_filter = Control.MOUSE_FILTER_IGNORE
			podklad.add_child(kamen)
			
			var obrazek = TextureRect.new()
			obrazek.size = Vector2(VELIKOST - 18, VELIKOST - 18)
			obrazek.position = Vector2(6, 6)
			obrazek.pivot_offset = obrazek.size / 2.0
			obrazek.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			obrazek.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			obrazek.mouse_filter = Control.MOUSE_FILTER_IGNORE
			kamen.add_child(obrazek)

			var znak = Label.new()
			znak.size = kamen.size - Vector2(4, 2)
			znak.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			znak.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
			znak.add_theme_font_size_override("font_size", 20)
			znak.add_theme_color_override("font_outline_color", Color.BLACK)
			znak.add_theme_constant_override("outline_size", 4)
			znak.mouse_filter = Control.MOUSE_FILTER_IGNORE
			kamen.add_child(znak)
			
			tlacitka[x].append({"podklad": podklad, "kamen": kamen, "obrazek": obrazek, "znak": znak})
func vytvor_jiskry(gx: int, gy: int, typ_zviratka: int, je_led: bool = false):
	var stred = Vector2(gx * VELIKOST + 48 + VELIKOST / 2.0, gy * VELIKOST + 93 + VELIKOST / 2.0)
	var barva = Color(0.6, 0.95, 1.0) if je_led else Color(1, 0.9, 0.3)
	if not je_led and typ_zviratka >= 0 and typ_zviratka < BARVY_JISKER.size():
		barva = BARVY_JISKER[typ_zviratka]
		
	for i in range(8):
		var jiskra = ColorRect.new()
		jiskra.size = Vector2(10, 10)
		jiskra.position = stred - Vector2(5, 5)
		jiskra.color = barva
		jiskra.z_index = 12
		jiskra.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(jiskra)
		
		var uhel = randf() * TAU
		var cil = jiskra.position + Vector2(cos(uhel), sin(uhel)) * randf_range(40.0, 95.0)
		var tw = create_tween().set_parallel(true)
		tw.tween_property(jiskra, "position", cil, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(jiskra, "modulate:a", 0.0, 0.45)
		tw.chain().tween_callback(jiskra.queue_free)

func vytvor_plovouci_body(gx: int, gy: int, body: int):
	var popisek = Label.new()
	popisek.text = "+" + str(body)
	popisek.position = Vector2(gx * VELIKOST + 48, gy * VELIKOST + 83)
	popisek.size = Vector2(VELIKOST, 40)
	popisek.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	popisek.z_index = 12
	popisek.add_theme_font_size_override("font_size", 26)
	popisek.add_theme_color_override("font_outline_color", Color.BLACK)
	popisek.add_theme_constant_override("outline_size", 5)
	popisek.modulate = Color(1, 0.95, 0.3)
	add_child(popisek)
	
	var tween = create_tween().set_parallel(true)
	tween.tween_property(popisek, "position:y", popisek.position.y - 55.0, 0.75).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(popisek, "modulate:a", 0.0, 0.75).set_delay(0.25)
	tween.chain().tween_callback(popisek.queue_free)

func pridej_nahodny_led(pocet: int):
	var volne = []
	for x in range(SIRKA):
		for y in range(VYSKA):
			if not mrizka[x][y]["led"] and mrizka[x][y]["special"] == Special.ZADNY:
				volne.append(Vector2i(x, y))
	volne.shuffle()
	for i in range(min(pocet, volne.size())):
		var p = volne[i]
		mrizka[p.x][p.y]["led"] = true
	aktualizuj_obrazovku()

func nova_hra():
	skore = 0
	tahy = POCET_TAHU_START
	vybrane = null
	tazeni_aktivni = false
	aktualni_combo = 0
	zbyvajici_combo_cas = 0.0
	horecka_aktivni = false
	horecka_cas = 0.0
	combo_lista.visible = false
	konec_panel.visible = false
	combo_text.text = ""
	aktualizuj_ui()

	for x in range(SIRKA):
		for y in range(VYSKA):
			mrizka[x][y] = {"typ": -1, "special": Special.ZADNY, "led": false}

	dopln_mrizku(false)
	await zpracuj_tah(true)
	pridej_nahodny_led(POCET_LEDU_START)

func aktualizuj_ui():
	skore_text.text = "Skore: " + str(skore)
	tahy_text.text = "Tahy: " + str(tahy)

func pozice_na_mrizku(pos: Vector2) -> Vector2i:
	var gx = int(floor((pos.x - 48.0) / VELIKOST))
	var gy = int(floor((pos.y - 93.0) / VELIKOST))
	if gx >= 0 and gx < SIRKA and gy >= 0 and gy < VYSKA:
		return Vector2i(gx, gy)
	return Vector2i(-1, -1)

func _input(event: InputEvent):
	if not hra_bezi or blokovano or tahy <= 0:
		return

	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			var policko = pozice_na_mrizku(event.position)
			if policko.x != -1 and not mrizka[policko.x][policko.y]["led"]:
				tazeni_aktivni = true
				tazeni_start_pos = event.position
				tazeni_policko = policko
				tlacitka[policko.x][policko.y]["podklad"].z_index = 3
				tlacitka[policko.x][policko.y]["kamen"].scale = Vector2(1.14, 1.14)
		else:
			if tazeni_aktivni:
				var p = tazeni_policko
				tazeni_aktivni = false
				tlacitka[p.x][p.y]["podklad"].z_index = 0
				tlacitka[p.x][p.y]["kamen"].position = Vector2.ZERO
				tlacitka[p.x][p.y]["kamen"].scale = Vector2(1.0, 1.0)
				zpracuj_kliknuti(p.x, p.y)

	elif event is InputEventMouseMotion and tazeni_aktivni:
		var rozdil = event.position - tazeni_start_pos
		var p = tazeni_policko
		var kamen = tlacitka[p.x][p.y]["kamen"]
		
		kamen.position = rozdil.limit_length(MIN_TAH_PIXELY)
		
		if rozdil.length() >= MIN_TAH_PIXELY:
			tazeni_aktivni = false
			vybrane = null
			tlacitka[p.x][p.y]["podklad"].z_index = 0
			kamen.scale = Vector2(1.0, 1.0)
			aktualizuj_obrazovku()
			
			var smer = Vector2i.ZERO
			if abs(rozdil.x) > abs(rozdil.y):
				smer.x = 1 if rozdil.x > 0 else -1
			else:
				smer.y = 1 if rozdil.y > 0 else -1
				
			var cil = p + smer
			if cil.x >= 0 and cil.x < SIRKA and cil.y >= 0 and cil.y < VYSKA:
				if not mrizka[cil.x][cil.y]["led"]:
					pokus_o_tah(p, cil)
				else:
					kamen.position = Vector2.ZERO
			else:
				kamen.position = Vector2.ZERO

func zpracuj_kliknuti(x: int, y: int):
	if mrizka[x][y]["led"]:
		return
	if vybrane == null:
		vybrane = Vector2i(x, y)
		aktualizuj_obrazovku()
	else:
		var p1 = vybrane
		var p2 = Vector2i(x, y)
		vybrane = null
		aktualizuj_obrazovku()
		
		if abs(p1.x - p2.x) + abs(p1.y - p2.y) == 1:
			pokus_o_tah(p1, p2)

func animuj_prohozeni(p1: Vector2i, p2: Vector2i):
	var k1 = tlacitka[p1.x][p1.y]["kamen"]
	var k2 = tlacitka[p2.x][p2.y]["kamen"]
	var posun = Vector2(p2 - p1) * VELIKOST
	
	tlacitka[p1.x][p1.y]["podklad"].z_index = 3
	tlacitka[p2.x][p2.y]["podklad"].z_index = 1
	
	var tween = create_tween().set_parallel(true)
	tween.tween_property(k1, "position", posun, CAS_PROHOZENI).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(k1, "scale", Vector2(1.16, 1.16), CAS_PROHOZENI * 0.5)
	tween.tween_property(k1, "scale", Vector2(1.0, 1.0), CAS_PROHOZENI * 0.5).set_delay(CAS_PROHOZENI * 0.5)
	
	tween.tween_property(k2, "position", -posun, CAS_PROHOZENI).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(k2, "scale", Vector2(0.86, 0.86), CAS_PROHOZENI * 0.5)
	tween.tween_property(k2, "scale", Vector2(1.0, 1.0), CAS_PROHOZENI * 0.5).set_delay(CAS_PROHOZENI * 0.5)
	
	await get_tree().create_timer(CAS_PROHOZENI + 0.02).timeout
	
	var docasne = mrizka[p1.x][p1.y]
	mrizka[p1.x][p1.y] = mrizka[p2.x][p2.y]
	mrizka[p2.x][p2.y] = docasne
	
	k1.position = Vector2.ZERO
	k2.position = Vector2.ZERO
	k1.scale = Vector2(1.0, 1.0)
	k2.scale = Vector2(1.0, 1.0)
	tlacitka[p1.x][p1.y]["podklad"].z_index = 0
	tlacitka[p2.x][p2.y]["podklad"].z_index = 0
	aktualizuj_obrazovku()

func animuj_zmizeni(policka: Array):
	if policka.is_empty():
		return
	var tween = create_tween().set_parallel(true)
	for pos in policka:
		vytvor_jiskry(pos.x, pos.y, mrizka[pos.x][pos.y]["typ"], mrizka[pos.x][pos.y]["led"])
		var kamen = tlacitka[pos.x][pos.y]["kamen"]
		tween.tween_property(kamen, "scale", Vector2(1.3, 1.3), CAS_ZMIZENI * 0.5).set_trans(Tween.TRANS_QUAD)
		tween.tween_property(kamen, "modulate:a", 0.0, CAS_ZMIZENI * 0.9).set_trans(Tween.TRANS_QUAD)
		
	await get_tree().create_timer(CAS_ZMIZENI + 0.03).timeout
	
	for pos in policka:
		var ui = tlacitka[pos.x][pos.y]
		ui["kamen"].visible = false
		ui["kamen"].position = Vector2.ZERO
		ui["kamen"].scale = Vector2(1.0, 1.0)
		ui["kamen"].modulate = Color(1, 1, 1, 1)
func pokus_o_tah(p1: Vector2i, p2: Vector2i):
	blokovano = true
	await animuj_prohozeni(p1, p2)

	var s1 = mrizka[p1.x][p1.y]
	var s2 = mrizka[p2.x][p2.y]
	if s1["special"] == Special.DUHOVA_KOULE or s2["special"] == Special.DUHOVA_KOULE:
		tahy -= 1
		aktualizuj_ui()
		var cilovy_typ = s2["typ"] if s1["special"] == Special.DUHOVA_KOULE else s1["typ"]
		await aktivuj_duhovou_kouli(p1, p2, cilovy_typ)
		await zpracuj_tah(false)
		zkontroluj_konec_hry()
		return

	var shody = najdi_skupiny_shod()
	if shody.size() == 0:
		await animuj_prohozeni(p2, p1)
		blokovano = false
	else:
		tahy -= 1
		aktualizuj_ui()
		await zpracuj_tah(false, p2)
		if tahy > 0 and tahy % 4 == 0:
			pridej_nahodny_led(1)
		zkontroluj_konec_hry()

func aktivuj_duhovou_kouli(p1: Vector2i, p2: Vector2i, cilovy_typ: int):
	nastav_novy_combo_cas()
	if not horecka_aktivni:
		combo_text.text = "DUHOVA! KOMBO x" + str(aktualni_combo) + "!"
	sila_otresu = 14.0
	
	var ke_smazani = [p1, p2]
	for x in range(SIRKA):
		for y in range(VYSKA):
			if mrizka[x][y]["typ"] == cilovy_typ:
				ke_smazani.append(Vector2i(x, y))
				
	var ziskane_body = ke_smazani.size() * 25 * aktualni_combo
	vytvor_plovouci_body(p2.x, p2.y, ziskane_body)
	await animuj_zmizeni(ke_smazani)
	for pos in ke_smazani:
		mrizka[pos.x][pos.y] = {"typ": -1, "special": Special.ZADNY, "led": false}
				
	skore += ziskane_body
	aktualizuj_ui()
	aktualizuj_obrazovku()
	
	await posun_dolu_s_animaci(true)
	await dopln_mrizku(true)

func zpracuj_tah(je_uvod: bool, posledni_tah: Vector2i = Vector2i(-1, -1)):
	blokovano = true
	var skupiny_shod = najdi_skupiny_shod()
	var je_tah_hrace = true
	
	while skupiny_shod.size() > 0:
		var ke_smazani = {}
		var nove_bomby = []
		
		for skupina in skupiny_shod:
			var pocet = skupina.size()
			var prvni = skupina.front()
			var typ_zviratka = mrizka[prvni.x][prvni.y]["typ"]
			
			var pozice_bomby = prvni
			if posledni_tah in skupina:
				pozice_bomby = posledni_tah

			if not je_uvod:
				if pocet >= 5:
					nove_bomby.append({"pos": pozice_bomby, "typ": typ_zviratka, "special": Special.DUHOVA_KOULE})
				elif pocet == 4:
					nove_bomby.append({"pos": pozice_bomby, "typ": typ_zviratka, "special": Special.BOMBA_KRIZ})

			for pos in skupina:
				ke_smazani[pos] = true

		if not je_uvod and horecka_aktivni:
			var horecka_vybuch = {}
			for pos in ke_smazani.keys():
				for dx in range(-1, 2):
					for dy in range(-1, 2):
						var nx = pos.x + dx
						var ny = pos.y + dy
						if nx >= 0 and nx < SIRKA and ny >= 0 and ny < VYSKA:
							horecka_vybuch[Vector2i(nx, ny)] = true
			for p in horecka_vybuch.keys():
				ke_smazani[p] = true
			sila_otresu = 8.0

		var dodatecne_smazani = {}
		var vybouchla_bomba = false
		for pos in ke_smazani.keys():
			if mrizka[pos.x][pos.y]["special"] == Special.BOMBA_KRIZ:
				vybouchla_bomba = true
				for i in range(SIRKA):
					dodatecne_smazani[Vector2i(i, pos.y)] = true
				for j in range(VYSKA):
					dodatecne_smazani[Vector2i(pos.x, j)] = true
		
		for pos in dodatecne_smazani.keys():
			ke_smazani[pos] = true

		if not je_uvod:
			if vybouchla_bomba:
				sila_otresu = 10.0
			
			if je_tah_hrace:
				nastav_novy_combo_cas()
				if not horecka_aktivni:
					if aktualni_combo > 1:
						combo_text.text = "RYCHLE KOMBO x" + str(aktualni_combo) + "!"
					else:
						combo_text.text = "KOMBO x1 (POSPES!)"
				
			var nasobic = max(1, aktualni_combo) * (2 if horecka_aktivni else 1)
			var ziskane_body = ke_smazani.size() * 10 * nasobic
			var stred = ke_smazani.keys().front()
			vytvor_plovouci_body(stred.x, stred.y, ziskane_body)
			
			skore += ziskane_body
			aktualizuj_ui()
			await animuj_zmizeni(ke_smazani.keys())

		for pos in ke_smazani.keys():
			mrizka[pos.x][pos.y] = {"typ": -1, "special": Special.ZADNY, "led": false}
			
		for b in nove_bomby:
			mrizka[b["pos"].x][b["pos"].y] = {"typ": b["typ"], "special": b["special"], "led": false}

		aktualizuj_obrazovku()
		await posun_dolu_s_animaci(not je_uvod)
		await dopln_mrizku(not je_uvod)

		posledni_tah = Vector2i(-1, -1)
		je_tah_hrace = false
		skupiny_shod = najdi_skupiny_shod()

	blokovano = false

func najdi_skupiny_shod() -> Array:
	var skupiny = []
	var navstivene_h = {}
	var navstivene_v = {}

	for y in range(VYSKA):
		for x in range(SIRKA - 2):
			var pos = Vector2i(x, y)
			if pos in navstivene_h:
				continue
			var t = mrizka[x][y]["typ"]
			if t == -1:
				continue
			
			var skupina = [pos]
			var nx = x + 1
			while nx < SIRKA and mrizka[nx][y]["typ"] == t:
				skupina.append(Vector2i(nx, y))
				nx += 1
				
			if skupina.size() >= 3:
				skupiny.append(skupina)
				for p in skupina:
					navstivene_h[p] = true

	for x in range(SIRKA):
		for y in range(VYSKA - 2):
			var pos = Vector2i(x, y)
			if pos in navstivene_v:
				continue
			var t = mrizka[x][y]["typ"]
			if t == -1:
				continue
			
			var skupina = [pos]
			var ny = y + 1
			while ny < VYSKA and mrizka[x][ny]["typ"] == t:
				skupina.append(Vector2i(x, ny))
				ny += 1
				
			if skupina.size() >= 3:
				skupiny.append(skupina)
				for p in skupina:
					navstivene_v[p] = true

	return skupiny

func posun_dolu_s_animaci(animovat: bool):
	var presuny = []
	for x in range(SIRKA):
		var zustavajici = []
		for y in range(VYSKA):
			if mrizka[x][y]["typ"] != -1:
				zustavajici.append({"data": mrizka[x][y], "stare_y": y})
		for y in range(VYSKA):
			mrizka[x][y] = {"typ": -1, "special": Special.ZADNY, "led": false}
		var cilove_y = VYSKA - 1
		for i in range(zustavajici.size() - 1, -1, -1):
			var polozka = zustavajici[i]
			mrizka[x][cilove_y] = polozka["data"]
			if polozka["stare_y"] != cilove_y:
				presuny.append({"x": x, "od_y": polozka["stare_y"], "do_y": cilove_y})
			cilove_y -= 1

	aktualizuj_obrazovku()
	if animovat and presuny.size() > 0:
		var max_zpozdeni = 0.0
		for p in presuny:
			var kamen = tlacitka[p["x"]][p["do_y"]]["kamen"]
			var vzdalenost = (p["do_y"] - p["od_y"]) * VELIKOST
			var zpozdeni = p["x"] * 0.025
			max_zpozdeni = max(max_zpozdeni, zpozdeni)
			
			kamen.position = Vector2(0.0, -vzdalenost)
			var tw = create_tween()
			tw.tween_property(kamen, "position:y", 0.0, CAS_PADANI).set_delay(zpozdeni).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			tw.tween_property(kamen, "scale", Vector2(1.20, 0.80), 0.06).set_trans(Tween.TRANS_QUAD)
			tw.tween_property(kamen, "scale", Vector2(1.0, 1.0), 0.12).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
			
		await get_tree().create_timer(CAS_PADANI + max_zpozdeni + 0.16).timeout
		for p in presuny:
			var kamen = tlacitka[p["x"]][p["do_y"]]["kamen"]
			kamen.position = Vector2.ZERO
			kamen.scale = Vector2(1.0, 1.0)

func dopln_mrizku(animovat: bool):
	var nove_kusy = []
	for x in range(SIRKA):
		var pocet_prazdnych = 0
		for y in range(VYSKA):
			if mrizka[x][y]["typ"] == -1:
				pocet_prazdnych += 1
				
		var poradi_shora = 0
		for y in range(VYSKA):
			if mrizka[x][y]["typ"] == -1:
				var novy_typ = randi() % OBRAZKY.size()
				mrizka[x][y] = {"typ": novy_typ, "special": Special.ZADNY, "led": false}
				aktualizuj_jedno_policko(x, y)
				if animovat:
					var vyska_start = (pocet_prazdnych - poradi_shora) * VELIKOST
					tlacitka[x][y]["kamen"].position = Vector2(0.0, -vyska_start)
					nove_kusy.append({"x": x, "y": y})
					poradi_shora += 1

	if animovat and nove_kusy.size() > 0:
		var max_zpozdeni = 0.0
		for n in nove_kusy:
			var kamen = tlacitka[n["x"]][n["y"]]["kamen"]
			var zpozdeni = n["x"] * 0.025
			max_zpozdeni = max(max_zpozdeni, zpozdeni)
			
			var tw = create_tween()
			tw.tween_property(kamen, "position:y", 0.0, CAS_PADANI).set_delay(zpozdeni).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			tw.tween_property(kamen, "scale", Vector2(1.20, 0.80), 0.06).set_trans(Tween.TRANS_QUAD)
			tw.tween_property(kamen, "scale", Vector2(1.0, 1.0), 0.12).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
			
		await get_tree().create_timer(CAS_PADANI + max_zpozdeni + 0.16).timeout
		for n in nove_kusy:
			var kamen = tlacitka[n["x"]][n["y"]]["kamen"]
			kamen.position = Vector2.ZERO
			kamen.scale = Vector2(1.0, 1.0)

func aktualizuj_obrazovku():
	for x in range(SIRKA):
		for y in range(VYSKA):
			aktualizuj_jedno_policko(x, y)

func aktualizuj_jedno_policko(x: int, y: int):
	var data = mrizka[x][y]
	var ui = tlacitka[x][y]
	var kamen = ui["kamen"]
	var obr = ui["obrazek"]
	
	kamen.position = Vector2.ZERO
	kamen.modulate = Color(1, 1, 1, 1)
	
	if data["typ"] == -1:
		kamen.visible = false
		obr.texture = null
	else:
		kamen.visible = true
		obr.texture = OBRAZKY[data["typ"]]
		
	if data["special"] == Special.ZADNY:
		kamen.scale = Vector2(1.0, 1.0)
		
	var barva_podkladu = Color(0.15, 0.35, 0.5) if data["led"] else Color(0.14, 0.16, 0.20)
	ui["podklad"].add_theme_stylebox_override("panel", vytvor_styl_policka(barva_podkladu, data["led"]))
		
	var barva_kamene = Color(0.20, 0.23, 0.29)
	if data["led"]:
		barva_kamene = Color(0.18, 0.42, 0.60)
	elif vybrane == Vector2i(x, y):
		barva_kamene = Color(0.4, 0.55, 0.75)
	elif data["special"] == Special.BOMBA_KRIZ:
		barva_kamene = Color(0.75, 0.55, 0.1)
	elif data["special"] == Special.DUHOVA_KOULE:
		barva_kamene = Color(0.6, 0.2, 0.8)
		
	kamen.add_theme_stylebox_override("panel", vytvor_styl_policka(barva_kamene, false))

	if data["led"]:
		ui["znak"].text = "*"
	elif data["special"] == Special.BOMBA_KRIZ:
		ui["znak"].text = "B"
	elif data["special"] == Special.DUHOVA_KOULE:
		ui["znak"].text = "S"
	else:
		ui["znak"].text = ""

func zkontroluj_konec_hry():
	if tahy <= 0:
		blokovano = true
		horecka_aktivni = false
		aktualni_combo = 0
		combo_lista.visible = false
		combo_text.text = ""
		konec_skore_text.text = "Ziskal jsi " + str(skore) + " bodu!"
		konec_panel.visible = true
