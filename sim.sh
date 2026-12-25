#!/bin/bash
# Simula todas las noches a la vez. Uso: ./sim.sh <partidas>
GD=${GODOT:-../godot/godot}; for n in ${2:-0 1 2 3 4 10}; do for s in cauto loco; do echo $n $s; done; done | xargs -P 4 -L 1 sh -c 'timeout -k 1 55 '$GD' --headless -s tests/sim.gd -- $0 $1 '$1' </dev/null 2>&1 | grep -E "noche|ERROR|rules.gd|sim.gd"' | sort
