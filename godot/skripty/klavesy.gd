extends RefCounted
class_name Klavesy
## Klávesy, ktoré si hráč môže prestaviť (ako „Ovládanie klávesnicou“ v pôvodnej hre).
## Šípky na chôdzu a medzerník na Použiť fungujú vždy.

const PORADIE := ["vpred", "vzad", "vlavo", "vpravo", "pouzit", "beh", "lampa", "ulohy", "rada", "vyhodit", "batoh"]
const PREDVOLENE := {
	"vpred": KEY_W, "vzad": KEY_S, "vlavo": KEY_A, "vpravo": KEY_D, "pouzit": KEY_E,
	"beh": KEY_SHIFT, "lampa": KEY_L, "ulohy": KEY_U, "rada": KEY_H, "vyhodit": KEY_Q, "batoh": KEY_B,
}
const NAZVY := {
	"vpred": "Dopredu", "vzad": "Dozadu", "vlavo": "Doľava", "vpravo": "Doprava", "pouzit": "Použiť / zobrať",
	"beh": "Beh", "lampa": "Čelovka", "ulohy": "Úlohy", "rada": "Rada", "vyhodit": "Vyhodiť na zem", "batoh": "Batoh",
}
const STALE := {"vpred": KEY_UP, "vzad": KEY_DOWN, "vlavo": KEY_LEFT, "vpravo": KEY_RIGHT, "pouzit": KEY_SPACE}

static var mapa := PREDVOLENE.duplicate()


static func nastav(ulozene) -> void:
	mapa = PREDVOLENE.duplicate()
	if ulozene is Dictionary:
		for a in ulozene:
			if mapa.has(a):
				mapa[a] = int(ulozene[a])
	for akcia in ["vpred", "vzad", "vlavo", "vpravo", "beh", "lampa"]:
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
	return k == int(mapa.get(akcia, -1)) or k == int(STALE.get(akcia, -1))


static func nazov(akcia: String) -> String:
	return OS.get_keycode_string(int(mapa.get(akcia, 0)))
