"""Vedľajšia úloha „Nabíjačka pre obec“ (kapitola 16)."""
K = {
 "name": "Vedľajšia úloha · Nabíjačka pre obec", "short": "Nabíjačka pre obec", "env": "garden", "scena": "nabijacka",
 "floor": "concrete", "wall": 0xecc98c, "storm": False, "amb": 0.13, "moon": 0.55, "fillI": 0.22, "runW": {"back": 2.72, "left": 1.85},
 "panel": {"wall": "back", "a": -2.9, "y": 1.5}, "panelMounts": ["rcd3", "mcb10"],
 "circ": [
  {"id": "n", "n": "Nabíjačka", "need": "rcbo3", "devs": ["wbox"]},
  {"id": "s", "n": "Svetlo nad nabíjačkou", "need": "b10", "devs": ["pir", "flood"]}],
 "din": [{"t": "b16", "slot": 4, "in": [2], "lbl": "Úrad", "fix": 1}],
 "pterms": [
  {"id": "N", "n": "N", "d": "nulová lišta", "acc": ["N"], "cap": 3},
  {"id": "PE", "n": "PE", "d": "ochranná lišta", "acc": ["PE"], "cap": 3}],
 "mounts": [
  {"id": "wbox", "acc": "wbox", "wall": "back", "a": 0.75, "y": 1.3, "n": "Nabíjačka", "sn": "Nabíjačka"},
  {"id": "pir", "acc": "pir", "wall": "back", "a": -1.2, "y": 2.4, "n": "Pohybový snímač", "sn": "Snímač"},
  {"id": "flood", "acc": "flood", "wall": "back", "a": 2.0, "y": 2.45, "n": "Reflektor", "sn": "Reflektor"}],
 "wires": [
  ["panel", "wbox", "c525"],
  ["panel", "pir", "c15", ["L@s", "N", "PE"]],
  ["pir", "flood", "c15", ["Lsw", "N", "PE"]]],
 "joins": [],
 "furn": [["sky"], ["trees"], ["hedge"], ["door", "back", -0.55], ["ecar", 1.55, 0.35, 0.0]],
 "cont": [
  {"id": "c1", "k": "crate", "x": -2.7, "z": 1.9, "r": 0.3},
  {"id": "t1", "k": "tool", "x": -0.9, "z": 2.6, "r": -0.5},
  {"id": "c2", "k": "crate", "x": -3.4, "z": -0.4, "r": 1.4, "msg": "Staré kroniky obce. Elektromobil v nich nie je ani raz."}],
 "items": [
  {"t": "rcd3", "in": "c1"},
  {"t": "mcb10", "in": "t1"},
  {"t": "wbox", "at": [-1.5, 0, 0.9]},
  {"t": "pir", "at": [-2.0, 0, -0.9]},
  {"t": "flood", "at": [-0.6, 0, 1.6]},
  {"t": "c525", "at": [-3.3, 0, 0.9]},
  {"t": "c15", "at": [-1.8, 0, 2.8]}],
 "decoys": [{"t": "broken", "at": [-0.4, 0, 3.3], "msg": "Predlžovačka, ktorou sa auto nabíjalo cez okno. Na dvoch miestach roztopená. Preč s ňou!"}],
 "intro": [
  ["m", "{N}, obec má elektromobil! V Štiavniku ho prerobili zo starého poštárskeho auta. Biely, tichý a úplne vybitý."],
  ["m", "Zatiaľ ho nabíjame predlžovačkou cez okno. Trvá to dva dni a v zasadačke je zima."],
  ["o", "Nástenná nabíjačka sa zapája ako sporák: tri fázy, nulák a ochranný vodič. Je vonku na daždi, preto dostane vlastný trojfázový chránič."],
  ["o", "A nad ňu daj svetlo so snímačom, nech starostka v noci trafí zástrčkou do auta."],
  ["e", "Päť žíl do nabíjačky a snímač ako na zastávke. Idem na to."]],
 "outro": [
  ["m", "Svieti nazeleno! Do rána bude plný."],
  ["m", "Do Štiavnika pôjdem ticho ako myška. Akurát kohút si ma nevšimne."],
  ["o", "Pred pár týždňami si {menila|menil} vypínač u pani Hrušovej a dnes nabíjaš autá. To je pokrok, {N}."]],
 "vedlajsia": True, "od": 10, "dedina": "nabijacka"}
