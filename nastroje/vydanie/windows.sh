#!/bin/bash
# windows.sh [prepínače hry…] – hra v skutočnom programe pre Windows (ElektrikarHra.exe) cez wine, so skúšobnými prepínačmi.
# Vydaný program nemá všetko, čo má editor (napr. kompresiu textúr) – takéto rozdiely ukáže len táto skúška.
#   ZOSTAV=1        znova zabalí hru (po každej zmene skriptov); RD=vulkan|opengl3|headless; OKNO=640x360; GT=sekundy
#   príklad: ZOSTAV=1 RD=opengl3 windows.sh --kapitola=14 --vsetko --vyries '--snimka=Z:\tmp\w.png'
# Treba raz: apt-get install -y --no-install-recommends wine wine64
. "$(dirname "$0")/cesty.sh"; W=/tmp/skuska_windows; export WINEPREFIX=$W/wine; B=${BALIK:-$KOREN/balik}; mkdir -p $W/hra $W/domov
L=/usr/lib/wine/wine64; [ -x $L ] || { echo "chýba wine: apt-get install -y --no-install-recommends wine wine64"; exit 1; }
cisto(){ env -i HOME=$W/domov PATH=/usr/bin:/bin WINEPREFIX=$WINEPREFIX LANG=C.UTF-8 WINEDEBUG=-all WINEDLLOVERRIDES="mscoree,mshtml=" VK_ICD_FILENAMES=${VK_ICD:-/opt/lavapipe/lvp_icd.json} ${DISPLAY:+DISPLAY=$DISPLAY} "$@"; }
if [ ! -d $WINEPREFIX/drive_c/windows ]; then
  cisto timeout 200 $L wineboot -i >/dev/null 2>&1; sleep 3
  # wine 9.0: VirtualProtect bez štvrtého parametra spadne (Godot ho tak volá) – preskočiť čítanie z nuly
  python3 -I - /usr/lib/x86_64-linux-gnu/wine/x86_64-windows/kernelbase.dll $WINEPREFIX/drive_c/windows/system32/kernelbase.dll <<'P'
import sys
for f in sys.argv[1:]:
    d=bytearray(open(f,'rb').read()); v=bytes.fromhex('833b087506c703040000004883c450'); i=d.find(v)
    if i>0 and d.find(v,i+1)<0: d[i:i+5]=bytes.fromhex('eb09909090'); open(f,'wb').write(d); print('opravené',f)
P
  cisto /usr/lib/wine/wineserver64 -k; sleep 1
fi
if [ -n "$ZOSTAV" ] || [ ! -f $W/hra/ElektrikarHra.pck ]; then
  rm -rf $W/zdroj; mkdir -p $W/zdroj; cp -a "$PROJ" $W/zdroj/godot; rm -f $W/zdroj/godot/hra.zip
  sed -i 's/OS.has_feature("editor")/true/' $W/zdroj/godot/skripty/hra.gd
  timeout 300 "$G" --headless --path $W/zdroj/godot --export-pack Windows $W/hra/ElektrikarHra.pck 2>&1 | grep -iE "error" | head -5
  [ -f $W/hra/ElektrikarHra.exe ] || unzip -qo "${ZIP:-/home/claude/elektrikar-hra/godot/hra.zip}" ElektrikarHra.exe -d $W/hra
fi
O=${OKNO:-640x360}; A="--audio-driver Dummy"
case ${RD:-vulkan} in opengl3) A="$A --rendering-method gl_compatibility --rendering-driver opengl3";; headless) A="--headless";; esac
cd $W/hra; xvfb-run -a -s "-screen 0 ${O}x24 -ac" bash -c 'exec env -i HOME='$W/domov' PATH=/usr/bin:/bin WINEPREFIX='$WINEPREFIX' LANG=C.UTF-8 WINEDEBUG=-all WINEDLLOVERRIDES="mscoree,mshtml=" VK_ICD_FILENAMES='${VK_ICD:-/opt/lavapipe/lvp_icd.json}' DISPLAY=$DISPLAY timeout -s KILL '${GT:-500}' '$L' ElektrikarHra.exe '"$A"' --resolution '$O' -- "--balik=Z:'"$(realpath "$B" | sed 's#/#\\#g')"'" "$@"' _ "$@" 2>&1 | grep -v ALSA
