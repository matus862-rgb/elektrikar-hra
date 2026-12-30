#!/bin/bash
# wifi.sh komu(h|g) výpadok_s server_zistí_po_s trvanie_s [vie] – jednému z dvojice zmizne Wi-Fi a server o tom chvíľu nevie; na konci musia byť spolu
#   vie = počítač výpadok zistí hneď (vypnutá Wi-Fi), bez neho nezistí nič (vypadol internet za smerovačom)
#   ODCHOD=menu  počas výpadku odíde do menu a potom sa vráti kódom; ODCHOD=reset  zhasne mu celý počítač a vráti sa po reštarte (len hosť)
#   WORKER=…/mp/worker.js WIFI_NODE=priečinok s miniflare → skutočný kód servera, inak mp_server.py
. "$(dirname "$0")/cesty.sh"; D=$(dirname "$(readlink -f "$0")"); L=/tmp/testy/wifi; mkdir -p $L; W=$(mktemp -d); export WIFI_ZNACKA=$W/z_ WIFI_NODE; cd "$PROJ"
X=$((30000 + RANDOM % 9000)); echo ok > $W/r_h; echo ok > $W/r_g; PP=""
if [ -n "$WORKER" ]; then node "$D/wifi/server.mjs" $X "$WORKER" > $L/server.log 2>&1 & else python3 "$D/mp_server.py" $X 40 > $L/server.log 2>&1 & fi; PP="$!"
i=0; for w in h g; do i=$((i+1)); python3 "$D/wifi/brana.py" $((X+i)) $X $W/r_$w > $L/brana_$w.log 2>&1 & PP="$PP $!"; done; sleep 4; PS=""; i=0
hrac() { exec env HOME=$W/$1 XDG_DATA_HOME=$W/$1 timeout -s KILL 280 "$G" --headless --max-fps 60 --path . --script "$D/wifi_test.gd" -- $1 --mpserver=127.0.0.1:$([ $1 = h ] && echo $((X+1)) || echo $((X+2))); }
for w in h g; do U="$W/$w/godot/app_userdata/Elektrikár"; mkdir -p "$U"; printf '[postup]\n\nodomknute=17\nposledna=3\ndedina_videna=true\n' > "$U/postup.cfg"; printf '[nastavenia]\n\njazyk="sk"\n' > "$U/nastavenia.cfg"
  hrac $w > $L/$w.log 2>&1 & PS="$PS $!"; PG=$!; done
for i in $(seq 160); do [ -f $W/z_h_pripraveny ] && [ -f $W/z_g_pripraveny ] && break; sleep 0.5; done; sleep 2
echo "mraz $5" > $W/r_$1
[ "$ODCHOD" = menu ] && touch $W/z_odid; [ "$ODCHOD" = reset ] && { sleep 1; pkill -9 -P $PG; }
sleep $2; echo "nova $3" > $W/r_$1
[ "$ODCHOD" = menu ] && touch $W/z_vrat; [ "$ODCHOD" = reset ] && { WIFI_NAVRAT=1 hrac g > $L/g.log 2>&1 & PS="$PS $!"; sleep 12; }
sleep $4; touch $W/z_koniec; wait $PS; kill $PP
echo "$ODCHOD $*: $(grep -ohE 'VYSLEDOK [hg] zle=[0-9]+' $L/h.log $L/g.log | tr '\n' ' ') skript=$(cat $L/h.log $L/g.log | grep -c 'SCRIPT ERROR')"; rm -rf $W
