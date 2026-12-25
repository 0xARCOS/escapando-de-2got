#!/bin/bash
# Capturas de una partida guiada. Uso: ./shots.sh <guion> <salida.png> <segundos> <parte>
O=$(mktemp -d); XDG_DATA_HOME=$O/d timeout -k 1 ${3:-60} xvfb-run -a -s "-screen 0 844x390x24" ${GODOT:-../godot/godot} --audio-driver Dummy --rendering-driver opengl3 --resolution 844x390 -s tests/$1.gd -- $O $4 </dev/null 2>&1 | grep -vE '^$|V-Sync|vsync|OpenGL API|Godot Engine|leaked|cleanup'
ffmpeg -loglevel error -y -pattern_type glob -i "$O/*.png" -vf "scale=640:-1,tile=3x4" $2; rm -r $O
