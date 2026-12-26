# spoločné cesty; KOREN = priečinok repozitára, G = editor Godot 4.7.2 (presne tá verzia, ktorú má ElektrikarHra.exe)
KOREN=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd); export KOREN
export GDIR=${GDIR:-$HOME/godot-4.7.2}; [ -d /home/claude/gd ] && GDIR=/home/claude/gd
export G=$GDIR/Godot_v4.7.2-stable_linux.x86_64
PROJ=${PROJ:-$KOREN/godot}; export PROJ
KAPITOL=$(python3 -I -c "import json,sys; print(len(json.load(open(sys.argv[1]))))" "$PROJ/data/kapitoly.json"); export KAPITOL   # počet kapitol aj s vedľajšími úlohami
