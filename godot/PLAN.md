# Elektrikár – prechod na Godot 4 (natívna hra pre Windows, neskôr Steam)

Súčasná hra (Elektrikar.exe + Elektrikar.dat) beží ďalej a dostáva opravy,
kým nová verzia nebude hotová a otestovaná.

## Postup

1. **Základ** – Godot 4 (GDScript, bez .NET), projekt v `godot/`, export
   pre Windows (.exe), automatický test kapitol cez Godot bez okna.
2. **Dáta kapitol** – `data/kapitoly.json` je vytiahnuté priamo zo súčasnej
   hry (12 kapitol: miestnosti, rozvádzač, ističe, svorky, káble, nábytok,
   kontajnery, úlohy, texty). Nová hra ich načíta, takže sa nič neprepisuje ručne.
3. **Hráč** – pohyb, myš, ruky v rukaviciach, držanie predmetov, vyhodenie Q,
   inventár, čelovka.
4. **Stavba miestností** – steny, podlahy, okná, dvere, nábytok, modely
   (.glb z `balik/modely`), textúry (`balik/materialy`), svetlá a tiene.
5. **Elektrina** – montáž krabíc, zásuviek, vypínačov, zapájanie vodičov do
   svoriek, ističe B10/B16/FI, skúšačka, meranie, kontrola zapojenia.
6. **Rozhranie** – hlavné menu, kapitoly, nastavenia grafiky, schéma zapojenia,
   dialógy, úlohy, načítavanie kapitol, ukladanie a pokračovanie.
7. **Licencie a aktualizácie** – rovnaký aktivačný server a balíky ako dnes.
8. **Hra s kamarátom** – rovnaký online server (Cloudflare), Godot WebSocket.
9. **Doladenie** – grafika (lepšie tiene, odrazy, osvetlenie), výkon, zvuky.
10. **Steam** – GodotSteam (úspechy, cloudové uloženie, priatelia),
    obchodná stránka, poplatok Steam Direct 100 USD za hru.

## Čo treba

- Pripojený počítač (Claude desktop) na sťahovanie Godotu a skúšanie hry.
- Alebo zapnutý prístup na internet pre inštalácie v nastaveniach Claude.

## Stav

- [x] Godot 4.7.2, projekt sa spúšťa, menu s 12 kapitolami
- [x] Stavba miestnosti z dát: podlahy, steny, strop, lišty s fotografickými textúrami
- [x] Hráč: chôdza, beh, myš, čelovka, kolízie so stenami a nábytkom
- [x] Nábytok kapitoly 1: dvere, okno, regál, stôl, krabice (model), rebrík
- [x] Kontajnery: debna, skrinka, kufrík s náradím (otváranie klávesom F)
- [x] Predmety na zemi aj v kontajneroch, zbieranie (E), inventár 1–9 / koliesko
- [x] Dialógy postáv (prológ, úvod kapitoly), oznamy, zoznam úloh (U)
- [x] Montáž krabice, vypínača a svietidla na vyznačené miesta
- [x] Ťahanie káblov medzi rozvádzačom a zariadeniami (kontrola typu kábla a dĺžky)
- [x] Zapájanie žíl do svoriek (obrazovka zapojenia), krabica s WAGO, rozvádzač a ističe
- [x] Skúšačka a meranie, bezpečnosť (rana prúdom, overenie 0 V), vypadnutie ističa pri chybe
- [x] Zapnutie obvodu, vypínač, svetlo, záverečný dialóg – kapitola 1 sa dá celá dohrať
- [x] Fotografické textúry nábytku, regál a krabice ako modely
- [x] Ruky v rukaviciach ako v pôvodnej hre (rukáv s reflexným pásom, článkované prsty, úchop), nikdy neprechádzajú stenou
- [x] Zaoblené a sústružené tvary, plasty a kovy ako v pôvodnej hre; detailné zariadenia (krabica, vypínač, zásuvka, svietidlo, LED panel, ventilátor)
- [x] Moderné svetlo: AgX, nepriame svetlo, odrazy, objemová hmla, mesačné lúče, blesky; zorný uhol 55° ako v pôvodnej hre
- [x] Osadzovanie nových ističov a chráničov na DIN lištu, hrebeň L1/L2/L3, N chrániča
- [x] Všetkých 12 kapitol sa dá dohrať (overené automatickým riešením)
- [x] Nábytok všetkých kapitol (kuchyňa, garáž, pivnica, záhrada, sála, kúpeľňa, dielňa, škola, stajňa, škôlka) s fotografickými textúrami a modelmi
- [x] Odrazy (zrkadlo, kov, sklo)
- [x] Ruky v rukaviciach ako v pôvodnej hre (rukáv s reflexným pásom, článkované prsty, úchop), nikdy neprechádzajú stenou
- [x] Zaoblené a sústružené tvary, plasty a kovy ako v pôvodnej hre; detailné zariadenia (krabica, vypínač, zásuvka, svietidlo, LED panel, ventilátor)
- [x] Moderné svetlo: AgX, nepriame svetlo, odrazy, objemová hmla, mesačné lúče, blesky; zorný uhol 55° ako v pôvodnej hre
- [ ] Krajšie zariadenia (krabica, svietidlo, bojler, sporák, motor, siréna …) a rozvádzač s ističmi v 3D
- [x] Ukladanie: postup kapitol, rozohraná kapitola (predmety, montáž, káble, žily, ističe, merania, poloha), Pokračovať v menu, zamknuté kapitoly
- [x] Nastavenia grafiky (nízka, stredná, vysoká, ultra)
- [x] Výber hrdinu (Ela / Erik, vlastné meno), hlavné menu s 3D miestnosťou v pozadí, písmo Barlow ako v pôvodnej hre
- [x] Zvuky: dážď, hrom pri bleskoch, kroky, cvaknutie vypínača a ističa, vypadnutie, rana prúdom, skúšačka, montáž, kábel, otváranie
- [x] Hra s kamarátom: rovnaký server, zoznam hier, kód, postava kamaráta s menom a predmetom v ruke, zdieľaný postup (overené dvomi hrami naraz)
- [ ] Licencie a aktualizácie, Windows .exe (potrebný pripojený počítač)

## Spúšťač a vydanie (2026-11-29)
- [x] hra overí licenciu cez spúšťač (/over) a posiela /ping každé 4 s; bez spúšťača sa nespustí (okrem skúšobných prepínačov)
- [x] export_presets.cfg pre Windows (pck zvlášť)
- [x] spúšťač: godot.go – spustí hra/godot/ElektrikarHra.exe s --port, --t, --balik (nevydané, čaká na skúšku na PC)
- [ ] exportné šablóny pre Windows (zostaviť na PC alebo stiahnuť)
- [ ] pridať ElektrikarHra.exe + .pck do manifestu ako balíky a nocna_obloha.jpg

## Vzhľad (2026-11-30)
- [x] oprava zaoblených tvarov (čelá boli otočené dovnútra)
- [x] kúpeľňa, dvor s fasádou a plotom, stromy (shader lístia), živý plot
- [x] sála: opona za pódiom, pódium, zrkadlová guľa
- [x] škola: skrinky; dielňa: perforovaná doska, ponk; maštaľ: balíky, napájačka
- [x] škôlka: stolíky so stoličkami, koberec, polica s hračkami
- [x] pivnica (fľaše, kalové čerpadlo), hasičská zbrojnica (prilby, PS 12, hadica), altánok
