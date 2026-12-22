# no a la pala full scripts

Script de **Blox Fruits** para Delta, Madium y Real.

## Funciones

- **Auto Farm** con **INF RANGE** activado por defecto: engancha NPCs de todo el mapa y se teletransporta a pegarles.
- **Se mantiene arriba del NPC** (`STAY_ABOVE = true`, `FARM_HEIGHT = 16` studs) y lo mira de frente para que no lo mate mientras farmea.
- **Auto combate**: al encender Auto Farm equipa solo la herramienta `Combat` (o la primera herramienta de la mochila) y la re-equipa cada 2,5 s.
- **Auto Quest**: va al quest giver, abre el diálogo y acepta la misión; si el diálogo no aparece, usa el remoto `StartQuest` como respaldo.
- **Auto Stats**: reparte los puntos con `AddPoint` en Melee, Defense, Sword, Gun, Blox Fruit o Reparto.
- **Selector de Zona**: `Auto` o cualquier quest giver detectado.
- **Auto Collect** y **Fruit Finder** con detección de atascos.
- **Panel renovado** «no a la pala full scripts»: tarjeta principal de Auto Farm con indicador de estado, barra de estado con contador de kills, switches animados, filas de selección para stat y zona, tiles para Collect/Frutas. Se minimiza con el botón `–` y se reabre con el botón flotante del letrero; se arrastra desde el encabezado.
- Anti-AFK incluido.

## Uso

1. Abre Blox Fruits en Roblox.
2. Copia todo el contenido de `no_a_la_pala_full_scripts.lua` en tu ejecutor y ejecútalo.
3. Enciende `AUTO FARM`: equipa combate solo, acepta la misión y empieza a farmear arriba de los NPCs. `AUTO QUEST` e `INF RANGE` ya vienen encendidos.
4. `AUTO STATS` se activa aparte y el stat objetivo se cambia con el botón `STATS`.
5. Para cambiar de isla usa `ZONA` o deja `Auto`.

## Loader desde GitHub

Sube este repo como público y reemplaza `USUARIO` y `REPO`:

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/USUARIO/REPO/main/no_a_la_pala_full_scripts.lua"))()
```

## Configuración

Todo lo ajustable está en la tabla `CONFIG` al inicio del script: rango de farm, `INF_RANGE`, radio de zona, teclas de skills, tiempos de misión, stats y recolección.
