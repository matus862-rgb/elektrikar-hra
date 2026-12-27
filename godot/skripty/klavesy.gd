extends RefCounted
class_name Klavesy
const JZ := preload("res://skripty/jazyk.gd")
## Klávesy, ktoré si hráč môže prestaviť (ako „Ovládanie klávesnicou“ v pôvodnej hre).
## Šípky na chôdzu fungujú vždy; medzerník je predvolene skok.

const PORADIE := ["vpred", "vzad", "vlavo", "vpravo", "pouzit", "otvorit", "beh", "cupnut", "skok", "lampa", "ulohy", "rada", "vyhodit", "batoh", "mapa", "foto", "s1", "s2", "s3", "s4", "s5", "s6"]
const PREDVOLENE := {
	"vpred": KEY_W, "vzad": KEY_S, "vlavo": KEY_A, "vpravo": KEY_D, "pouzit": KEY_E,
	"beh": KEY_SHIFT, "cupnut": KEY_CTRL, "skok": KEY_SPACE, "lampa": KEY_L, "ulohy": KEY_U, "rada": KEY_H, "vyhodit": KEY_Q, "batoh": KEY_B, "otvorit": KEY_F, "mapa": KEY_M, "foto": KEY_P,
	"s1": KEY_1, "s2": KEY_2, "s3": KEY_3, "s4": KEY_4, "s5": KEY_5, "s6": KEY_6,
}
const NAZVY := {
	"vpred": "Dopredu", "vzad": "Dozadu", "vlavo": "Doľava", "vpravo": "Doprava", "pouzit": "Použiť / zobrať",
	"beh": "Beh", "cupnut": "Čupnúť", "skok": "Skok", "lampa": "Čelovka", "ulohy": "Úlohy", "rada": "Rada", "vyhodit": "Vyhodiť na zem", "batoh": "Batoh", "otvorit": "Otvoriť", "mapa": "Mapa", "foto": "Fotiť",
	"s1": "Políčko 1 (ruka)", "s2": "Políčko 2", "s3": "Políčko 3", "s4": "Políčko 4", "s5": "Políčko 5", "s6": "Políčko 6",
}
## Klávesy, ktoré sa nedajú priradiť inej akcii (šípky, Esc).
const ZAKAZANE := [KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT, KEY_ESCAPE]
const SLOVENSKY := {
	KEY_SPACE: "Medzera", KEY_SHIFT: "Shift", KEY_CTRL: "Ctrl", KEY_ALT: "Alt", KEY_TAB: "Tab", KEY_ENTER: "Enter",
	KEY_BACKSPACE: "Backspace", KEY_CAPSLOCK: "Caps Lock", KEY_UP: "Šípka hore", KEY_DOWN: "Šípka dole",
	KEY_LEFT: "Šípka vľavo", KEY_RIGHT: "Šípka vpravo", KEY_ESCAPE: "Esc", KEY_DELETE: "Delete", KEY_INSERT: "Insert",
	KEY_HOME: "Home", KEY_END: "End", KEY_PAGEUP: "Page Up", KEY_PAGEDOWN: "Page Down",
}
const NUM := {KEY_KP_ADD: "+", KEY_KP_SUBTRACT: "−", KEY_KP_MULTIPLY: "×", KEY_KP_DIVIDE: "÷", KEY_KP_PERIOD: ",", KEY_KP_ENTER: "Enter"}
const STALE := {"vpred": KEY_UP, "vzad": KEY_DOWN, "vlavo": KEY_LEFT, "vpravo": KEY_RIGHT}

static var mapa := PREDVOLENE.duplicate()
static var ovladac := false      # hráč práve hrá herným ovládačom: nápovedy ukazujú jeho tlačidlá
static var ps := false           # PlayStation má na tlačidlách znaky namiesto písmen
const OVLADAC := {
	"vpred": "L", "vzad": "L", "vlavo": "L", "vpravo": "L", "pouzit": "A", "otvorit": "X", "skok": "B", "batoh": "Y", "beh": "L3", "cupnut": "LT",
	"lampa": "✚↑", "rada": "✚→", "ulohy": "✚←", "vyhodit": "✚↓", "mapa": "✚←", "s1": "LB", "s2": "LB", "s3": "LB", "s4": "RB", "s5": "RB", "s6": "RB",
}
const OVLADAC_PS := {"A": "✕", "B": "○", "X": "□", "Y": "△", "LT": "L2", "LB": "L1", "RB": "R1"}


## Tlačidlo ovládača pre akciu (Xbox písmenom, PlayStation znakom).
static func tlacidlo(akcia: String) -> String:
	var t: String = OVLADAC.get(akcia, "–")
	return OVLADAC_PS.get(t, t) if ps else t


static func nastav(ulozene) -> void:
	mapa = PREDVOLENE.duplicate()
	if ulozene is Dictionary:
		for a in ulozene:
			if mapa.has(a):
				mapa[a] = int(ulozene[a])
		# nová akcia (napr. čupnutie) nesmie zobrať kláves, ktorý si hráč dal inej akcii
		for a in mapa:
			if not ulozene.has(a):
				for b in ulozene:
					if b != a and mapa.has(b) and int(mapa[b]) == int(mapa[a]):
						mapa[a] = 0
	for akcia in ["vpred", "vzad", "vlavo", "vpravo", "beh", "cupnut", "skok", "lampa"]:
		if not InputMap.has_action(akcia):
			InputMap.add_action(akcia)
		InputMap.action_erase_events(akcia)
		for k in [mapa[akcia], STALE.get(akcia, 0)]:
			if k == 0:
				continue
			var e := InputEventKey.new()
			e.physical_keycode = k
			InputMap.action_add_event(akcia, e)


static func je(e: InputEvent, akcia: String) -> bool:
	if not (e is InputEventKey):
		return false
	var k: int = e.physical_keycode
	if k == 0:
		return false
	return k == int(mapa.get(akcia, -1)) or k == int(STALE.get(akcia, -1))


static func nazov(akcia: String) -> String:
	if ovladac:
		return tlacidlo(akcia)
	return nazov_klavesu(int(mapa.get(akcia, 0)))


## Názov klávesu po slovensky (ako keyLab v pôvodnej hre).
static func nazov_klavesu(k: int) -> String:
	if k == 0:
		return "–"
	if SLOVENSKY.has(k):
		return JZ.t(SLOVENSKY[k])
	if k >= KEY_KP_0 and k <= KEY_KP_9:
		return JZ.t("Num ") + str(k - KEY_KP_0)
	if NUM.has(k):
		return JZ.t("Num ") + NUM[k]
	# písmená a znaky podľa toho, čo má hráč na klávesnici naozaj natlačené (slovenská má Z a Y naopak než anglická)
	if k > 32 and k < 256 and not (k >= KEY_0 and k <= KEY_9):
		var z := k
		if DisplayServer.get_name() != "headless":
			z = DisplayServer.keyboard_get_label_from_physical(k)
		if z <= 32 or z >= 0x2000:
			z = k
		return char(z).to_upper()
	return OS.get_keycode_string(k)


## Číslo políčka spodného radu (0 = ruka … 5) pre stlačený kláves, inak -1.
static func policko(e: InputEvent) -> int:
	for i in 6:
		if je(e, "s%d" % (i + 1)):
			return i
	return -1
