#!/bin/bash
# tiene.sh – kreslia sa tiene lámp, aj keď sa nič nehýbe? V zastavenom svete má byť nula (na dvore ostáva mesiac).
# Treba xvfb-run; bežným veľkým skúškam stačí headless, preto je to samostatne: tiene.sh [kapitoly…]
. "$(dirname "$0")/cesty.sh"; cd "$PROJ"
for k in d ${@:-1 2 9 11 17}; do K="--kapitola=$k --vsetko"; [ $k = d ] && K="--dedina=0 --dedina_stav=17"
timeout -s KILL 300 xvfb-run -a -s "-screen 0 320x180x24" "$G" --path . --fixed-fps 100 --rendering-method gl_compatibility --rendering-driver opengl3 --resolution 320x180 --audio-driver Dummy -- --jazyk=sk --kvalita=3 $K --bez_kreslenia --atlas_test --len_teraz 2>&1 | grep -E "zastavený|bežiaci|SCRIPT"; done
