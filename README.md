# Last Lighthouse

Roblox-spel: verdedig de laatste vuurtoren tegen zeemonsters. Spelplan: [docs/spelplan.md](docs/spelplan.md).

## Eenmalig installeren

1. **Rokit** (installeert Rojo in de juiste versie): https://github.com/rojo-rbx/rokit
2. In deze map: `rokit install`
3. **Rojo-plugin** in Roblox Studio: open Studio en voer `rojo plugin install` uit in een terminal, of installeer "Rojo" via de Creator Store.

## Koppelen met Roblox Studio

1. In deze map: `rojo serve`
2. Open in Studio een lege Baseplate.
3. Plugins → Rojo → **Connect**.

Wijzigingen in `src/` verschijnen dan direct in Studio.

## Structuur

| Map | Wordt in Studio |
| --- | --- |
| `src/server` | ServerScriptService.Server (Script; `*Service`-modules worden automatisch geladen) |
| `src/client` | StarterPlayerScripts.Client (LocalScript; `*Controller`-modules worden automatisch geladen) |
| `src/shared` | ReplicatedStorage.Shared (`Config/` en `Remotes`) |
| `src/world/Map.model.json` | Workspace.Map: tijdelijke blokken voor vuurtoren, deur, strand, zee en spawnpunten |
| `src/lobby/server`, `src/lobby/client` | Alleen in de lobby-place (via `lobby.project.json`) |
| `src/world/Lobby.model.json` | Workspace.Lobby: kade met een steiger per kust |

Pas scripts en `Workspace.Map` niet in Studio aan: Rojo overschrijft ze. Wijzig de bestanden in `src/`.

## Opslaan testen in Studio

Zonder DataStore-toegang werkt alles, maar wordt niets bewaard na het stoppen (ProfileStore gebruikt dan een tijdelijke mock).
Om echt op te slaan:

1. File → **Publish to Roblox** (eenmalig).
2. Home → **Game Settings** → **Security** → zet **Enable Studio Access to API Services** aan → Save.

Externe code staat in `third_party/README.md`.

## Twee places: lobby en kust

De game bestaat uit twee places in dezelfde Roblox-game:

| Place | Rojo-project | Inhoud |
| --- | --- | --- |
| Lobby (de **startplace**) | `lobby.project.json` | Kade met steigers, groepen tot 4, teleporteren |
| Kust | `default.project.json` | De vuurtoren en het echte spel |

Eenmalig instellen:

1. Creator Dashboard → je game → **Places** → **Add Place**: maak een nieuwe place "Kust".
2. Open de **startplace** in Studio en koppel Rojo met `lobby.project.json` → publiceer.
3. Open de place **Kust** in Studio en koppel Rojo met `default.project.json` → publiceer.
4. Zet beide place-ID's (te zien bij Places in het Creator Dashboard) in `src/shared/Config/Places.luau` en publiceer beide places opnieuw.

Teleporteren werkt alleen in de gepubliceerde game, niet in Studio. In Studio kies je de kust met `studioCoast` in `Config/Places.luau`.
