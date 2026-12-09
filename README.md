# Last Lighthouse

Roblox-spel: je bent de laatste vuurtorenwachter. Herstel je eiland met coins uit Verdedigen en Story mode. Spelplan: [docs/spelplan.md](docs/spelplan.md).

## Eenmalig installeren

1. **Rokit** (installeert Rojo in de juiste versie): https://github.com/rojo-rbx/rokit
2. In deze map: `rokit install`
3. **Rojo-plugin** in Roblox Studio: open Studio en voer `rojo plugin install` uit in een terminal, of installeer "Rojo" via de Creator Store.

## Drie places

De game bestaat uit drie places in dezelfde Roblox-game. Elke place heeft een eigen Rojo-projectbestand:

| Place | Rojo-project | Inhoud |
| --- | --- | --- |
| Lobby (de **startplace**) | `lobby.project.json` | Je eiland, upgrades, wapenwinkel, werkbank, party |
| Verdedigen | `defense.project.json` | 7 waves bij een andere vuurtoren, lichtbundel |
| Story | `story.project.json` | De 15 eilanden |

## Koppelen met Roblox Studio

Open per place een eigen Studio-bestand en koppel het met het juiste project. Elk project draait op een eigen poort:

1. In deze map, één terminal per place die je wilt testen:
   - `rojo serve lobby.project.json --port 34872`
   - `rojo serve defense.project.json --port 34873`
   - `rojo serve story.project.json --port 34874`
2. Open in Studio een lege Baseplate (of de gepubliceerde place).
3. Plugins → Rojo → vul de poort in → **Connect**.

In VS Code kun je met de Rojo-extensie (sync-icoon) ook het projectbestand kiezen.

## Structuur

| Map | Wordt in Studio |
| --- | --- |
| `src/shared` | ReplicatedStorage.Shared in elke place (`Config/`, `Remotes`, `UiKit`, `Bootstrap`) |
| `src/common/server` | ServerScriptService.Server.Common in elke place (`DataService`, ProfileStore) |
| `src/lobby/server`, `src/lobby/client` | Server-script en client-script van de lobby |
| `src/match/server`, `src/match/client` | `Server.Match` en `Client.Match` in Verdedigen en Story (schieten, HUD) |
| `src/defense/...`, `src/story/...` | Server- en client-script van Verdedigen en Story |
| `src/world/*.model.json` | De kaart van elke place (grijze placeholders) |

Elke `*Service` (server) en `*Controller` (client) wordt automatisch gestart, ook in de submappen.
Pas scripts en de kaart niet in Studio aan: Rojo overschrijft ze. Wijzig de bestanden in `src/`.

## Testen in Studio

Test-instellingen staan in `src/shared/Config/Studio.luau` (start-coins, gekochte upgrades, gehaalde story stages, start-wave). Ze werken alleen in Studio, nooit in de echte game.

## Opslaan testen in Studio

Zonder DataStore-toegang werkt alles, maar wordt niets bewaard na het stoppen (ProfileStore gebruikt dan een tijdelijke mock).
Om echt op te slaan:

1. File → **Publish to Roblox** (eenmalig).
2. Home → **Game Settings** → **Security** → zet **Enable Studio Access to API Services** aan → Save.

Externe code staat in `third_party/README.md`.

## Places publiceren en koppelen

1. Creator Dashboard → je game → **Places** → **Add Place**: maak de places "Verdedigen" en "Story".
2. Open elke place in Studio, koppel Rojo met het bijbehorende projectbestand en publiceer.
3. Zet de place-ID's in `src/shared/Config/Places.luau` en publiceer alle places opnieuw.

Teleporteren werkt alleen in de gepubliceerde game, niet in Studio.
