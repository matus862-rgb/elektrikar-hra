#!/bin/bash
# širšie skúšky; výsledok /tmp/testy/regres.txt
. "$(dirname "$0")/cesty.sh"; cd "$PROJ"; L=/tmp/testy; mkdir -p $L; O=$L/regres.txt; : > $O
b(){ m=$1; v=$2; shift 2; timeout -s KILL 300 "$G" --headless --path . -- "$@" > "$L/r_$m.log" 2>&1; echo "$m: $(grep -E "$v" "$L/r_$m.log" | tail -2 | cut -c1-200 | tr '\n' ' ') err=$(grep -c 'SCRIPT ERROR' "$L/r_$m.log")" >> $O; }
J=(sk cs de en pl hu)
for n in $(seq 1 $KAPITOL); do b "kap$n" "TEST hotovo|TEST MUT presunov" --kapitola=$n --vsetko --vyries --mutacie --jazyk=${J[$((n%6))]}; done
# v hotovej kapitole musí ísť každý spotrebič, ktorý je pri zásuvke
echo "spotrebice: spolu=$(cat $L/r_kap*.log | grep -c 'TEST SPOTR') nejde=$(cat $L/r_kap*.log | grep -c 'TEST SPOTR.*=false')" >> $O
# namontované prístroje nesmie zakrývať obklad, náter, nábytok ani záves
for n in $(seq 1 $KAPITOL); do b "zakrytie$n" "TEST ZAKRYTIE" --kapitola=$n --vsetko --vyries --zakrytie_test --jazyk=sk; done
# na každé miesto montáže sa musí dať zamerať z viacerých miest, kam sa dá dôjsť (auto pri stene kedysi zahradilo reflektor)
for n in $(seq 1 $KAPITOL); do b "dosah$n" "TEST DOSAH HOTOVO" --kapitola=$n --dosah_test --jazyk=sk; done
# režim fotenia: let cez steny, vzhľady, postoje, ovládač, dvojica a návrat do hry
for n in 1 5 11 17; do b "foto$n" "TEST FOTO HOTOVO" --kapitola=$n --foto_test --jazyk=sk; done
b foto_dedina "TEST FOTO HOTOVO" --dedina=0 --dedina_stav=17 --foto_test --jazyk=sk
# kresba zapájania po vrstvách: ten istý obrázok ako v jednom kuse a lacné ťahanie žíl
for n in 2 5 11 17; do b "kresba$n" "TEST KRESBA HOTOVO" --kapitola=$n --vsetko --kresba_test=1 --jazyk=sk; done
b menu_chaos "TEST MC hotové" --menu_chaos=60 --seed=2 --jazyk=sk
b chaos10 "TEST CH hotové" --kapitola=10 --vsetko --chaos=300 --seed=5
b chaos4 "TEST CH hotové" --kapitola=4 --vsetko --chaos=300 --seed=7
# po náhodnom vyčíňaní sa kapitola aj nočná porucha musia dať dokončiť; túlanie: hráč nesmie nikde uviaznuť
for n in 4 8 12 15; do s=$RANDOM; b "po_chaose$n-$s" "TEST PCH" --kapitola=$n --chaos=250 --seed=$s --po_chaose --jazyk=sk; done
b po_chaose_por "TEST PCH" --kapitola=10 --porucha=5 --chaos=200 --seed=$RANDOM --po_chaose --jazyk=sk
for n in 8 12 16 17; do echo "tulanie$n: $(timeout 250 "$G" --headless --fixed-fps 60 --path . -- --kapitola=$n --tulanie=600 --seed=$RANDOM --jazyk=sk 2>&1 | grep -E "TEST TUL|SCRIPT" | sed 's/stál vyššie.*zle=/zle=/' | cut -c1-300)" >> $O; done
b dedina "TEST DED problémy" --dedina=0 --dedina_stav=6 --dedina_test
for n in 1 12 $(seq 13 $KAPITOL); do b "vychod$n" "TEST VYCHOD v_ded" --kapitola=$n --vsetko --vyries --vychod_test; done
b postup "TEST POSTUP" --test_postup
b klienti "KLIENTI_VSETCI|SVETLO obyv" --kapitola=1 --klienti_vsetci
b oslava "TEST OSLAVA" --dedina=12 --dedina_stav=$KAPITOL --oslava_hned --oslava_test
b skok "TEST SKOK" --kapitola=1 --skok_test
b postavy "POSTAVY_VSETKY" --kapitola=1 --postavy_vsetky
b cup "CUP predvolene" --kapitola=1 --cup_test
# pravidlá zapojenia proti skutočnému toku prúdu: hra nesmie uznať nič, čo by v skutočnosti nešlo
echo "elektrika: $(timeout 900 "$G" --headless --path . --script "$KOREN/nastroje/vydanie/elektrika_test.gd" -- 600 $RANDOM 2>&1 | grep -E "ELT (zle|HOTOVO)" | tail -3 | cut -c1-200 | tr '\n' ' ')" >> $O
# schodisko do kríža, skrutka uprostred krútenia, zmena okna a jazyka, uspatie počítača, dosť kábla, každé poradie káblov
for n in 9 12; do b "kriz$n" "TEST KRIZ" --kapitola=$n --vsetko --vyries --kriz_test --skrutka_test --jazyk=sk; done
b velkost "TEST VEL" --kapitola=5 --vsetko --velkost_test --jazyk=sk; b jazyk_zmena "TEST JZM" --kapitola=1 --jazyk_zmena --jazyk=sk; b jazyk_dedina "TEST JZM" --kapitola=2 --jazyk_zmena=dedina --jazyk=sk
# nastavenia sa ukladajú a načítavajú; po zmene jazyka neostane nič v starom; dvojklik v menu; tvary a obrázky modelov bez čítania z karty; hodiny počítača, ktoré skočia dozadu; hlásenie vidno v každom okne
for t in jazyk nastavenia dvojklik polia obrazky_modelov hodiny hlasenia schema neulozi cudzia_ruka ruky_svetlo stoja; do D=$(mktemp -d); mkdir -p "$D/godot/app_userdata/Elektrikár"; printf '[nastavenia]\n\njazyk="sk"\n' > "$D/godot/app_userdata/Elektrikár/nastavenia.cfg"; printf '[postup]\n\nodomknute=17\nposledna=10\ndedina_videna=true\nhrdina={\n"meno": "Ela",\n"zena": true\n}\n' > "$D/godot/app_userdata/Elektrikár/postup.cfg"
  echo "$t: $(HOME=$D XDG_DATA_HOME=$D timeout -s KILL 300 "$G" --headless --fixed-fps 60 --path . --script "$KOREN/nastroje/vydanie/${t}_test.gd" -- --mpserver=127.0.0.1:9 2>&1 | grep -E "^(JAZT|NAS|DVK HOTOVO|POL|OBM|HOD HOTOVO|HLASENIA (HOTOVO|ZLE)|SCH (HOTOVO|ZLE)|NEU (HOTOVO|ZLE)|CRU HOTOVO|RUKY (HOTOVO|CHYBA)|STOJA)|SCRIPT ERROR" | tail -3 | cut -c1-200 | tr '\n' ' ')" >> $O; rm -rf "$D"; done
# veci vyhodené na zem a tie, čo ostali po kamarátovi: nesmú skončiť v nábytku ani jedna v druhej a všetky sa dajú zdvihnúť
for t in 1,2,3,4,5,6,7,8,9 10,11,12,13,14,15,16,17; do D=$(mktemp -d); mkdir -p "$D/godot/app_userdata/Elektrikár"; printf '[nastavenia]\n\njazyk="sk"\n' > "$D/godot/app_userdata/Elektrikár/nastavenia.cfg"
  echo "veci na zemi $t: $(HOME=$D XDG_DATA_HOME=$D timeout -s KILL 900 "$G" --headless --fixed-fps 60 --path . --script "$KOREN/nastroje/vydanie/veci_na_zemi_test.gd" -- --domy=$t --miest=3 --seed=$RANDOM --mpserver=127.0.0.1:9 2>&1 | grep -E "ZEM .*(nábytku|nedá)|ZEM HOTOVO|SCRIPT ERROR" | tail -3 | cut -c1-200 | tr '\n' ' ')" >> $O; rm -rf "$D"; done
# chôdza musí byť plynulá pri každom počte snímok (kamera medzi krokmi pohybu)
for f in 50 100 144; do D=$(mktemp -d); mkdir -p "$D/godot/app_userdata/Elektrikár"; printf '[nastavenia]\n\njazyk="sk"\n' > "$D/godot/app_userdata/Elektrikár/nastavenia.cfg"
  echo "plynulosť $f: $(HOME=$D XDG_DATA_HOME=$D timeout -s KILL 300 "$G" --headless --fixed-fps $f --path . --script "$KOREN/nastroje/vydanie/plynulost_test.gd" -- --mpserver=127.0.0.1:9 2>&1 | grep -E "PLY HOTOVO|SCRIPT ERROR" | tail -2 | cut -c1-200 | tr '\n' ' ')" >> $O; rm -rf "$D"; echo "kamarát plynulo $f: $(D=$(mktemp -d); mkdir -p "$D/godot/app_userdata/Elektrikár"; printf '[nastavenia]\n\njazyk="sk"\n' > "$D/godot/app_userdata/Elektrikár/nastavenia.cfg"; HOME=$D XDG_DATA_HOME=$D timeout -s KILL 300 "$G" --headless --fixed-fps $f --path . --script "$KOREN/nastroje/vydanie/kamarat_plynulo_test.gd" -- --mpserver=127.0.0.1:9 2>&1 | grep -E "KPL HOTOVO|SCRIPT ERROR" | tail -2 | cut -c1-200 | tr '\n' ' '; rm -rf "$D")" >> $O; done
# poslušný hráč: veci porozhadzuje a potom robí len to, čo mu povie rada; kurzor na obrazovkách nesmie zmiznúť ani po koliesku
for t in 1,2,3,4,5,6 7,8,9,10,11,12 13,14,15,16,17; do D=$(mktemp -d); mkdir -p "$D/godot/app_userdata/Elektrikár"; printf '[nastavenia]\n\njazyk="sk"\n' > "$D/godot/app_userdata/Elektrikár/nastavenia.cfg"
  echo "rada $t: $(HOME=$D XDG_DATA_HOME=$D timeout -s KILL 900 "$G" --headless --fixed-fps 60 --path . --script "$KOREN/nastroje/vydanie/rada_test.gd" -- $t 1 200 $((RANDOM * 100)) --mpserver=127.0.0.1:9 --bez_kreslenia 2>&1 | grep -E "RADT (ZLE|HOTOVO)|SCRIPT ERROR" | tail -3 | cut -c1-250 | tr '\n' ' ')" >> $O; rm -rf "$D"; done
D=$(mktemp -d); echo "kurzor: $(HOME=$D XDG_DATA_HOME=$D timeout -s KILL 150 xvfb-run -a -s "-screen 0 1280x720x24" "$G" --path . --audio-driver Dummy --rendering-method gl_compatibility --resolution 1280x720 --script "$KOREN/nastroje/vydanie/kurzor_test.gd" -- --bez_3d --jazyk_prvy=sk --mpserver=127.0.0.1:9 2>&1 | grep -E "KURZOR (ZLE|HOTOVO)|SCRIPT ERROR" | tail -3 | cut -c1-200 | tr '\n' ' ')" >> $O; rm -rf "$D"
for n in 9 17; do b "spanok$n" "TEST SPA" --kapitola=$n --spanok_test --seed=$n --jazyk=sk; done
for n in 2 6 12 14; do b "strom$n" "TEST (STR|KAB .*ZLE)" --kapitola=$n --kabel_test --strom_test --jazyk=sk; done
# hra zavretá po ktoromkoľvek úkone aj uprostred pohybu
for n in 1 6 11 16; do b "ulozenie$n" "TEST KU" --kapitola=$n --krok_ulozenie=12 --krok_medzi --chaos=150 --seed=$RANDOM --jazyk=sk; done; b ulozenie_por "TEST KU" --kapitola=10 --porucha=6 --krok_ulozenie=10 --krok_medzi --jazyk=sk
# herný ovládač: chôdza, pohľad, menu a zapájanie; krížom sa musí dať na každé tlačidlo a svorku
b ovladac "TEST OVLADAC" --kapitola=1 --ovladac_test --jazyk=sk
for n in 4 14 $KAPITOL; do b "ovladac$n" "TEST OVLADAC" --kapitola=$n --vsetko --ovladac_test --jazyk=sk; done
b ovladac_dedina "TEST OVLADAC" --dedina=0 --dedina_stav=11 --ovladac_test --jazyk=sk
D=$(mktemp -d); HOME=$D XDG_DATA_HOME=$D XDG_CONFIG_HOME=$D XDG_CACHE_HOME=$D b ovladac_uvod "TEST OVLADAC" --ovladac_uvod; rm -rf "$D"
# zvon na veži naostro: kapitola skončí, až keď zvon udrie, a časovač ho sám zastaví
b zvon "TEST (ZVON|KAPITOLA)" --kapitola=17 --vsetko --vyries --naostro --cakaj=22 --snimka=/tmp/testy/zvon.png --jazyk=sk
# celý príbeh na jeden záťah ako úplne nový hráč (prázdny domovský priečinok), raz aj s vedľajšou úlohou hneď po 5. kapitole
for v in pribeh_test pribeh_test=vedlajsia; do D=$(mktemp -d)
  HOME=$D XDG_DATA_HOME=$D XDG_CONFIG_HOME=$D XDG_CACHE_HOME=$D b "$v" "PRIBEH (HOTOVO|zle)" --$v --jazyk_prvy=sk; rm -rf "$D"; done
D=$(mktemp -d); HOME=$D XDG_DATA_HOME=$D XDG_CONFIG_HOME=$D XDG_CACHE_HOME=$D b stavy "TEST STAVY" --stavy_test --jazyk=sk; rm -rf "$D"   # každá kapitola má vlastné uloženie, Esc a F11 v menu
# zapojenie len podľa rady na obrazovke zapájania, od prvej skrutky, aj s poprehadzovanými žilami a prístrojmi
for n in 3 9 11 12 $(seq 14 $KAPITOL); do for v in rada_zily rada_zily=zle; do b "$v-$n" "RADA ZILY|RADA zle" --kapitola=$n --vsetko --$v --jazyk=sk; done; done
# nočné poruchy (od 1000 pre dvojicu): v každom dome jedna až tri chyby, potom päť za sebou z dediny aj s odchodom do menu
L=$L "$KOREN/nastroje/vydanie/poruchy.sh" 0,1,2,5,9,1000,1001,1004 >> $O
D=$(mktemp -d); mkdir -p "$D/godot/app_userdata/Elektrikár"; printf '[nastavenia]\n\njazyk="sk"\n' > "$D/godot/app_userdata/Elektrikár/nastavenia.cfg"
HOME=$D XDG_DATA_HOME=$D XDG_CONFIG_HOME=$D XDG_CACHE_HOME=$D b poruchy_pribeh "PORP (HOTOVO|zle)" --poruchy_pribeh=5; HOME=$D XDG_DATA_HOME=$D XDG_CONFIG_HOME=$D XDG_CACHE_HOME=$D b fero "FERO (HOTOVO|zle)" --fero_test; rm -rf "$D"
# uloženie po prechode do ďalšej kapitoly a hra vo dvojici cez miestny server
b cudzi "TEST CUDZI" --kapitola=1 --vsetko --vyries --cudzi_test --jazyk=sk
b mp_fuzz "MPF" --kapitola=9 --vsetko --vyries --mp_fuzz=600 --seed=3 --jazyk=sk
b mp_fuzz_por "MPF" --kapitola=3 --porucha=1 --mp_fuzz=800 --seed=1 --jazyk=sk
d(){ echo "dvojica $*: $("$KOREN/nastroje/vydanie/dvojica.sh" "$@" | grep -E "hotové=|koniec=|zle|SCRIPT|zámok" | grep -oE "(hostiteľ|hosť) (hotové=[0-9/]+|kapitola [0-9]+ koniec=[a-z]+)|stratené=[0-9]+|stav=[0-9a-f]+|zle.*|SCRIPT.*|hlavný=[a-z]+" | tr '\n' ' ')" >> $O; }
d 9 --mp_spolu; d 3 --mp_spolu=vsetci; ONESK=400 d 12 --mp_spolu; d 9 --mp_spolu=vypadok; d 9 --mp_spolu=vypadok_h; d 9 --mp_spolu=zamok; d 1 --mp_pribeh=3; d 1 --mp_poruchy=6; NESKORO=9 d 3 --mp_pribeh=1
echo "dvojica naraz (u mňa má byť spolu 1, kábel 26.6 a 30): $(T=110 "$KOREN/nastroje/vydanie/dvojica.sh" 1 --mp_naraz=0 | grep MPN | grep -oE "(hostiteľ|hosť)|u mňa=[0-9]+|metrov=[0-9.]+" | tr '\n' ' ')" >> $O
echo "to isté, keď pritom hosťovi vypadne spojenie: $(T=110 "$KOREN/nastroje/vydanie/dvojica.sh" 1 --mp_naraz=v | grep MPN | grep -oE "(hostiteľ|hosť)|u mňa=[0-9]+|metrov=[0-9.]+" | tr '\n' ' ')" >> $O
for v in s h g; do echo "dvojica, jeden ostane sám ($v): $(T=$([ $v = s ] && echo 420 || echo 220) "$KOREN/nastroje/vydanie/dvojica.sh" 5 --mp_sam=$v | grep MPO | grep -oE "(hostiteľ|hosť) hotovo=[a-z]+" | tr '\n' ' ')" >> $O; done   # s = obaja hotovo, h = hosť, g = hostiteľ
for v in a b; do echo "dvojica, každý iný kábel ($v): $(T=150 "$KOREN/nastroje/vydanie/dvojica.sh" 2 --mp_flex=$v | grep MPF | grep -oE "(hostiteľ|hosť) hotovo=[a-z]+ platný=[a-z]+" | tr '\n' ' ')" >> $O; done
echo "aktualizácia na zlom internete: hotové $("$KOREN/nastroje/vydanie/akt_test.sh" trha bez_casti zly nic | grep -oE "AKT koniec: [a-z]+" | sort | uniq -c | tr '\n' ' ')(má byť 3× hotovo, 1× chyba)" >> $O
"$KOREN/nastroje/vydanie/supis_zdrojov.sh" --over | tail -1 >> $O   # vie hra, čo má načítavať vopred?
# nezbední hráči: náhodné klikanie, pokazené uloženia, pomalý počítač, dvaja v jednej hre
V="$KOREN/nastroje/vydanie"; "$V/opica.sh" 700 501 508; NERV=1 "$V/opica.sh" 700 561 568; ZLE=1 "$V/opica.sh" 150 521 540; FPS=5 "$V/opica.sh" 300 541 543; "$V/opica_spolu.sh" 500 551 554; "$V/vypadky.sh" 1 3; POR=1 "$V/opica.sh" 400 801 810
for f in opica opica_nerv opica_zle opica5 opica_por opica_spolu; do echo "$f: v poriadku $(grep -c 'zle=0 skript=0 zákon=0' $L/$f.txt) z $(grep -vc HOTOVO $L/$f.txt); $(grep -v 'zle=0 skript=0 zákon=0\|HOTOVO' $L/$f.txt | tr '\n' ' ')" >> $O; done
echo "zmiznutá Wi-Fi: $("$V/wifi.sh" g 6 25 25 vie) $("$V/wifi.sh" h 45 10 35) $(ODCHOD=menu "$V/wifi.sh" g 6 40 20 vie) $(ODCHOD=reset "$V/wifi.sh" g 4 60 25)" >> $O
# čakáreň, výber ďalšieho domu, kamarát odíde a dorába sa sám, náhodní hráči v búrke výpadkov
"$V/tlacidla.sh" >> $O; echo "čakáreň: $("$V/cakaren.sh" | tr '\n' ' ') $("$V/cakaren_spolu.sh" | tr '\n' ' ') $("$V/vedla_seba.sh" | tr '\n' ' ')" >> $O; for d in 1,2,3,4,5,6,7,8,9 10,11,12,13,14,15,16,17; do echo "kláves E $d: $(HOME=$(mktemp -d) timeout -s KILL 900 "$G" --headless --fixed-fps 60 --path . --script "$V/klaves_e_test.gd" -- --mpserver=127.0.0.1:9 --domy=$d 2>&1 | grep -E "KE (MŔTVE|HOTOVO)|SCRIPT ERROR" | tr '\n' ' ')" >> $O; done; "$V/vyber_domu.sh" | tr '\n' ' ' >> $O; echo >> $O
for c in cisto pouzil obaja hostitel; do "$V/dlhy_vypadok.sh" $c 2>/dev/null | tr '\n' ' ' >> $O; echo >> $O; done
for c in prazdne vlastne porucha; do "$V/ostal_sam.sh" $c | tr '\n' ' ' >> $O; echo >> $O; done
"$V/burka.sh" $((RANDOM % 900 + 1)) 1000 2>/dev/null >> $O; "$V/burka.sh" $((RANDOM % 900 + 1)) 1000 --opica_porucha=1000 2>/dev/null >> $O
echo "výpadky internetu: $(tr '\n' ' ' < $L/vypadky.txt)" >> $O
timeout -s KILL 150 xvfb-run -a -s "-screen 0 64x64x24" "$G" --path . --rendering-method gl_compatibility --rendering-driver opengl3 --resolution 64x64 --audio-driver Dummy --script "$V/vlakna_test.gd" > $L/vlakna.log 2>&1
echo "vlákna: $(grep VLAKNA $L/vlakna.log) pokazené=$(grep -c 'p_elem->_root\|material. is null\|handle_crash' $L/vlakna.log)" >> $O
b vydrz "VYDRZ kolo" --vydrz=2 --jazyk=sk
# tiché hlásenia enginu (okrem zámerne poškodených údajov a upratovania pri vypnutí)
echo "tiché hlásenia: $(ls $L/r_*.log | grep -v 'fuzz\|cudzi\|stavy\|pohlady' | xargs grep -h '^ERROR:' | grep -v 'still in use at exit\|were leaked at exit\|Parse JSON failed\|"material" is null' | sort | uniq -c | sort -rn | head -5 | cut -c1-160 | tr '\n' ';')" >> $O
echo HOTOVO >> $O
