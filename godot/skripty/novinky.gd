extends RefCounted
## Čo pribudlo v jednotlivých verziách – ukáže sa po kliknutí na číslo verzie v menu (najnovšie hore).

const ZOZNAM := [
	["1.157", [
		"Chôdza je úplne plynulá pri každom počte snímok za sekundu. Predtým obraz pri 100 či 144 snímkach jemne trhal.",
		"Hra s kamarátom: jeho postava aj svetlo čelovky sa hýbu plynulo, už neposkakujú.",
		"Tesne pri stene už ruky ani skúšačka nesčernejú, displej sa dá prečítať aj zblízka.",
		"Veci, ktoré vyhodíš na zem alebo ostanú po kamarátovi, už neležia jedna v druhej ani v nábytku a všetky sa dajú zdvihnúť.",
		"Kotúče kábla v debnách a zásuvkách ležia tak, aby sa dali zavrieť, a nájdenú vec vidno hneď pri otváraní.",
		"Kufríky, kotúče a ďalšie veci stoja presne na tom, na čom ležia. Niektoré viseli vo vzduchu alebo boli ponorené v lavici.",
		"Na starších počítačoch bez Vulkanu sedia tiene presne pri veciach.",
	]],
	["1.156", [
		"Keď sa hra nedá uložiť (plný disk, antivírus), hneď ti to povie a skúša to znova sama.",
		"Hra s kamarátom: na začiatku domu stojíte vedľa seba. Keď sa postavíte na to isté miesto, kamarát ti nezakryje výhľad.",
		"Ľudia, ktorí si svietia mobilom alebo sviečkou, ti zblízka už nestrkajú ruku do záberu.",
	]],
	["1.155", [
		"Pri zapájaní a meraní už vidno aj hlásenia hry, napríklad „Pozor: 230 V!“ Predtým ostali schované pod oknom.",
		"Dlhšie pokyny ostanú na obrazovke tak dlho, aby sa dali v pokoji prečítať, a navzájom sa neprepíšu.",
		"Hra s kamarátom: keď v čakárni vyberieš ďalšiu kapitolu, kamarát ide s tebou a kód hry sa už nemení.",
		"Zoznam otvorených hier povie, keď server neodpovedá.",
		"Schéma zapojenia po stlačení Esc už neostane visieť cez ďalšiu obrazovku.",
	]],
	["1.154", [
		"Po dlhšom výpadku internetu sa práca oboch hráčov spojí a nič z nej sa nestratí.",
		"Hra s kamarátom: hlásenia (zlý kód, výpadok, kto vyberá dom) vidno už aj v menu a v čakárni.",
		"Ďalší dom pre dvoch sa dá vybrať aj cez Kapitoly či dvere v dedine, kamarát ide vždy s tebou.",
		"Keď kamarát odíde, rozrobený dom sa ti uloží a môžeš ho dokončiť aj bez neho.",
	]],
	["1.153", [
		"Hra s kamarátom: keď niekomu vypadne Wi-Fi, hra ho sama vráti späť, aj keď to chvíľu trvá.",
		"Zmena kvality grafiky sa hneď prejaví aj na dyme z komínov, svetlách auta a tieňoch lámp.",
		"Postup sa nestratí, ani keď hru omylom spustíš dvakrát naraz.",
	]],
	["1.152", [
		"Keď na obrazovke zapájania pohneš kolieskom myši, kurzor už nezmizne.",
		"Rada ukáže aj vec, ktorú máš položenú na zemi, a nepošle ťa hľadať kotúč, ktorý v dome nie je.",
		"Kým máš otvorené zapájanie, postava stojí na mieste, aj keď držíš kláves na chôdzu.",
		"Hra s kamarátom: aj po viacerých výpadkoch internetu za sebou ostane každému presne to, čo mal v batohu.",
		"V hlavnom menu už nepočuť spotrebiče z posledného domu.",
		"Na Macu sa zapájanie približuje a posúva aj dvoma prstami na dotykovej ploche.",
	]],
	["1.151", [
		"Po inštalácii už hra pri vstupe do prvého domu nezamrzne. Čo si predtým chystala naraz, má pripravené vopred.",
		"Domy aj dedina sa načítajú rýchlejšie a pri načítavaní hra stále odpovedá.",
		"Prepnutie celej obrazovky a zmena nastavení už hru na chvíľu nezaseknú.",
		"Kým hráš, ďalšie miesta sa na pozadí chystajú šetrnejšie, preto hra menej seká.",
	]],
	["1.150", [
		"Dvojklik v menu už omylom nespustí kapitolu, ktorá sa práve objavila pod myšou.",
		"Rýchle stlačenie na hernom ovládači v pauze už omylom neukončí hru.",
	]],
	["1.149", [
		"Zásuvky môžeš zapojiť aj každú vlastným káblom z rozvádzača. Doteraz sa kapitola potom nedala dokončiť.",
		"Kábla je vždy dosť, nech ho ťaháš v akomkoľvek poradí.",
		"Keď zavrieš zapájanie alebo hru, kým sa skrutka ešte krúti, už sa nezasekne.",
		"Zapájanie sa prispôsobí, keď zmeníš veľkosť okna alebo prepneš celú obrazovku. Na malom notebooku sa okno zmestí celé.",
		"Na schodiskových vypínačoch je jedno, ktorý prepínací vodič dáš na svorku 1 a ktorý na 2.",
		"Svoj okruh už nejde omylom pripojiť pod istič inej časti domu.",
		"Po zmene jazyka sa hneď preložia aj názvy, tabule v dedine a nápisy v domoch.",
		"Hra s kamarátom: keď obaja naraz ťaháte iný kábel, hra sa už nerozíde.",
	]],
	["1.148", [
		"Hra s kamarátom: keď obaja naraz namontujete to isté, druhý kus sa už nestratí.",
		"Keď kamarát odíde a nevráti sa, jeho veci ostanú na zemi a kapitolu dokončíš aj bez neho.",
		"Po výpadku internetu sa hra pripája späť spoľahlivejšie a kým sa pripája, neprepíše tvoju vlastnú rozrobenú kapitolu.",
		"Batoh ani mapa už neostanú otvorené, keď odídeš do menu alebo do iného domu.",
	]],
	["1.147", [
		"Opravená zriedkavá chyba, pre ktorú mohla hra spadnúť krátko po inštalácii alebo aktualizácii.",
		"Výpadok prúdu, plný disk ani pokazený súbor ti už nezmaže postup, rozrobenú prácu ani nastavenia.",
		"Hru môžeš zavrieť aj počas načítavania, rozrobená práca ostane taká, aká bola. Prehratá alebo zahodená kapitola sa už nevráti.",
		"Mapu dediny zavrieš klávesom Esc aj M. Fotenie sa nezasekne, ani keď okno hry medzitým minimalizuješ.",
		"Hra s kamarátom znesie odchod, návrat aj výpadok internetu v tej najnevhodnejšej chvíli.",
		"Neúplná aktualizácia sa už nikdy nepoužije. Keď sa niečo nepodarí, ostane ti hra, ktorá funguje.",
	]],
	["1.146", [
		"Režim fotenia: kláves P zastaví svet a kamerou poletíš, kam chceš. Vyberieš si priblíženie, vzhľad aj rozmazané pozadie a fotka sa uloží do Obrázkov.",
		"Na fotku sa postavíš aj ty: zamávaš, ukážeš na svoju prácu alebo si čupneš a pozrieš sa do fotoaparátu.",
		"Na kostolnej veži idú už všetky tri ciferníky a ukazujú skutočný čas.",
		"Opar nad poľom za dedinou má v noci prirodzenejšiu farbu.",
		"V izbách má grafická karta na Ultra zasa o niečo menej práce.",
	]],
	["1.145", [
		"Dedina na Ultra je oveľa ľahšia pre grafickú kartu. Lampy už nekreslia svoje tiene stále dookola, keď sa pri nich nič nehýbe.",
		"Nočná obloha a svetlá v diaľke sú v dedine ostré, hviezdy sa už nerozmazávajú.",
	]],
	["1.144", [
		"Nová vedľajšia úloha: Zvon na veži. Vyjdi do zvonice kostola a zapoj zvon s trojfázovým motorom cez stýkač.",
		"Kostolný zvon od búrky mlčí a ciferník je tmavý. Ožijú, až keď ich v dedine opravíš.",
		"Hru môžeš hrať aj herným ovládačom. Stačí ho pripojiť, nápovedy sa samy prepnú na jeho tlačidlá.",
		"Zapájanie je plynulé aj na Ultra. Pri ťahaní žily sa prekresľuje len ona, nie celá obrazovka.",
		"Na Ultra má grafická karta v domoch oveľa menej práce a obraz ostal rovnaký.",
		"Nabíjačka pre obec: auto už nestojí v ceste k miestu pre reflektor.",
	]],
	["1.143", [
		"Na úvodnej obrazovke sa už neprekrývajú dva nápisy s verziou.",
	]],
	["1.142", [
		"Na námestí rastie stará lipa s osvetlenou korunou. Okolo kmeňa je lavica a na dlažbu padá lístie.",
		"V škole je akvárium s rybičkami a nad autobusovou zastávkou svieti tabuľa s názvom obce.",
		"Z hry zmizla vianočná výzdoba. V Lipovci je teraz neskorá jeseň.",
		"Tráva na dvoroch je zelená a v mesačnom svetle už nevyzerá ako sneh.",
		"Hlavné menu aj výber kapitol majú nové obrázky dediny.",
		"Autá, lavičky aj ľudia majú pod sebou tieň a autá stoja na ceste, nie v nej.",
		"Tabule pred domami majú zlaté hviezdičky, takže hneď vidíš, koľko ti ich ešte chýba.",
		"Na starších počítačoch bez podpory Vulkan je dedina jasnejšia a lampy aj čelovka svietia na celú cestu a trávu.",
	]],
	["1.141", [
		"Keď zásuvka naozaj ide, hneď to vidno aj počuť: v kuchyni začne vrieť kanvica, v kultúrnom dome hrá hudba, v škole ožije akvárium a na dvore sa rozsvietia žiarovky na altánku.",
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
