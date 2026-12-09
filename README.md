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

Pas scripts en `Workspace.Map` niet in Studio aan: Rojo overschrijft ze. Wijzig de bestanden in `src/`.

## Opslaan testen in Studio

Zonder DataStore-toegang werkt alles, maar wordt niets bewaard na het stoppen (ProfileStore gebruikt dan een tijdelijke mock).
Om echt op te slaan:

1. File → **Publish to Roblox** (eenmalig).
2. Home → **Game Settings** → **Security** → zet **Enable Studio Access to API Services** aan → Save.

Externe code staat in `third_party/README.md`.
