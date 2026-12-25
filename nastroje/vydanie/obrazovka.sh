#!/bin/bash
# obrazovka.sh výstup kapitola id [ďalšie prepínače]  – obrazovka zapájania bez 3D; id „-“ = len izba s úlohami
v=$1; k=$2; id=$3; shift 3; [ "$id" = "-" ] && o=() || o=(--vsetko --obrazovka=$id)
GT_TIMEOUT=280 "$(dirname "$0")/snimka.sh" --kapitola=$k --kvalita=0 --jazyk=${JZK:-sk} --bez_klienta --bez_3d "${o[@]}" "$@" --snimka=$v | grep -E "SCRIPT ERROR|Parse" | head -5
