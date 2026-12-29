#!/bin/bash
# programy.sh zbieraj [kvality]  – prejde celú hru na falošnej karte (postav.sh) a pozbiera programy povrchov, ktoré si engine zložil
# programy.sh zabal [od čísla]    – zabalí ich do balik/modely/programy_karty_N.pck (od čísla N > 1 len tie, ktoré v hre ešte nie sú)
# programy.sh over balíček.pck    – príbeh z hotového balíčka od prázdnej zásobárne; vypíše programy, ktoré v hre chýbajú
# Kedy: po novej verzii enginu všetko odznova, po nových druhoch povrchov „over“ a chýbajúce pridať ďalším číslom.
. "$(dirname "$0")/../cesty.sh"; D=$(dirname "$(readlink -f "$0")"); M=${MOCK:-/tmp/mock}; H=${HD:-/tmp/hr_programy}; U="$H/godot/app_userdata/Elektrikár"; O=/tmp/testy/programy.txt; mkdir -p /tmp/testy
export VK_ICD_FILENAMES=$M/mock.json VK_DRIVER_FILES=$M/mock.json
hraj(){ q=$1; co=$2; L=/tmp/testy/programy_${co:0:14}_$q.log; T=$(date +%s); rm -rf "$U"/*.cfg "$U"/rozohran* "$H/ElektrikarHra"
  printf '[nastavenia]\n\njazyk="sk"\ncela=false\nauto_mierka=false\nkvalita=%d\n[grafika]\n\nkvalita=%d\n' $q $q > "$U/nastavenia.cfg"
  [ "$co" = poruchy_pribeh=20 ] && printf '[postup]\n\nodomknute=17\nposledna=10\ndedina_videna=true\nhrdina={\n"meno": "Jano",\n"zena": false\n}\n' > "$U/postup.cfg"
  HOME=$H XDG_DATA_HOME=$H timeout -s KILL 2400 xvfb-run -a -s "-screen 0 1280x720x24" "$G" "${@:3}" --fixed-fps 60 --resolution 640x360 --audio-driver Dummy --disable-vsync -- --$co --mpserver=127.0.0.1:9 --kompresia_procesorom > $L 2>&1
  echo "q=$q $co skript=$(grep -c 'SCRIPT ERROR' $L) $(grep -oE 'HOTOVO.*' $L | tail -1) programov $(find "$U/shader_cache" -name '*.vulkan.cache' | wc -l) $(du -sm "$U/shader_cache" | cut -f1) MB $(( $(date +%s) - T )) s" | tee -a $O; }
case $1 in
zbieraj) rm -rf "$H"; mkdir -p "$U"; : > $O; cd "$PROJ"; HOME=$H XDG_DATA_HOME=$H timeout -s KILL 900 xvfb-run -a -s "-screen 0 1280x720x24" "$G" --path . --resolution 640x360 --audio-driver Dummy --disable-vsync --script "$D/modely.gd" -- --kvalita=2 --kompresia_procesorom 2>&1 | grep MODELY | tee -a $O
  for q in ${2:-3 2 1 0}; do for co in pribeh_test pribeh_test=vedlajsia poruchy_pribeh=20; do hraj $q $co --path .; done; done;;
zabal) "$G" --headless --path "$PROJ" --script "$D/zabal.gd" -- "$U/shader_cache" "$KOREN/balik/modely/programy_karty_%d.pck" 24 ${2:-1} $UZ
  # odtlačky do hry: poškodený alebo starý súbor hra nepoužije
  python3 -I -c 'import hashlib,json,sys,os
v=[]
while os.path.exists(sys.argv[1]%(len(v)+1)): v.append(hashlib.sha256(open(sys.argv[1]%(len(v)+1),"rb").read()).hexdigest())
open(sys.argv[2],"w").write(json.dumps(v)+"\n"); print("odtlačkov",len(v))' "$KOREN/balik/modely/programy_karty_%d.pck" "$PROJ/data/programy.json";;
over) H=$H-over; U="$H/godot/app_userdata/Elektrikár"; rm -rf "$H"; mkdir -p "$U"; : > $O; cd /; for co in pribeh_test pribeh_test=vedlajsia poruchy_pribeh=20; do hraj 2 $co --main-pack "$2"; done
  echo "chýba v hre: $(find "$U/shader_cache/SceneForwardClusteredShaderRD" -name '*.vulkan.cache' | wc -l)";;
esac
