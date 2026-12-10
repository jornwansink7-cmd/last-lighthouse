# Last Lighthouse

Roblox-spel: je bent de laatste vuurtorenwachter. Herstel je eigen eiland (lobby) met coins die je verdient door wezens te verslaan in **Verdedigen** (7 waves per locatie) en **Story mode** (15 stages, op zoek naar overlevenden). First-person, voxelstijl, 's nachts, solo of co-op tot 4.

Het volledige spelplan staat in `docs/spelplan.md` (nieuw ontwerp; het oude dag/nacht-plan is vervangen, alleen de lichtbundel bleef). Lees dat bestand voordat je aan een nieuwe fase begint. Stijlvoorbeelden staan in `docs/referenties/`: gebruik ze voor sfeer en camera, maar kopieer geen modellen, logo's, namen of UI één-op-één.

## Werkwijze

- Werk één fase tegelijk (zie "Bouwplan per fase" in docs/spelplan.md).
- Maak eerst een kort plan van wat je gaat aanpassen en wacht op akkoord voordat je code schrijft.
- Leg na elke fase in 3-5 regels uit hoe ik het in Roblox Studio test.
- Communiceer in het Nederlands; code, bestandsnamen en comments in het Engels.

## Techniek

- Rojo, drie places met elk een projectbestand: `lobby.project.json`, `defense.project.json`, `story.project.json` (zie "Drie places met Rojo" in docs/spelplan.md). `src/shared` → ReplicatedStorage in elke place.
- Luau met `--!strict`, bestanden eindigen op `.luau`.
- Server-authoritative: schade, kills, coins, aankopen, upgrades, attachment-drops en opslaan gebeuren alleen op de server. De client stuurt alleen verzoeken via RemoteEvents in `shared/Remotes.luau`.
- Alle spelwaarden (HP, schade, kansen, kosten, waves, thema's) staan in `src/shared/Config/`. Nooit getallen hard in services zetten.
- Vijandgedrag: één module per rol; een thema is alleen een andere skin en naam.
- Modellen: grijze placeholders van weinig Parts met vaste map en naam, zodat ze later door MeshParts te vervangen zijn.
- Test-instellingen (start-coins, ontgrendelingen, start-wave) alleen in Studio (`RunService:IsStudio()`), en in Config.
- Opslaan met ProfileStore.
- Houd rekening met performance: maximaal ~30 vijanden tegelijk tot er geoptimaliseerd wordt.

## Communicatie

- Stel vragen altijd als meerkeuzevraag, zodat ik alleen hoef aan te vinken.

## Stand van zaken

- Fase 0, 1, 2 en 3 zijn klaar. Fase 3 (wapenwinkel, 10 wapens, 2 slots na Arsenaal, bewegende oefenpop) is in Studio getest in de Verdedigen-place; de winkel draaide daar tijdelijk, nog niet in de echte lobby-place. Volgende: fase 4a (vijanden deel 1). Werk deze lijst bij na elke fase.
- Test-instellingen voor Studio staan in `src/shared/Config/Studio.luau`. Met `loadout = { "SniperRifle", "Minigun" }` neem je wapens mee zonder ze te kopen.
- Typecheck alle drie places met `bash tools/check.sh <pad naar globalTypes.d.luau>` (rojo + luau-lsp 1.70.1, staat in `~/.local/bin`).
- Het lobby-eiland wordt gegenereerd met `tools/generate_lobby.py`.
- 3D-modellen (Blender, voxelstijl) komen in `assets/models/` met het .blend-bestand in `assets/blender/`.
- Let op: de oude vliegende vijand (Spookmeeuw) kwam nooit bij de deur aan. Bouw de Vlieger in fase 4a opnieuw en test hem goed.
