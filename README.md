# Escapando de 2got

**[Descargar para Android o jugar en el navegador](https://2got.netlify.app)**

Juego de terror en primera persona para Android y navegador, hecho con Godot 4.7.

Trabajas de noche en un hospital cerrado. Cada turno tiene una misión y un ascensor para salir. 2got patrulla los pasillos: te ve, te oye correr y te busca.

- Cinco noches con misiones distintas: fusibles, válvulas, cuadro eléctrico, llaves y etiquetas
- Salas con nombre, mapa y taquillas para esconderse
- Una nota oculta en cada noche y dos finales
- Modo sin fin al terminar la quinta noche
- Subtítulos de sonidos y opción de menos destellos

## Abrirlo

Abre `project.godot` con Godot 4.7.1 y pulsa F5.

| Acción | En el móvil | En el ordenador |
| --- | --- | --- |
| Andar | Pulgar izquierdo | W A S D |
| Correr | Palanca hasta el borde | Mayúsculas |
| Mirar | Pulgar derecho | Ratón |
| Usar o esconderse | Botón rojo | E |
| Linterna | Luz | F |
| Mapa | Mapa | M |

## Archivos

- `rules.gd`: mapa, misiones y comportamiento de 2got, sin gráficos
- `world.gd`, `furniture.gd`, `creature.gd`, `post.gdshader`: imagen
- `sound.gd`, `snd.py`, `snd2.py`: sonido
- `main.gd`: menús, controles, escenas y partida guardada
- `descargas/`: APK y archivos que usa la página de descargas (también los de «2got: No le abras» y «Mamá está escribiendo…»)
- `web/index.html`: página que carga la versión web; espera el motor comprimido (`gzip -9 index.wasm`)

## Pruebas

Con el programa de Godot en la variable `GODOT`:

```bash
GODOT=/ruta/a/godot ./sim.sh 24
```

Simula partidas de todas las noches y dice cuántas se ganan. `tests/touch.gd` y `tests/perf.gd` prueban los controles táctiles, el mapa y lo que cuesta dibujar; `tests/end_a.gd` y `tests/end_b.gd`, los dos finales.

## Créditos

- Criatura (modelo 3D) y parte de los sonidos: generados con IA en Higgsfield
- Programado con ayuda de IA
- Motor: Godot Engine (licencia MIT)
- Letras: Saira y Saira Stencil One (licencia OFL, en `assets/OFL.txt`)
