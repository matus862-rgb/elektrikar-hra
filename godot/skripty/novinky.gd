extends RefCounted
## Čo pribudlo v jednotlivých verziách – ukáže sa po kliknutí na číslo verzie v menu (najnovšie hore).

const ZOZNAM := [
	["1.141", [
		"Keď zásuvka naozaj ide, hneď to vidno aj počuť: v kuchyni začne vrieť kanvica, v kultúrnom dome hrá hudba, v škole sa rozžiari vianočný stromček a na dvore svetelná reťaz.",
		"Rozrobená práca sa ukladá v každom dome zvlášť. Môžeš od nej odísť do dediny a vrátiť sa k nej neskôr.",
		"Rozsvietená izba je svetlejšia aj v kútoch.",
		"Zásuvky v dielni a na plote na dvore už nič nezakrýva.",
		"Prehľadnejšie nastavenia, celá obrazovka klávesom F11 a krok späť klávesom Esc.",
		"Krajšie dvory, izby aj kuchyne: živý plot z tují, drevené ploty, muškáty v oknách, stará chladnička, drez a fotky na stenách.",
		"Zbytočné nálezy na zemi vyzerajú tak, ako o nich hra píše: kábel ohryzený myšami, spálený istič, zabudnutá detská rukavica.",
	]],
	["1.140", [
		"Hra zaberie menej pamäte grafickej karty a dedina je plynulejšia.",
		"Aktualizácia po výpadku internetu pokračuje tam, kde prestala.",
	]],
	["1.139", [
		"Tri nové vedľajšie úlohy: svetlo na zastávke, zvonček u suseda Fera a nabíjačka pre obec.",
	]],
]


static func najnovsia() -> String:
	return ZOZNAM[0][0]
