extends RefCounted
## Sused Fero: človek, ktorý „dolaďuje“ hotové domy. V dedine postáva pri dome s nočnou poruchou a dá sa s ním
## porozprávať. Rozhovory idú po poradí a pribúdajú s počtom opravených porúch; keď sú všetky povedané, Fero prezradí,
## čo v dome robil (druh a počet chýb, nie miesto). Nakoniec sa ide učiť k majstrovi Ondrejovi.

const JZ := preload("res://skripty/jazyk.gd")
const POR := preload("res://skripty/porucha.gd")

## [od koľkých opravených porúch, vety]. „f“ = sused Fero, „F“ = Fero učeň, „e“ = hráč.
const ROZHOVORY := [
	[0, [
		["f", "Dobrý večer! Ja som Fero, od vedľa. Tak trochu ti pomáham."],
		["e", "Pomáhaš? V tom dome po tebe niečo prestalo fungovať."],
		["f", "No práve. Jedna skrutka bola povolená, tak som ju povolil ešte viac."],
		["e", "A čo to držíš za chrbtom?"],
		["f", "Nič. A keby aj, je to len malý skrutkovač."]]],
	[1, [
		["f", "Tak už to zase ide? Vidíš, bezo mňa by si {nemala|nemal} čo robiť."],
		["e", "Fero, nabudúce mi zavolaj skôr, než niečo otvoríš."],
		["f", "Veď som ti volal. Len až potom."]]],
	[3, [
		["f", "Včera ma koplo. Odvtedy mi brní lakeť."],
		["e", "To nie je žiadna zábava. Vypol si istič?"],
		["f", "Vypol! Len nie ten, čo bolo treba."],
		["e", "Preto sa meria skúšačkou. Vždy, aj keď si si istý."]]],
	[5, [
		["f", "Kúpil som si vlastnú skúšačku! Priložím ju a nič nesvieti. Takže je to bezpečné, nie?"],
		["e", "A vyskúšal si ju najprv tam, kde prúd určite je?"],
		["f", "To treba?"],
		["e", "Pokazená skúšačka tiež nesvieti, Fero."]]],
	[8, [
		["f", "Naučil som sa farby. Modrá je nulák, zelenožltá ochranný a hnedá… hnedá je tá pekná."],
		["e", "Hnedá je fáza. A čierna so sivou tiež."],
		["f", "A ktorá z nich kope?"],
		["e", "Tá, o ktorej si myslíš, že nekope."]]],
	[11, [
		["f", "Pani Hrušová ma so skrutkovačom nepustila ani cez bránku. Asi robím niečo zle."],
		["e", "Šikovnosť ti nechýba, Fero. Chýba ti postup: vypnúť, zaistiť, zmerať – a až potom siahnuť."],
		["f", "A to by si ma {naučila|naučil}?"],
		["e", "Poznám majstra, ktorý to naučil aj mňa. Zájdi za ním."]]],
	[15, [
		["f", "Bol som za majstrom Ondrejom. Vezme ma do učenia! Mám len jednu podmienku."],
		["e", "Akú?"],
		["f", "Odovzdať ti tento skrutkovač. Tu je. Aj ten druhý, z ponožky."],
		["e", "A čo budeš robiť ako prvé?"],
		["f", "Pol roka držať rebrík. Ale v prilbe!"],
		["e", "Presne tak som {začínala|začínal} aj ja, Fero."]]],
	[16, [
		["F", "Dnes som držal rebrík celý deň a ani raz som ho nepustil!"],
		["e", "A tá porucha v tomto dome?"],
		["F", "To som bol ja. Ale tentoraz som vypol istič skôr, než som to pokazil."],
		["e", "Vidíš? To je pokrok."]]],
]
const UCEN_OD := 7      # po toľkých rozhovoroch už Fero chodí v prilbe ako učeň


static func je_ucen(povedane: int) -> bool:
	return povedane >= UCEN_OD


## Má Fero čo nové povedať?
static func caka(povedane: int, opravene: int) -> bool:
	return povedane < ROZHOVORY.size() and opravene >= int(ROZHOVORY[povedane][0])


static func rozhovor(povedane: int) -> Array:
	return ROZHOVORY[povedane][1].map(func(r): return [r[0], JZ.t(r[1])])


## Všetko nové už povedal: prizná, čo v dome robil. Miesto neprezradí – to treba nájsť skúšačkou.
static func stopa(p: Dictionary, kto: String, doma := false) -> Array:
	var volne: int = p["chyby"].filter(func(c): return c["druh"] == "volna").size()
	var zle: int = p["chyby"].size() - volne
	var t := ""
	if zle == 0:
		t = JZ.t("Ja som len skúšal, či skrutky držia. Jedna už nedrží.") if volne == 1 else JZ.t("Ja som len skúšal, či skrutky držia. Niektoré už nedržia.")
	elif volne == 0:
		t = JZ.t("Prehodil som tam pár drôtov. Takto sa mi to viac páčilo.")
	else:
		t = JZ.t("Niečo som povolil a niečo prehodil. Viac si z toho nepamätám.")
	if volne + zle > 1:
		t += " " + JZ.t("Dokopy som siahol na %d miesta.") % (volne + zle)
	return [[kto, t], ["e", [
		JZ.t("Vďaka. Aspoň viem, čo hľadať."),
		JZ.t("Dobre, že sa aspoň priznáš."),
		JZ.t("Fero, choď radšej domov.") if not doma else JZ.t("Veď si doma, Fero. To je na tom to najhoršie."),
	][int(p["n"]) % 3]]]
