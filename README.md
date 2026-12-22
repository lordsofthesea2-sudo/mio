# no a la pala full scripts

Script de **Blox Fruits** para Delta, Madium y Real.

## Funciones

- **Auto Farm** con **INF RANGE** activado por defecto: engancha NPCs de todo el mapa y se teletransporta a pegarles.
- **Auto Quest**: va al quest giver, abre el diálogo y acepta la misión; si el diálogo no aparece, usa el remoto `StartQuest` como respaldo.
- **Auto Stats**: reparte los puntos con `AddPoint` en Melee, Defense, Sword, Gun, Blox Fruit o Reparto.
- **Selector de Zona**: `Auto` o cualquier quest giver detectado.
- **Auto Collect** y **Fruit Finder** con detección de atascos.
- **Panel** «no a la pala full scripts» con marca de agua del letrero, botón para minimizar y botón flotante para reabrir. Se arrastra desde el encabezado y escala según la pantalla.
- Anti-AFK incluido.

## Uso

1. Abre Blox Fruits en Roblox.
2. Copia todo el contenido de `no_a_la_pala_full_scripts.lua` en tu ejecutor y ejecútalo.
3. Enciende `AUTO FARM`. `AUTO QUEST` ya viene encendido; `INF RANGE` viene encendido.
4. `AUTO STATS` se activa aparte y el stat objetivo se cambia con el botón `STATS`.
5. Para cambiar de isla usa `ZONA` o deja `Auto`.

## Loader desde GitHub

Sube este repo como público y reemplaza `USUARIO` y `REPO`:

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/USUARIO/REPO/main/no_a_la_pala_full_scripts.lua"))()
```

## Configuración

Todo lo ajustable está en la tabla `CONFIG` al inicio del script: rango de farm, `INF_RANGE`, radio de zona, teclas de skills, tiempos de misión, stats y recolección.
