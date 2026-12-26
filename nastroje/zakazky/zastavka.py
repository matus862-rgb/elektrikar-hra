"""Vedľajšia úloha „Svetlo na zastávke“ (kapitola 14): údaje pre godot/data/kapitoly.json."""
K = {
 "name": "Vedľajšia úloha · Svetlo na zastávke", "short": "Svetlo na zastávke", "env": "garden", "scena": "zastavka",
 "floor": "grass", "wall": 0xe6dccb, "storm": False, "amb": 0.13, "moon": 0.6, "fillI": 0.22, "runW": {"back": 2.72, "left": 1.85},
 "panel": {"wall": "back", "a": -2.55, "y": 1.5}, "panelMounts": ["mcb10", "rcd"],
 "circ": [
  {"id": "s", "n": "Osvetlenie zastávky", "need": "b10", "devs": ["pir", "l1", "l2"]},
  {"id": "z", "n": "Zásuvka na hviezdu", "need": "rcbo", "devs": ["pz"]}],
 "din": [{"t": "b16", "slot": 4, "in": [2], "lbl": "Rozhlas", "fix": 1}],
 "pterms": [
  {"id": "Ls", "n": "L", "d": "B10 svetlo", "acc": ["L@s"], "tag": 1, "cap": 1, "c": "s"},
  {"id": "Lz", "n": "L", "d": "B16 zásuvka", "acc": ["L@z"], "tag": 1, "cap": 1, "c": "z"},
  {"id": "N", "n": "N", "d": "nulová lišta", "acc": ["N"], "cap": 3},
  {"id": "PE", "n": "PE", "d": "ochranná lišta", "acc": ["PE"], "cap": 3}],
 "mounts": [
  {"id": "pir", "acc": "pir", "wall": "back", "a": -0.55, "y": 2.35, "n": "Pohybový snímač", "sn": "Snímač"},
  {"id": "l1", "acc": "lamp", "wall": "ceil", "x": -1.5, "z": -2.0, "n": "Svietidlo vľavo", "sn": "Svetlo vľavo"},
  {"id": "l2", "acc": "lamp", "wall": "ceil", "x": 1.4, "z": -2.0, "n": "Svietidlo vpravo", "sn": "Svetlo vpravo"},
  {"id": "pz", "acc": "ip44", "wall": "back", "a": 2.75, "y": 2.3, "n": "Zásuvka na hviezdu", "sn": "Zásuvka"}],
 "wires": [
  ["panel", "pir", "c15", ["L@s", "N", "PE"]],
  ["pir", "l1", "c15", ["Lsw", "N", "PE"]],
  ["l1", "l2", "c15", ["Lsw", "N", "PE"]],
  ["panel", "pz", "c25", ["L@z", "N", "PE"]]],
 "joins": [],
 "furn": [["sky"]],
 "cont": [
  {"id": "c1", "k": "crate", "x": -4.1, "z": 0.9, "r": 0.25},
  {"id": "k1", "k": "tool", "x": 0.2, "y": 0.47, "z": -2.74, "r": 0},
  {"id": "c2", "k": "crate", "x": 3.9, "z": 1.0, "r": -0.3, "msg": "Vianočné ozdoby na zastávku. Hviezda už visí na streche, chýba jej len prúd."}],
 "items": [
  {"t": "mcb10", "in": "k1"},
  {"t": "rcd", "in": "c1"},
  {"t": "pir", "at": [-1.6, 0, 0.7]},
  {"t": "lamp", "at": [1.7, -0.045, 0.9]},
  {"t": "lamp", "at": [2.4, -0.045, -0.4]},
  {"t": "ip44", "at": [-0.4, 0, 1.4]},
  {"t": "c15", "at": [-2.5, 0, 1.3]},
  {"t": "c25", "at": [0.9, 0, 0.2]}],
 "decoys": [{"t": "broken", "at": [-3.7, 0, -0.4], "msg": "Zabudnutá detská rukavica. Zavesíš ju na značku, možno si po ňu niekto príde."}],
 "intro": [
  ["z", "Dobrý večer, {N}! Deti tu ráno čakajú na autobus v úplnej tme. Minule Miško nastúpil do dodávky s chlebom."],
  ["z", "Potrebujeme svetlo, ktoré sa zapne samo. Vypínač by tu ostal zapnutý od pondelka do piatka."],
  ["o", "Na to je pohybový snímač. Má v sebe elektroniku, preto chce fázu aj nulák. Do svietidiel ide až spínaná fáza z jeho svorky L'."],
  ["o", "Pozor, hnedé žily sú tam dve a vyzerajú rovnako. Rozlíšiš ich podľa toho, odkiaľ kábel prišiel."],
  ["e", "Prívod z rozvádzača na L, svietidlá na L'. A ešte zásuvka na vianočnú hviezdu."]],
 "outro": [
  ["z", "Ono to svieti samo, len čo sa pohnem! Deti budú na zastávke tancovať, aby nezhaslo."],
  ["z", "A tá hviezda! Teraz bude našu zastávku vidieť až zo Štiavnika."],
  ["o", "Vidíš, {N}. Snímač svieti, len keď treba. Šetrí prúd aj žiarovky."]],
 "vedlajsia": True, "od": 9, "dedina": "zastavka"}
