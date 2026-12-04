extends Node2D

const SIRKA = 6
const VYSKA = 6
const VELIKOST = 75
const HERNI_CAS_START = 60.0
const COMBO_CAS_LIMIT = 4.5
const COMBO_ZKRACENI = 0.4
const COMBO_MIN_CAS = 1.5
const MIN_TAH_PIXELY = 28.0

const HORECKA_COMBO_CIL = 5
const HORECKA_TRVANI = 6.0
const POCET_LEDU_START = 6

const MINI_CAS_START = 9.0
const MINI_CAS_ZKRACENI = 0.5
const MINI_CAS_MIN = 0.5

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

enum Special { ZADNY, BOMBA_SLOUPEC, DUHOVA_KOULE }

var mrizka = []
var tlacitka = []
var vybrane = null
var skore = 0
var nejvyssi_skore = 0
var prekonan_rekord = false
var zbyvajici_cas = HERNI_CAS_START
var posledni_led_cas = HERNI_CAS_START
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

var hravy_font: SystemFont
var ikona_sloupec_tex: ImageTexture
var ikona_super_tex: ImageTexture
var ikona_led_tex: ImageTexture
var ikona_koruna_tex: ImageTexture
var ikona_ohen_tex: ImageTexture

var hraci_deska: Panel
var skore_text: Label
var cas_lista: ProgressBar
var cas_popisek: Label
var combo_text: Label
var combo_lista: ProgressBar
var uvodni_panel: ColorRect
var menu_rekord_text: Label
var konec_panel: Panel
var konec_skore_text: Label
var konec_rekord_text: Label

var mini_panel: Panel
var mini_hladovec_obr: TextureRect
var mini_bublina_ikony = []
var mini_trpelivost_lista: ProgressBar
var mini_tlacitka = []
var mini_typy_tlacitek = [0, 1, 2]
var mini_cilove_typy = [0, 1, 2]
var mini_krok = 0
var mini_nakrmeno_celkem = 0
var mini_aktualni_limit = MINI_CAS_START
var mini_cas = MINI_CAS_START

func _ready():
	vytvor_graficke_ikony()
	vytvor_hravy_font()
	nacti_rekord()
	vytvor_ui()
	vytvor_minihru_ui()
	vytvor_mrizku()
	vytvor_uvodni_obrazovku()
func vytvor_graficke_ikony():
	var img_s = Image.create(32, 32, false, Image.FORMAT_RGBA8)
	img_s.fill(Color(0, 0, 0, 0))
	for x in range(32):
		for y in range(32):
			var d = Vector2(x - 15.5, y - 15.5).length()
			if d <= 14.5:
				img_s.set_pixel(x, y, Color(0.15, 0.1, 0.02, 0.95) if d > 12.5 else Color(1.0, 0.82, 0.15, 1.0))
			var dx = abs(x - 15.5)
			if (y >= 4 and y <= 11 and dx <= (y - 4) * 0.9) or (y >= 20 and y <= 27 and dx <= (27 - y) * 0.9) or (y >= 11 and y <= 20 and dx <= 2.2):
				img_s.set_pixel(x, y, Color(0.15, 0.08, 0.0, 1.0))
	ikona_sloupec_tex = ImageTexture.create_from_image(img_s)

	var img_d = Image.create(32, 32, false, Image.FORMAT_RGBA8)
	img_d.fill(Color(0, 0, 0, 0))
	for x in range(32):
		for y in range(32):
			var v = Vector2(x - 15.5, y - 15.5)
			var d = v.length()
			if d <= 14.5:
				var uhel = (atan2(v.y, v.x) + PI) / TAU
				var duhova = Color.from_hsv(uhel, 0.85, 1.0)
				img_d.set_pixel(x, y, Color.WHITE if d > 12.5 else duhova)
			var ax = abs(v.x)
			var ay = abs(v.y)
			if (ax + ay <= 9.5 and (ax <= 2.2 or ay <= 2.2)) or (ax <= 6.5 and ay <= 6.5 and abs(ax - ay) <= 1.8):
				img_d.set_pixel(x, y, Color.WHITE)
	ikona_super_tex = ImageTexture.create_from_image(img_d)

	var img_l = Image.create(32, 32, false, Image.FORMAT_RGBA8)
	img_l.fill(Color(0, 0, 0, 0))
	for x in range(32):
		for y in range(32):
			var v = Vector2(x - 15.5, y - 15.5)
			var ax = abs(v.x)
			var ay = abs(v.y)
			if (ax <= 12 and ay <= 1.8) or (ay <= 12 and ax <= 1.8) or (ax <= 8.5 and ay <= 8.5 and abs(ax - ay) <= 1.8):
				img_l.set_pixel(x, y, Color(0.75, 0.96, 1.0, 1.0))
	ikona_led_tex = ImageTexture.create_from_image(img_l)

	var img_k = Image.create(32, 32, false, Image.FORMAT_RGBA8)
	img_k.fill(Color(0, 0, 0, 0))
	for x in range(4, 28):
		for y in range(8, 26):
			var hrot = 0
			if x < 11: hrot = 8 + (x - 4)
			elif x < 16: hrot = 15 - (x - 11)
			elif x < 21: hrot = 10 + (x - 16)
			else: hrot = 15 - (x - 21)
			if y >= hrot:
				img_k.set_pixel(x, y, Color(1.0, 0.85, 0.15, 1.0))
	ikona_koruna_tex = ImageTexture.create_from_image(img_k)

	var img_o = Image.create(32, 32, false, Image.FORMAT_RGBA8)
	img_o.fill(Color(0, 0, 0, 0))
	for x in range(32):
		for y in range(32):
			var v = Vector2(x - 15.5, y - 18.0)
			if v.length() <= 10.0 and y >= 8:
				img_o.set_pixel(x, y, Color(1.0, 0.45, 0.1, 1.0) if v.length() > 5.5 else Color(1.0, 0.9, 0.2, 1.0))
	ikona_ohen_tex = ImageTexture.create_from_image(img_o)
func vytvor_hravy_font():
	hravy_font = SystemFont.new()
	hravy_font.font_names = PackedStringArray(["Fredoka", "Bubblegum Sans", "Comic Sans MS", "Chalkboard SE", "casual", "sans-serif"])
	hravy_font.font_weight = 900
	hravy_font.oversampling = 2.0
	hravy_font.generate_mipmaps = true

func aplikuj_hravy_styl(prvek: Control, velikost: int, barva: Color = Color.WHITE, obrys: int = 5):
	prvek.add_theme_font_override("font", hravy_font)
	prvek.add_theme_font_size_override("font_size", velikost)
	prvek.add_theme_color_override("font_color", barva)
	if obrys > 0:
		prvek.add_theme_color_override("font_outline_color", Color(0.12, 0.05, 0.22))
		prvek.add_theme_constant_override("outline_size", obrys)

func nacti_rekord():
	var cfg = ConfigFile.new()
	if cfg.load("user://rekord.cfg") == OK:
		nejvyssi_skore = int(cfg.get_value("hra", "nejvyssi_skore", 0))

func uloz_rekord():
	var cfg = ConfigFile.new()
	cfg.set_value("hra", "nejvyssi_skore", nejvyssi_skore)
	cfg.save("user://rekord.cfg")

func vytvor_styl_baru(barva: Color) -> StyleBoxFlat:
	var sb = StyleBoxFlat.new()
	sb.bg_color = barva
	sb.set_corner_radius_all(9)
	return sb

func vytvor_ui():
	skore_text = Label.new()
	skore_text.position = Vector2(40, 14)
	aplikuj_hravy_styl(skore_text, 26, Color(1.0, 0.9, 0.3), 5)
	add_child(skore_text)

	var cas_nadpis = Label.new()
	cas_nadpis.text = "CAS"
	cas_nadpis.position = Vector2(280, 18)
	cas_nadpis.size = Vector2(220, 26)
	cas_nadpis.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	aplikuj_hravy_styl(cas_nadpis, 18, Color(0.6, 0.88, 1.0), 4)
	add_child(cas_nadpis)

	combo_lista = ProgressBar.new()
	combo_lista.position = Vector2(40, 52)
	combo_lista.size = Vector2(220, 18)
	combo_lista.max_value = COMBO_CAS_LIMIT
	combo_lista.show_percentage = false
	combo_lista.visible = false
	combo_lista.add_theme_stylebox_override("background", vytvor_styl_baru(Color(0.14, 0.17, 0.24)))
	combo_lista.add_theme_stylebox_override("fill", vytvor_styl_baru(Color(0.2, 0.9, 0.3)))
	add_child(combo_lista)

	combo_text = Label.new()
	combo_text.position = Vector2(40, 72)
	combo_text.size = Vector2(220, 22)
	combo_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	aplikuj_hravy_styl(combo_text, 15, Color(1.0, 0.85, 0.2), 3)
	add_child(combo_text)

	cas_lista = ProgressBar.new()
	cas_lista.position = Vector2(280, 52)
	cas_lista.size = Vector2(220, 18)
	cas_lista.max_value = HERNI_CAS_START
	cas_lista.value = HERNI_CAS_START
	cas_lista.show_percentage = false
	cas_lista.add_theme_stylebox_override("background", vytvor_styl_baru(Color(0.14, 0.17, 0.24)))
	cas_lista.add_theme_stylebox_override("fill", vytvor_styl_baru(Color(0.2, 0.72, 0.95)))
	add_child(cas_lista)

	cas_popisek = Label.new()
	cas_popisek.position = Vector2(280, 72)
	cas_popisek.size = Vector2(220, 22)
	cas_popisek.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	aplikuj_hravy_styl(cas_popisek, 15, Color.WHITE, 3)
	add_child(cas_popisek)
	konec_panel = Panel.new()
	konec_panel.size = Vector2(460, 380)
	konec_panel.position = Vector2(40, 220)
	var styl_konec = vytvor_styl_policka(Color(0.16, 0.10, 0.28, 0.97), false)
	styl_konec.set_border_width_all(4)
	styl_konec.border_color = Color(1.0, 0.82, 0.2)
	konec_panel.add_theme_stylebox_override("panel", styl_konec)
	konec_panel.z_index = 20
	konec_panel.visible = false
	add_child(konec_panel)

	var nadpis = Label.new()
	nadpis.text = "CAS VYPRSEL!"
	nadpis.size = Vector2(460, 60)
	nadpis.position = Vector2(0, 28)
	nadpis.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	aplikuj_hravy_styl(nadpis, 38, Color(1.0, 0.4, 0.35), 5)
	konec_panel.add_child(nadpis)

	konec_skore_text = Label.new()
	konec_skore_text.size = Vector2(460, 50)
	konec_skore_text.position = Vector2(0, 105)
	konec_skore_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	aplikuj_hravy_styl(konec_skore_text, 28, Color.WHITE, 4)
	konec_panel.add_child(konec_skore_text)

	konec_rekord_text = Label.new()
	konec_rekord_text.size = Vector2(460, 45)
	konec_rekord_text.position = Vector2(0, 165)
	konec_rekord_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	aplikuj_hravy_styl(konec_rekord_text, 24, Color(1.0, 0.85, 0.2), 4)
	konec_panel.add_child(konec_rekord_text)

	var tlacitko_menu = Button.new()
	tlacitko_menu.text = "DO MENU"
	tlacitko_menu.size = Vector2(195, 72)
	tlacitko_menu.position = Vector2(28, 245)
	aplikuj_hravy_styl(tlacitko_menu, 22, Color.WHITE, 4)
	tlacitko_menu.add_theme_stylebox_override("normal", vytvor_styl_policka(Color(0.28, 0.36, 0.72), false))
	tlacitko_menu.add_theme_stylebox_override("hover", vytvor_styl_policka(Color(0.36, 0.45, 0.84), false))
	tlacitko_menu.add_theme_stylebox_override("pressed", vytvor_styl_policka(Color(0.20, 0.26, 0.56), false))
	tlacitko_menu.pressed.connect(navrat_do_menu)
	konec_panel.add_child(tlacitko_menu)

	var tlacitko_restart = Button.new()
	tlacitko_restart.text = "HRAT ZNOVU"
	tlacitko_restart.size = Vector2(195, 72)
	tlacitko_restart.position = Vector2(237, 245)
	aplikuj_hravy_styl(tlacitko_restart, 22, Color.WHITE, 4)
	tlacitko_restart.add_theme_stylebox_override("normal", vytvor_styl_policka(Color(0.18, 0.78, 0.36), false))
	tlacitko_restart.add_theme_stylebox_override("hover", vytvor_styl_policka(Color(0.24, 0.86, 0.44), false))
	tlacitko_restart.add_theme_stylebox_override("pressed", vytvor_styl_policka(Color(0.14, 0.62, 0.28), false))
	tlacitko_restart.pressed.connect(nova_hra)
	konec_panel.add_child(tlacitko_restart)


func vytvor_minihru_ui():
	mini_panel = Panel.new()
	mini_panel.position = Vector2(39, 576)
	mini_panel.size = Vector2(462, 272)
	var st = vytvor_styl_policka(Color(0.16, 0.11, 0.30, 0.95), false)
	st.set_corner_radius_all(22)
	st.set_border_width_all(3)
	st.border_color = Color(0.55, 0.35, 0.85)
	mini_panel.add_theme_stylebox_override("panel", st)
	add_child(mini_panel)

	var mini_nadpis = Label.new()
	mini_nadpis.text = "NAKRM MLADE 3x! (+2s)"
	mini_nadpis.size = Vector2(462, 30)
	mini_nadpis.position = Vector2(0, 8)
	mini_nadpis.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	aplikuj_hravy_styl(mini_nadpis, 18, Color(0.75, 0.92, 1.0), 3)
	mini_panel.add_child(mini_nadpis)

	mini_hladovec_obr = TextureRect.new()
	mini_hladovec_obr.position = Vector2(20, 66)
	mini_hladovec_obr.size = Vector2(88, 88)
	mini_hladovec_obr.pivot_offset = Vector2(44, 44)
	mini_hladovec_obr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mini_hladovec_obr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	mini_panel.add_child(mini_hladovec_obr)

	var bublina = Panel.new()
	bublina.position = Vector2(116, 42)
	bublina.size = Vector2(58, 134)
	var sb_bub = vytvor_styl_policka(Color(0.96, 0.97, 1.0), false)
	sb_bub.set_corner_radius_all(20)
	sb_bub.set_border_width_all(4)
	sb_bub.border_color = Color(1.0, 0.78, 0.15)
	bublina.add_theme_stylebox_override("panel", sb_bub)
	mini_panel.add_child(bublina)

	for k in range(3):
		var ik_bub = TextureRect.new()
		ik_bub.position = Vector2(11, 8 + k * 40)
		ik_bub.size = Vector2(36, 36)
		ik_bub.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ik_bub.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		bublina.add_child(ik_bub)
		mini_bublina_ikony.append(ik_bub)

	# 5 tlacitek (3 nahore, 2 dole) pro vsechna zviratka
	var pozice_tlacitek = [
		Vector2(194, 46),
		Vector2(276, 46),
		Vector2(358, 46),
		Vector2(235, 114),
		Vector2(317, 114)
	]

	for i in range(5):
		var btn = Button.new()
		btn.position = pozice_tlacitek[i]
		btn.size = Vector2(74, 62)
		var sb_btn = vytvor_styl_policka(Color(0.25, 0.20, 0.44), false)
		sb_btn.set_corner_radius_all(16)
		sb_btn.set_border_width_all(3)
		sb_btn.border_color = Color(0.5, 0.75, 1.0)
		btn.add_theme_stylebox_override("normal", sb_btn)
		btn.add_theme_stylebox_override("hover", vytvor_styl_policka(Color(0.35, 0.28, 0.58), false))
		btn.add_theme_stylebox_override("pressed", vytvor_styl_policka(Color(0.18, 0.14, 0.32), false))
		btn.pressed.connect(klik_na_minihru.bind(i))
		mini_panel.add_child(btn)

		var ikona = TextureRect.new()
		ikona.position = Vector2(14, 8)
		ikona.size = Vector2(46, 46)
		ikona.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ikona.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ikona.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(ikona)
		mini_tlacitka.append({"btn": btn, "ikona": ikona})

	mini_trpelivost_lista = ProgressBar.new()
	mini_trpelivost_lista.position = Vector2(26, 188)
	mini_trpelivost_lista.size = Vector2(410, 22)
	mini_trpelivost_lista.max_value = MINI_CAS_START
	mini_trpelivost_lista.value = MINI_CAS_START
	mini_trpelivost_lista.show_percentage = false
	mini_trpelivost_lista.add_theme_stylebox_override("background", vytvor_styl_baru(Color(0.10, 0.08, 0.20)))
	mini_trpelivost_lista.add_theme_stylebox_override("fill", vytvor_styl_baru(Color(0.25, 0.88, 0.42)))
	mini_panel.add_child(mini_trpelivost_lista)

	var mini_info = Label.new()
	mini_info.text = "Chyba nebo konec casu = +1 LED v mrizce!"
	mini_info.size = Vector2(462, 28)
	mini_info.position = Vector2(0, 220)
	mini_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	aplikuj_hravy_styl(mini_info, 15, Color(0.65, 0.85, 1.0), 2)
	mini_panel.add_child(mini_info)

func pridej_ikonu_do_radku(rodic: Control, tex: Texture2D, velikost: int = 38):
	var tr = TextureRect.new()
	tr.texture = tex
	tr.custom_minimum_size = Vector2(velikost, velikost)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rodic.add_child(tr)

func pridej_text_do_radku(rodic: Control, txt: String, velikost: int = 24, barva: Color = Color.WHITE):
	var lbl = Label.new()
	lbl.text = txt
	aplikuj_hravy_styl(lbl, velikost, barva, 4)
	rodic.add_child(lbl)

func vytvor_uvodni_obrazovku():
	uvodni_panel = ColorRect.new()
	uvodni_panel.size = Vector2(540, 960)
	uvodni_panel.position = Vector2.ZERO
	uvodni_panel.color = Color(0.18, 0.09, 0.34, 1.0)
	uvodni_panel.z_index = 25
	add_child(uvodni_panel)

	var pozice_dekor = [Vector2(35, 50), Vector2(435, 65), Vector2(25, 340), Vector2(445, 320), Vector2(40, 810), Vector2(435, 800)]
	for i in range(pozice_dekor.size()):
		var dek = TextureRect.new()
		dek.texture = OBRAZKY[i % OBRAZKY.size()]
		dek.size = Vector2(64, 64)
		dek.position = pozice_dekor[i]
		dek.rotation_degrees = -18.0 if i % 2 == 0 else 18.0
		dek.modulate = Color(1, 1, 1, 0.22)
		dek.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		dek.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		uvodni_panel.add_child(dek)

	var logo_karta = Panel.new()
	logo_karta.size = Vector2(146, 146)
	logo_karta.position = Vector2(197, 45)
	var styl_logo = vytvor_styl_policka(Color(1.0, 0.55, 0.12), false)
	styl_logo.set_corner_radius_all(73)
	styl_logo.set_border_width_all(6)
	styl_logo.border_color = Color(1.0, 0.92, 0.25)
	logo_karta.add_theme_stylebox_override("panel", styl_logo)
	uvodni_panel.add_child(logo_karta)

	var stred_loga = CenterContainer.new()
	stred_loga.size = logo_karta.size
	logo_karta.add_child(stred_loga)

	var logo_obr = TextureRect.new()
	logo_obr.texture = OBRAZKY.front()
	logo_obr.custom_minimum_size = Vector2(104, 104)
	logo_obr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo_obr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	stred_loga.add_child(logo_obr)

	var titul = Label.new()
	titul.text = "ZVIRATKOVE\nMATCH 3"
	titul.size = Vector2(540, 125)
	titul.position = Vector2(0, 202)
	titul.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	aplikuj_hravy_styl(titul, 48, Color(1.0, 0.9, 0.2), 8)
	uvodni_panel.add_child(titul)

	var rekord_karta = Panel.new()
	rekord_karta.size = Vector2(300, 56)
	rekord_karta.position = Vector2(120, 338)
	var styl_rekord = vytvor_styl_policka(Color(0.95, 0.65, 0.08), false)
	styl_rekord.set_corner_radius_all(28)
	styl_rekord.set_border_width_all(4)
	styl_rekord.border_color = Color(1.0, 0.96, 0.5)
	rekord_karta.add_theme_stylebox_override("panel", styl_rekord)
	uvodni_panel.add_child(rekord_karta)

	var rekord_box = HBoxContainer.new()
	rekord_box.size = rekord_karta.size
	rekord_box.alignment = BoxContainer.ALIGNMENT_CENTER
	rekord_box.add_theme_constant_override("separation", 10)
	rekord_karta.add_child(rekord_box)

	pridej_ikonu_do_radku(rekord_box, ikona_koruna_tex, 32)
	menu_rekord_text = Label.new()
	menu_rekord_text.text = str(nejvyssi_skore)
	aplikuj_hravy_styl(menu_rekord_text, 28, Color.WHITE, 5)
	rekord_box.add_child(menu_rekord_text)

	var karty_data = [
		{"barva": Color(0.14, 0.48, 0.85), "okraj": Color(0.4, 0.8, 1.0)},
		{"barva": Color(0.55, 0.18, 0.78), "okraj": Color(0.88, 0.5, 1.0)},
		{"barva": Color(0.12, 0.58, 0.72), "okraj": Color(0.5, 0.95, 1.0)},
		{"barva": Color(0.88, 0.32, 0.14), "okraj": Color(1.0, 0.75, 0.25)}
	]

	for i in range(4):
		var karta = Panel.new()
		karta.size = Vector2(440, 66)
		karta.position = Vector2(50, 415 + i * 78)
		var st = vytvor_styl_policka(karty_data[i]["barva"], false)
		st.set_corner_radius_all(20)
		st.set_border_width_all(3)
		st.border_color = karty_data[i]["okraj"]
		karta.add_theme_stylebox_override("panel", st)
		uvodni_panel.add_child(karta)

		var radek = HBoxContainer.new()
		radek.size = karta.size
		radek.alignment = BoxContainer.ALIGNMENT_CENTER
		radek.add_theme_constant_override("separation", 12)
		karta.add_child(radek)

		if i == 0:
			pridej_text_do_radku(radek, "4x", 24, Color(1.0, 0.92, 0.3))
			pridej_ikonu_do_radku(radek, OBRAZKY[1], 36)
			pridej_text_do_radku(radek, "=", 24)
			pridej_ikonu_do_radku(radek, ikona_sloupec_tex, 38)
			pridej_text_do_radku(radek, "(2x = +)", 20, Color(0.85, 0.95, 1.0))
		elif i == 1:
			pridej_text_do_radku(radek, "5x", 24, Color(1.0, 0.92, 0.3))
			pridej_ikonu_do_radku(radek, OBRAZKY[2], 36)
			pridej_text_do_radku(radek, "=", 24)
			pridej_ikonu_do_radku(radek, ikona_super_tex, 38)
			pridej_text_do_radku(radek, "(2x = ALL)", 20, Color(1.0, 0.85, 1.0))
		elif i == 2:
			pridej_ikonu_do_radku(radek, ikona_led_tex, 36)
			pridej_text_do_radku(radek, "=", 24)
			pridej_ikonu_do_radku(radek, OBRAZKY[3], 32)
			pridej_ikonu_do_radku(radek, OBRAZKY[3], 32)
			pridej_ikonu_do_radku(radek, OBRAZKY[3], 32)
		elif i == 3:
			pridej_text_do_radku(radek, "5x COMBO =", 22, Color(1.0, 0.95, 0.4))
			pridej_ikonu_do_radku(radek, ikona_ohen_tex, 38)
			pridej_text_do_radku(radek, "3x3!", 24, Color.WHITE)

	var tlacitko_start = Button.new()
	tlacitko_start.text = "HRAT!"
	tlacitko_start.size = Vector2(310, 92)
	tlacitko_start.position = Vector2(115, 755)
	aplikuj_hravy_styl(tlacitko_start, 38, Color.WHITE, 6)
	var btn_norm = vytvor_styl_policka(Color(0.16, 0.80, 0.36), false)
	btn_norm.set_corner_radius_all(30)
	btn_norm.set_border_width_all(4)
	btn_norm.border_color = Color(0.65, 1.0, 0.72)
	tlacitko_start.add_theme_stylebox_override("normal", btn_norm)
	tlacitko_start.add_theme_stylebox_override("hover", vytvor_styl_policka(Color(0.22, 0.88, 0.44), false))
	tlacitko_start.add_theme_stylebox_override("pressed", vytvor_styl_policka(Color(0.12, 0.65, 0.28), false))
	tlacitko_start.pressed.connect(spust_z_menu)
	uvodni_panel.add_child(tlacitko_start)
func aktualizuj_bublinu_minihry():
	for k in range(3):
		mini_bublina_ikony[k].texture = OBRAZKY[mini_cilove_typy[k]]
		if k < mini_krok:
			mini_bublina_ikony[k].modulate = Color(0.35, 0.35, 0.35, 0.45)
		elif k == mini_krok:
			mini_bublina_ikony[k].modulate = Color(1.0, 1.0, 1.0, 1.0)
		else:
			mini_bublina_ikony[k].modulate = Color(0.85, 0.85, 0.85, 0.85)

func nove_zadani_minihry():
	mini_aktualni_limit = max(MINI_CAS_MIN, MINI_CAS_START - mini_nakrmeno_celkem * MINI_CAS_ZKRACENI)
	mini_cas = mini_aktualni_limit
	mini_krok = 0
	mini_trpelivost_lista.max_value = mini_aktualni_limit
	mini_trpelivost_lista.value = mini_aktualni_limit
	mini_hladovec_obr.modulate = Color.WHITE
	mini_hladovec_obr.texture = OBRAZKY[randi() % OBRAZKY.size()]
	
	var vsechny = []
	for k in range(OBRAZKY.size()):
		vsechny.append(k)
	vsechny.shuffle()
	
	mini_typy_tlacitek = vsechny
	for i in range(5):
		mini_tlacitka[i]["ikona"].texture = OBRAZKY[mini_typy_tlacitek[i]]
	for j in range(3):
		mini_cilove_typy[j] = randi() % OBRAZKY.size()
	
	aktualizuj_bublinu_minihry()

func vytvor_plovouci_text_mini(txt: String, barva: Color):
	var lbl = Label.new()
	lbl.text = txt
	lbl.position = Vector2(35, 605)
	lbl.size = Vector2(180, 40)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.z_index = 18
	aplikuj_hravy_styl(lbl, 26, barva, 4)
	add_child(lbl)
	
	var tw = create_tween().set_parallel(true)
	tw.tween_property(lbl, "position:y", lbl.position.y - 45.0, 0.75).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "modulate:a", 0.0, 0.75).set_delay(0.2)
	tw.chain().tween_callback(lbl.queue_free)

func odmraz_nahodny_led():
	var zamrzle = []
	for x in range(SIRKA):
		for y in range(VYSKA):
			if mrizka[x][y]["led"]:
				zamrzle.append(Vector2i(x, y))
	if zamrzle.size() > 0:
		var p = zamrzle[randi() % zamrzle.size()]
		mrizka[p.x][p.y]["led"] = false
		vytvor_jiskry(p.x, p.y, mrizka[p.x][p.y]["typ"], true)
		aktualizuj_jedno_policko(p.x, p.y)

func klik_na_minihru(index: int):
	if not hra_bezi or zbyvajici_cas <= 0:
		return
	if mini_typy_tlacitek[index] == mini_cilove_typy[mini_krok]:
		mini_krok += 1
		aktualizuj_bublinu_minihry()
		var tw_maly = create_tween()
		tw_maly.tween_property(mini_hladovec_obr, "scale", Vector2(1.14, 1.14), 0.08)
		tw_maly.tween_property(mini_hladovec_obr, "scale", Vector2(1.0, 1.0), 0.08)
		
		if mini_krok >= 3:
			mini_nakrmeno_celkem += 1
			zbyvajici_cas = min(HERNI_CAS_START, zbyvajici_cas + 2.0)
			skore += 50
			aktualizuj_ui()
			odmraz_nahodny_led()
			vytvor_plovouci_text_mini("+2s -LED!", Color(0.3, 1.0, 0.45))
			nove_zadani_minihry()
	else:
		pridej_nahodny_led(1)
		sila_otresu = 8.0
		vytvor_plovouci_text_mini("CHYBA! +LED", Color(1.0, 0.3, 0.3))
		nove_zadani_minihry()

func spust_z_menu():
	uvodni_panel.visible = false
	hra_bezi = true
	nova_hra()

func navrat_do_menu():
	hra_bezi = false
	blokovano = true
	konec_panel.visible = false
	if menu_rekord_text:
		menu_rekord_text.text = str(nejvyssi_skore)
	uvodni_panel.visible = true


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

	if hra_bezi and zbyvajici_cas > 0:
		zbyvajici_cas -= delta
		if zbyvajici_cas <= 0:
			zbyvajici_cas = 0.0
			aktualizuj_ui()
			ukonci_hru_cas()
			return
		aktualizuj_ui()
		
		mini_cas -= delta
		mini_trpelivost_lista.value = mini_cas
		var mpom = mini_cas / mini_aktualni_limit
		if mpom > 0.5:
			mini_trpelivost_lista.add_theme_stylebox_override("fill", vytvor_styl_baru(Color(0.25, 0.88, 0.42)))
		elif mpom > 0.25:
			mini_trpelivost_lista.add_theme_stylebox_override("fill", vytvor_styl_baru(Color(1.0, 0.72, 0.15)))
		else:
			mini_trpelivost_lista.add_theme_stylebox_override("fill", vytvor_styl_baru(Color(0.95, 0.22, 0.25)))
			
		if mini_cas <= 0:
			pridej_nahodny_led(1)
			sila_otresu = 8.0
			vytvor_plovouci_text_mini("POZDE! +LED", Color(0.55, 0.9, 1.0))
			nove_zadani_minihry()
		
		if posledni_led_cas - zbyvajici_cas >= 15.0:
			posledni_led_cas = zbyvajici_cas
			if not blokovano:
				pridej_nahodny_led(1)

	if hra_bezi:
		cas_pulzu += delta * 6.0
		var pulz_scale = 1.0 + sin(cas_pulzu) * 0.06
		for x in range(SIRKA):
			for y in range(VYSKA):
				if mrizka[x][y]["special"] != Special.ZADNY and not blokovano and not tazeni_aktivni:
					tlacitka[x][y]["kamen"].scale = Vector2(pulz_scale, pulz_scale)

	if hra_bezi and horecka_aktivni and zbyvajici_cas > 0:
		if not blokovano:
			horecka_cas -= delta
			combo_lista.value = horecka_cas
			var blik = 0.8 + sin(cas_pulzu * 2.5) * 0.2
			combo_lista.add_theme_stylebox_override("fill", vytvor_styl_baru(Color(1.0, 0.85 * blik, 0.1)))
			combo_text.text = "HORECKA! EXPLODUJI TROJICE!"
		if horecka_cas <= 0:
			horecka_aktivni = false
			aktualni_combo = 0
			combo_lista.visible = false
			combo_text.text = ""
		return

	if hra_bezi and aktualni_combo > 0 and zbyvajici_cas > 0:
		if not blokovano:
			zbyvajici_combo_cas -= delta
			combo_lista.value = zbyvajici_combo_cas
			var pomer = zbyvajici_combo_cas / combo_lista.max_value
			var barva_baru: Color
			if pomer > 0.5:
				var t = (1.0 - pomer) * 2.0
				barva_baru = Color(0.2, 0.9, 0.3).lerp(Color(1.0, 0.65, 0.1), t)
			else:
				var t = (0.5 - pomer) * 2.0
				barva_baru = Color(1.0, 0.65, 0.1).lerp(Color(1.0, 0.15, 0.15), t)
			combo_lista.add_theme_stylebox_override("fill", vytvor_styl_baru(barva_baru))
		if zbyvajici_combo_cas <= 0:
			aktualni_combo = 0
			combo_lista.visible = false
			combo_text.text = ""
func vytvor_styl_policka(barva: Color, je_led: bool = false, typ_special: int = Special.ZADNY) -> StyleBoxFlat:
	var styl = StyleBoxFlat.new()
	styl.bg_color = barva
	styl.set_corner_radius_all(12)
	if je_led:
		styl.set_border_width_all(4)
		styl.border_color = Color(0.55, 0.9, 1.0)
	elif typ_special == Special.BOMBA_SLOUPEC:
		styl.set_border_width_all(3)
		styl.border_color = Color(1.0, 0.88, 0.2)
	elif typ_special == Special.DUHOVA_KOULE:
		styl.set_border_width_all(3)
		styl.border_color = Color(0.95, 0.5, 1.0)
	else:
		styl.shadow_color = Color(0, 0, 0, 0.3)
		styl.shadow_size = 3
		styl.shadow_offset = Vector2(0, 2)
	return styl

func vytvor_mrizku():
	hraci_deska = Panel.new()
	hraci_deska.position = Vector2(39, 100)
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

			var odznak = TextureRect.new()
			odznak.size = Vector2(26, 26)
			odznak.position = Vector2(kamen.size.x - 28, kamen.size.y - 28)
			odznak.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			odznak.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			odznak.mouse_filter = Control.MOUSE_FILTER_IGNORE
			kamen.add_child(odznak)
			
			tlacitka[x].append({"podklad": podklad, "kamen": kamen, "obrazek": obrazek, "odznak": odznak})

func vytvor_jiskry(gx: int, gy: int, typ_zviratka: int, je_led: bool = false):
	var stred = Vector2(gx * VELIKOST + 48 + VELIKOST / 2.0, gy * VELIKOST + 109 + VELIKOST / 2.0)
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
	popisek.position = Vector2(gx * VELIKOST + 48, gy * VELIKOST + 99)
	popisek.size = Vector2(VELIKOST, 40)
	popisek.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	popisek.z_index = 12
	aplikuj_hravy_styl(popisek, 28, Color(1.0, 0.95, 0.3), 5)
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
	prekonan_rekord = false
	mini_nakrmeno_celkem = 0
	zbyvajici_cas = HERNI_CAS_START
	posledni_led_cas = HERNI_CAS_START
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
	nove_zadani_minihry()

	for x in range(SIRKA):
		for y in range(VYSKA):
			mrizka[x][y] = {"typ": -1, "special": Special.ZADNY, "led": false}

	dopln_mrizku(false)
	await zpracuj_tah(true)
	pridej_nahodny_led(POCET_LEDU_START)
func aktualizuj_ui():
	skore_text.text = "Skore: " + str(skore)
	if skore > nejvyssi_skore:
		nejvyssi_skore = skore
		prekonan_rekord = true
		uloz_rekord()
		if menu_rekord_text:
			menu_rekord_text.text = str(nejvyssi_skore)
			
	cas_lista.value = zbyvajici_cas
	var sekundy = int(ceil(zbyvajici_cas))
	cas_popisek.text = str(sekundy) + " s"
	
	if sekundy <= 10:
		cas_lista.add_theme_stylebox_override("fill", vytvor_styl_baru(Color(0.95, 0.22, 0.22)))
	elif sekundy <= 25:
		cas_lista.add_theme_stylebox_override("fill", vytvor_styl_baru(Color(0.95, 0.65, 0.15)))
	else:
		cas_lista.add_theme_stylebox_override("fill", vytvor_styl_baru(Color(0.2, 0.72, 0.95)))

func pozice_na_mrizku(pos: Vector2) -> Vector2i:
	var gx = int(floor((pos.x - 48.0) / VELIKOST))
	var gy = int(floor((pos.y - 109.0) / VELIKOST))
	if gx >= 0 and gx < SIRKA and gy >= 0 and gy < VYSKA:
		return Vector2i(gx, gy)
	return Vector2i(-1, -1)

func _input(event: InputEvent):
	if not hra_bezi or blokovano or zbyvajici_cas <= 0:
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

	if s1["special"] == Special.DUHOVA_KOULE and s2["special"] == Special.DUHOVA_KOULE:
		await aktivuj_dve_super_bomby(p2)
		await zpracuj_tah(false)
		return

	if s1["special"] == Special.DUHOVA_KOULE or s2["special"] == Special.DUHOVA_KOULE:
		var cilovy_typ = s2["typ"] if s1["special"] == Special.DUHOVA_KOULE else s1["typ"]
		await aktivuj_duhovou_kouli(p1, p2, cilovy_typ)
		await zpracuj_tah(false)
		return

	if s1["special"] == Special.BOMBA_SLOUPEC and s2["special"] == Special.BOMBA_SLOUPEC:
		await aktivuj_dve_sloupcove_bomby(p2)
		await zpracuj_tah(false)
		return

	var shody = najdi_skupiny_shod()
	if shody.size() == 0:
		await animuj_prohozeni(p2, p1)
		blokovano = false
	else:
		await zpracuj_tah(false, p2)

func aktivuj_dve_super_bomby(stred: Vector2i):
	nastav_novy_combo_cas()
	if not horecka_aktivni:
		combo_text.text = "MEGA VYBUCH! KOMBO x" + str(aktualni_combo) + "!"
	sila_otresu = 18.0
	var ke_smazani = []
	for x in range(SIRKA):
		for y in range(VYSKA):
			ke_smazani.append(Vector2i(x, y))
	var ziskane_body = ke_smazani.size() * 50 * aktualni_combo
	vytvor_plovouci_body(stred.x, stred.y, ziskane_body)
	await animuj_zmizeni(ke_smazani)
	for pos in ke_smazani:
		mrizka[pos.x][pos.y] = {"typ": -1, "special": Special.ZADNY, "led": false}
	skore += ziskane_body
	aktualizuj_ui()
	aktualizuj_obrazovku()
	await dopln_mrizku(true)

func aktivuj_dve_sloupcove_bomby(stred: Vector2i):
	nastav_novy_combo_cas()
	if not horecka_aktivni:
		combo_text.text = "KRIZOVA BOMBA! KOMBO x" + str(aktualni_combo) + "!"
	sila_otresu = 13.0
	var zasazena = {}
	for i in range(SIRKA):
		zasazena[Vector2i(i, stred.y)] = true
	for j in range(VYSKA):
		zasazena[Vector2i(stred.x, j)] = true
	var seznam = zasazena.keys()
	var ziskane_body = seznam.size() * 15 * aktualni_combo
	vytvor_plovouci_body(stred.x, stred.y, ziskane_body)
	await animuj_zmizeni(seznam)
	for pos in seznam:
		mrizka[pos.x][pos.y] = {"typ": -1, "special": Special.ZADNY, "led": false}
	skore += ziskane_body
	aktualizuj_ui()
	aktualizuj_obrazovku()
	await posun_dolu_s_animaci(true)
	await dopln_mrizku(true)

func aktivuj_duhovou_kouli(p1: Vector2i, p2: Vector2i, cilovy_typ: int):
	nastav_novy_combo_cas()
	if not horecka_aktivni:
		combo_text.text = "SUPER BOMBA! KOMBO x" + str(aktualni_combo) + "!"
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
			var pozice_bomby = posledni_tah if posledni_tah in skupina else prvni
			if not je_uvod:
				if pocet >= 5:
					nove_bomby.append({"pos": pozice_bomby, "typ": typ_zviratka, "special": Special.DUHOVA_KOULE})
				elif pocet == 4:
					nove_bomby.append({"pos": pozice_bomby, "typ": typ_zviratka, "special": Special.BOMBA_SLOUPEC})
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
			if mrizka[pos.x][pos.y]["special"] == Special.BOMBA_SLOUPEC:
				vybouchla_bomba = true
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
					combo_text.text = ("RYCHLE KOMBO x" + str(aktualni_combo) + "!") if aktualni_combo > 1 else "KOMBO x1 (POSPES!)"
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
			if pos in navstivene_h: continue
			var t = mrizka[x][y]["typ"]
			if t == -1: continue
			var skupina = [pos]
			var nx = x + 1
			while nx < SIRKA and mrizka[nx][y]["typ"] == t:
				skupina.append(Vector2i(nx, y))
				nx += 1
			if skupina.size() >= 3:
				skupiny.append(skupina)
				for p in skupina: navstivene_h[p] = true
	for x in range(SIRKA):
		for y in range(VYSKA - 2):
			var pos = Vector2i(x, y)
			if pos in navstivene_v: continue
			var t = mrizka[x][y]["typ"]
			if t == -1: continue
			var skupina = [pos]
			var ny = y + 1
			while ny < VYSKA and mrizka[x][ny]["typ"] == t:
				skupina.append(Vector2i(x, ny))
				ny += 1
			if skupina.size() >= 3:
				skupiny.append(skupina)
				for p in skupina: navstivene_v[p] = true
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
			if mrizka[x][y]["typ"] == -1: pocet_prazdnych += 1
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
	var odznak = ui["odznak"]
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
	if data["led"]: barva_kamene = Color(0.18, 0.42, 0.60)
	elif vybrane == Vector2i(x, y): barva_kamene = Color(0.4, 0.55, 0.75)
	elif data["special"] == Special.BOMBA_SLOUPEC: barva_kamene = Color(0.65, 0.48, 0.08)
	elif data["special"] == Special.DUHOVA_KOULE: barva_kamene = Color(0.48, 0.16, 0.68)
	kamen.add_theme_stylebox_override("panel", vytvor_styl_policka(barva_kamene, false, data["special"]))
	if data["led"]: odznak.texture = ikona_led_tex
	elif data["special"] == Special.BOMBA_SLOUPEC: odznak.texture = ikona_sloupec_tex
	elif data["special"] == Special.DUHOVA_KOULE: odznak.texture = ikona_super_tex
	else: odznak.texture = null

func ukonci_hru_cas():
	blokovano = true
	tazeni_aktivni = false
	horecka_aktivni = false
	aktualni_combo = 0
	combo_lista.visible = false
	combo_text.text = ""
	konec_skore_text.text = "Ziskal jsi " + str(skore) + " bodu!"
	if prekonan_rekord:
		konec_rekord_text.text = "NOVY REKORD: " + str(nejvyssi_skore) + "!"
	else:
		konec_rekord_text.text = "Nejvyssi rekord: " + str(nejvyssi_skore)
	konec_panel.visible = true
