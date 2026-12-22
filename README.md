# No Pala Senior Suite · Blox Fruits

Script Luau completo para Delta, Fluxus, Xeno, Madium o Real. UI 100% nativa de Roblox, sin librerías externas.

## Cómo usar

1. Copiá todo el contenido de `no_a_la_pala_full_scripts.lua`.
2. Pegalo en el ejecutor con Blox Fruits abierto y ejecutalo.
3. El panel de 520×420 aparece centrado. Se arrastra desde el header y se redimensiona desde la esquina.
4. El botón `–` oculta la ventana y deja el botón flotante `MENÚ`.

## Loader desde GitHub

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/lordsofthesea2-sudo/mio/main/no_a_la_pala_full_scripts.lua"))()
```

## Tabs

- **Farm:** Auto Farm, Auto Quest, selector de isla/modo/ruta, altura sobre el NPC, rango, Inf Range, delay, intervalo de misión, Auto Fruit Farm con rareza y acción, Auto Raid, filtro party, Auto Materials, Auto Bounty.
- **Combat:** Aimbot con FOV/smoothing/predicción, prioridad de objetivo, Kill Aura, Auto Dodge, Auto Parry, Auto Skill con rotación e intervalo, Auto Combo configurable.
- **Movement:** Speed, Fly, Noclip, teleport a isla/NPC/boss/fruta/cofre, Server Hop por jugadores y región.
- **Visuals:** ESP de jugadores, frutas, cofres, NPCs, bosses y barcos con cajas, tracers, vida, nombre y distancia; waypoints custom con TP.
- **Utility:** Auto Rejoin con backoff, Anti-AFK, Auto Claim, Auto Trade (accept/decline/smart), Auto Chat, HUD flotante, stats en vivo y perfiles JSON.
- **Config:** guardar/cargar/reset de config, centrar ventana, reset tamaño, gestor de keybinds y Panic.

## Teclas por defecto

- `P` — Panic: apaga todas las features.
- `V` — Speed · `F` — Fly · `N` — Noclip · `E` — Aimbot · `R` — Kill Aura.

Reasignables desde **Config → GESTOR DE KEYBINDS**.

## Datos editables

Los nombres del juego están en `GameData` al inicio: `IslandCenters`, `EnemyFolders`, `Remotes`, `FruitRarities`, `Keys`, etc.

## Perfiles

`Config` se serializa a JSON con `writefile`/`readfile` si el executor los expone; si no, queda en `getgenv().NoPalaMemoryConfig`. Nombre de archivo: `nopala_senior_<perfil>.json`.
