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

- Fase 0 t/m 8 (met 4a en 4b) zijn klaar. De winkel (fase 3) is alleen tijdelijk in de Verdedigen-place getest, nog niet in de echte lobby-place. Volgende: fase 9. Werk deze lijst bij na elke fase.
- Fase 8: attachments. Logica in `shared/AttachmentUtil` (rollen, teksten, `stats(collection, weaponId)` = wapenstats incl. bonussen; server en client gebruiken dezelfde functie). DataService bewaart ze (`Attachments`, `WeaponAttachments`) en publiceert ze als JSON-attribute `AttachmentData`; functies `grantAttachment` (vol = meteen ontmantelen), `equipAttachment` (wisselt bij bezet slot), `unequipAttachment` (alleen met ruimte), `scrapAttachment`. De limiet van 30 telt alleen de inventaris (niet wat op wapens zit). Drop: `match/server/BossRewardService` geeft elke speler 1 attachment als een rol `Boss` sterft (kansen per `DifficultyId`, anders `storyDifficulty`) via attribute `MatchAttachment`; `match/client/BossRewardController` toont de kaart rechts, het eindscherm een regel. Werkbank: `lobby/server/WorkbenchService` (prompt op `Workbench.Restored.Bench`) + `lobby/client/WorkbenchController`. Nieuwe wapenstat `recoil` (Grip). In Studio: `Studio.attachments = { "Rare", ... }` geeft test-attachments als je er geen hebt.
- Studio-places: "last lighthouse" is de lobby, "last-lighthouse gimma" de Verdedigen-place. De Studio-MCP kan geen HTTP naar localhost, dus de gebruiker synct met de Rojo-plugin: `rojo serve lobby.project.json --port 34872` en `rojo serve defense.project.json --port 34873` (rojo staat in `~/.aftman/bin`). Controleer dat elke place met de juiste poort verbonden is.
- Fase 7: voortgang per locatie in DataService (`defenseCleared`: 1 Normaal, 2 Hard, 3 Nightmare; regels in `shared/DefenseProgress`). Locatie 1 is altijd open, de volgende na Normaal; Hard na Normaal, Nightmare na Hard. Lobby: prompt "Uitvaren" op `Harbor.Restored.MotorboatHull` (na upgrade Haven) opent het perkament-menu (`lobby/client/LocationMenuController`); `LocationMenuService` controleert de keuze en teleporteert solo via `common/server/TeleportUtil` met teleport-data `{ locationId, difficultyId }`. Verdedigen leest die in `DefenseMatchService` (gecontroleerd tegen de opgeslagen voortgang), slaat een overwinning op en toont ontgrendelingen + "Terug naar eiland". In Studio zet `Studio.defenseCleared` voortgang. Teleport werkt pas als de place-ids in `Config/Places` staan en beide places in dezelfde experience zitten (nu nog verschillende universes).
- Fase 6: wave 7 = Mecha-Kolos + 6 lopers en telt mee voor de max. 3 waves. Baas-rol `match/server/Roles/Boss` (loopt/slaat als de Reus, kiest om de paar seconden een speciale aanval), aanvallen in `match/server/BossAttacks` (Stomp, Laser, RocketRain: eerst tekst via remote `BossAlert` + rode markering, dan de aanval). Waarden in `Config/Bosses.luau`; per locatie `bossId` in DefenseLocations (`BossRole.setBossId`). Zwakke plekken: neon-Parts met attribute `WeakPoint` (Core, LeftVent, RightVent) doen ×2 schade ("Zwakke plek!"). Levensbalk via attributes `BossName`/`BossHealth`/`BossMaxHealth`. Attachments na de baas komen in fase 8.
- Fase 5: `defense/server/WaveService` speelt waves 1-6 (wave 7 met `boss = true` wordt overgeslagen tot fase 6). Wave 1 start pas als iemand op de bel schiet (`Map.WaveBell.Bell`, attribute `ShootTarget` → `CombatService.TargetShot`). Daarna start de volgende wave vanzelf na de pauze, of meteen via de bel; maximaal 3 waves tegelijk (`Config/Waves.maxActiveWaves`). Verloren als de vuurtoren valt (`DefenseMatchService.LighthouseDestroyed`), gewonnen als de laatste wave op is; dan een eindscherm met "Opnieuw spelen" (remote `RestartMatch`). De HUD (`defense/client/DefenseHudController`) leest alles uit ReplicatedStorage-attributes (`MatchState`, `Wave`, `EnemiesLeft`, `PauseEndsAt`, ...). Bel en neon-accenten: `src/world/WaveBell.model.json` en `NeonDecor.model.json`, gegenereerd met `tools/generate_defense_extras.ps1`. In Studio: testpaneel heeft "Wave klaar"; `Studio.wavePause` maakt de pauze korter.
- Fase 4b: de Kruiper klimt de toren op en gaat op de rand van de galerij zitten (vanaf de grond te raken) en dooft het licht via `LighthouseService.knockOut`. De Ontploffer ontploft ook als hij wordt neergeschoten (raakt spelers, vuurtoren en vijanden; zelfontploffing geeft geen coins). Het schild van de Schildrager is een Part "Shield" dat kogels tegenhoudt ("Geblokt"). De Genezer geneest alleen anderen.
- Vijanden (fase 4a): `match/server/EnemyService` (spawnen, max 30, coins voor iedereen + melding links), `EnemyAI` (doel kiezen, lopen, slaan), `EnemyModels` (grijze placeholders; een model in `ServerStorage.EnemyModels.<Rol>` wordt automatisch gebruikt) en één module per rol in `match/server/Roles/`. Vijanden zijn geankerd en worden elke frame door de server verplaatst (geen physics): ook de Vlieger komt altijd bij de deur. `defense/server/DefenseMatchService` zet het doel (vuurtorendeur) en de vuurtoren-HP. In Studio: druk P voor het testpaneel.
- Let op bij testen via execute_luau: `require` geeft daar een losse kopie van een module (zonder Start). Test via de remotes, zoals het testpaneel.
- Test-instellingen voor Studio staan in `src/shared/Config/Studio.luau`. Met `loadout = { "SniperRifle", "Minigun" }` neem je wapens mee zonder ze te kopen.
- Typecheck alle drie places met `bash tools/check.sh <pad naar globalTypes.d.luau>` (rojo + luau-lsp 1.70.1, staat in `~/.local/bin`).
- Het lobby-eiland wordt gegenereerd met `tools/generate_lobby.py`.
- 3D-modellen (Blender, voxelstijl) komen in `assets/models/` met het .blend-bestand in `assets/blender/`.
