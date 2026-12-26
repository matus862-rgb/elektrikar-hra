"""Vedľajšia úloha „Zvonček u suseda Fera“ (kapitola 15)."""
K = {
 "name": "Vedľajšia úloha · Zvonček u suseda Fera", "short": "Zvonček u suseda Fera",
 "floor": "stare_dosky", "wall": 0xe3dcbf, "storm": False, "amb": 0.32, "moon": 0.35,
 "panel": {"wall": "right", "a": -1.7, "y": 1.5}, "panelMounts": ["mcb10"],
 "circ": [{"id": "s", "n": "Veranda", "need": "b10", "devs": ["box", "sw", "lamp", "tlac", "gong"]}],
 "din": [{"t": "b16", "slot": 4, "in": [1], "lbl": "Dom", "fix": 1}],
 "pterms": [
  {"id": "Ls", "n": "L", "d": "B10 veranda", "acc": ["L@s"], "tag": 1, "cap": 1, "c": "s"},
  {"id": "N", "n": "N", "d": "nulová lišta", "acc": ["N"], "cap": 2},
  {"id": "PE", "n": "PE", "d": "ochranná lišta", "acc": ["PE"], "cap": 2}],
 "mounts": [
  {"id": "box", "acc": "box", "wall": "back", "a": -0.6, "y": 2.4, "n": "Krabica", "sn": "Krabica"},
  {"id": "sw", "acc": "switch", "wall": "back", "a": 2.35, "y": 1.2, "n": "Vypínač", "sn": "Vypínač"},
  {"id": "lamp", "acc": "lamp", "wall": "ceil", "x": 0.0, "z": 0.2, "n": "Svietidlo", "sn": "Svietidlo", "sw": "sw"},
  {"id": "tlac", "acc": "tlac", "wall": "back", "a": 0.2, "y": 1.25, "n": "Tlačidlo zvončeka", "sn": "Tlačidlo"},
  {"id": "gong", "acc": "gong", "wall": "back", "a": -2.1, "y": 2.05, "n": "Gong", "sn": "Gong", "sw": "tlac"}],
 "wires": [
  ["panel", "box", "c15", ["L@s", "N", "PE"]],
  ["box", "sw", "c15o", ["L@s", "Lsw@1", "X"]],
  ["box", "lamp", "c15", ["Lsw@1", "N", "PE"]],
  ["box", "tlac", "c15o", ["L@s", "Lsw@2", "X"]],
  ["box", "gong", "c15", ["Lsw@2", "N", "PE"]]],
 "joins": ["box"],
 "furn": [["door", "back", 1.3], ["window", -2.1, 1.35], ["door", "right", 1.9], ["boxes", 3.1, 2.3], ["ladder", 3.2]],
 "cont": [
  {"id": "c1", "k": "crate", "x": -2.9, "z": -1.4, "r": 0.35},
  {"id": "k1", "k": "cab", "x": -3.72, "z": 0.4, "r": 1.5707963267948966},
  {"id": "t1", "k": "tool", "x": 1.9, "z": 1.7, "r": -0.4},
  {"id": "c2", "k": "crate", "x": -0.9, "z": 2.3, "r": 0.1, "msg": "Sedemnásť skrutiek. Od čoho sú, to už Fero nevie."}],
 "items": [
  {"t": "mcb10", "in": "t1"},
  {"t": "wago", "in": "k1"},
  {"t": "gong", "in": "c1"},
  {"t": "box", "at": [-1.6, 0, 0.6]},
  {"t": "switch", "at": [2.8, 0, 0.4]},
  {"t": "lamp", "at": [0.9, -0.045, 2.4]},
  {"t": "tlac", "at": [-0.3, 0, -1.1]},
  {"t": "c15", "at": [1.2, 0, -0.6]},
  {"t": "c15o", "at": [-2.2, 0, 2.6]}],
 "decoys": [{"t": "broken", "at": [2.4, 0, 2.7], "msg": "Starý zvonček rozbitý kladivom. Ešte stále trochu cinká."}],
 "intro": [
  ["f", "Vitaj u mňa doma! Zvonček som si zapojil sám. Zvonil tri dni. Bez prestávky."],
  ["f", "Potom som ho vypol kladivom. {Mohla|Mohol} by si mi spraviť nový?"],
  ["e", "Dal si naň obyčajný vypínač, však?"],
  ["o", "Do zvončeka patrí tlačidlo. Pustí prúd, len kým ho niekto drží. Zapája sa ako vypínač: fáza na L a vývod späť do krabice."],
  ["o", "V krabici sa stretnú dve spínané fázy: od vypínača do svetla a od tlačidla do gongu. Nepomiešaj ich."],
  ["e", "Inak by Fero rozsvecoval zvončekom."]],
 "outro": [
  ["f", "Ding-dong! Počuješ to? Ako u starostky!"],
  ["e", "A keď tlačidlo pustíš, prestane."],
  ["f", "To je na tom najlepšie. Môžem ešte raz?"],
  ["o", "Nechaj ho, {N}, nech si zvoní. Aspoň nebude mať čas na skrutkovač."]],
 "vedlajsia": True, "od": 7, "dedina": "zvoncek"}
