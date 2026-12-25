# spoločné cesty; KOREN = priečinok repozitára, G = editor Godot 4.7.2 (presne tá verzia, ktorú má ElektrikarHra.exe)
KOREN=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd); export KOREN
export GDIR=${GDIR:-$HOME/godot-4.7.2}; [ -d /home/claude/gd ] && GDIR=/home/claude/gd
export G=$GDIR/Godot_v4.7.2-stable_linux.x86_64
PROJ=${PROJ:-$KOREN/godot}; export PROJ
