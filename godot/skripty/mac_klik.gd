extends Node
## macOS: keď hráč drží Ctrl, systém pošle namiesto ľavého kliknutia pravé (Ctrl+klik =
## kontextové menu). Ak je Ctrl kláves na čupnutie, vrátime také kliknutie späť na ľavé,
## aby sa dalo aj v podrepe klikaním pracovať. Uzol je posledný v strome, takže kliknutie
## dostane skôr než ostatné časti hry.

var _prevedene := false   # stlačenie sme zmenili na ľavé → zmeníme aj jeho pustenie


func _input(e: InputEvent) -> void:
	if not (e is InputEventMouseButton) or e.button_index != MOUSE_BUTTON_RIGHT:
		return
	if e.pressed:
		if not (e.ctrl_pressed and int(Klavesy.mapa.get("cupnut", 0)) == KEY_CTRL):
			return
		_prevedene = true
	elif _prevedene:
		_prevedene = false
	else:
		return
	var l: InputEventMouseButton = e.duplicate()
	l.button_index = MOUSE_BUTTON_LEFT
	l.button_mask = (e.button_mask & ~MOUSE_BUTTON_MASK_RIGHT) | (MOUSE_BUTTON_MASK_LEFT if e.pressed else 0)
	get_viewport().set_input_as_handled()
	Input.parse_input_event(l)
