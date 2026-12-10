# Overdracht naar de lokale sessie

Plak alles onder de streep in een nieuwe, **lokale** Claude Code-sessie in de map `last-lighthouse`.

---

Je helpt me met mijn Roblox-spel **Last Lighthouse** (Rojo-project, Luau). Een eerdere sessie in de cloud heeft fase 0, 1 en 2 gebouwd; jij gaat verder. Deze sessie draait op mijn eigen computer, zodat je de **Blender-MCP** en de **Roblox_Studio-MCP** kunt gebruiken.

## Eerst lezen
1. `CLAUDE.md`: werkwijze, techniek en de "Stand van zaken".
2. `docs/spelplan.md`: het hele ontwerp, met in §12 de fasetabel (0–14).
3. `docs/referenties/`: de stijlvoorbeelden (voxel, nacht, HUD).
4. `git log --oneline -15`: wat er al gedaan is.

## Hoe ik wil werken
- Communiceer in het **Nederlands**; code, namen en comments in het Engels.
- Stel **elke vraag als meerkeuzevraag** (AskUserQuestion), zodat ik alleen hoef aan te vinken.
- Werk **één fase tegelijk**: eerst een kort plan, dan wachten op mijn akkoord, dan bouwen.
- Geef na elke fase in 3–5 regels aan hoe ik het in Studio test, en werk "Stand van zaken" in `CLAUDE.md` bij.
- Commit en push na elke fase naar `main`.
- Figma mag je altijd gebruiken, zonder toestemming te vragen.

## Hoe het project in elkaar zit
- Drie places, elk met een eigen Rojo-project: `lobby.project.json`, `defense.project.json` en `story.project.json`.
- `src/shared` → ReplicatedStorage.Shared in elke place: Config, Remotes, GameState, UiKit, MenuStack, Bootstrap en ThemeLighting.
- `src/common/server` → `Server.Common` (DataService met ProfileStore, store `PlayerData_v2`).
- `src/common/client` → `Client.Common` (CoinsController, ToastController).
- `src/match/server` en `src/match/client` → `Server.Match` en `Client.Match` in Verdedigen en Story: CombatService, PlayerService, WeaponController, ViewmodelController.
- `src/lobby`, `src/defense` en `src/story`: de code per place. Het lobby-eiland komt uit `tools/generate_lobby.py`.
- `shared/Bootstrap` start alle `*Service`- en `*Controller`-modules, ook in de submappen Common en Match.
- De server van elke place zet `ReplicatedStorage`-attribuut `PlaceKind` (Lobby, Defense of Story).
- Studio-testinstellingen staan in `src/shared/Config/Studio.luau` (coins, gekochte upgrades, gehaalde story stages, locatie en start-wave). Ze werken alleen in Studio.
- Controleer na elke wijziging dat alle drie de projecten bouwen (`rojo build <project> -o <bestand>.rbxl`) en geen typefouten geven: maak per project een sourcemap met `rojo sourcemap` en draai `luau-lsp analyze` met die sourcemap en de Roblox-definities over de mappen van die place.
- Als de Roblox_Studio-MCP werkt, test dan zelf in Studio (Output lezen, spelen) voordat je mij vraagt te testen.

## Wat al werkt (getest door mij)
- **Fase 0**: opgeruimd, drie places, nieuwe opslag, alle Config-bestanden met de waarden uit het spelplan.
- **Fase 1**: lobby-eiland met 15 upgrade-borden (in volgorde koopbaar). Elke speler ziet zijn eigen herstelde eiland, met een herstel-effect, een coins-teller en een nachtsfeer uit `Config/Themes`.
- **Fase 2**: first-person viewmodel (pistool, sway, bob, terugslag, mondingsflits, herladen), richten met de rechtermuisknop (FOV 70 → 50), een HUD met HP-balk en wapenkaart, schadegetallen en een oefenpop in de Verdedigen-place.

## Kleine open punten
- De mist in de lobby is nog zwak. Dat kan later (fase 14) met `Config/Themes.luau`.
- "Lighting.Technology" bestaat niet meer in mijn Studio-versie, dus negeer die.
- De oude vliegende vijand (Spookmeeuw) kwam nooit bij de deur aan. Bouw de Vlieger in fase 4a opnieuw en test hem goed.

## Stap 1: Blender testen
Blender staat open met "Connected on localhost:9876". Maak als test een rode kubus in Blender.

## Stap 2: de Verdronkene maken in Blender
Als de test werkt, maak dan deze vijand:

Maak in Blender (via de Blender-MCP) een nieuwe vijand voor Last Lighthouse: de "Verdronkene", een zombie die uit zeewater bestaat. Houd je strikt aan de voxelstijl van de afbeeldingen in docs/referenties/ (bekijk die eerst).

STIJL
- Volledig opgebouwd uit kubusjes (voxels) van 0,125 eenheid. Hoekig en blokkerig, geen ronde vormen of smooth shading.
- Proporties zoals de zombies in de referenties: groot blokkerig hoofd, rechthoekige romp, armen die iets naar voren hangen, korte benen. Totale hoogte 5,5 eenheden (1 eenheid = 1 Roblox-stud).
- Uitstraling: half mens, half water. Het lichaam is van turquoise/cyaan water dat naar beneden toe donkerder blauw wordt, met witte schuimblokjes op de schouders, het hoofd en de handen.
- Gloeiende ogen: twee felle cyaan of gele blokjes, net als de gloeiende ogen in de referenties.
- Restjes van een zeemanspak: een gescheurd blauw-wit gestreept shirt, een verschoten zeemanspet en een kapotte riem.
- Details: groene zeewierslierten aan de armen en het hoofd, een paar zeepokken (grijs-witte blokjes) op de schouder, en druppels (losse blokjes) die van handen en kin hangen.
- Kleuren: maximaal 12 kleuren in totaal, verzadigd maar donker genoeg voor een nachtscène.

TECHNISCH (voor Roblox)
- Splits het model in aparte objecten met precies deze namen: Head, Torso, LeftArm, RightArm, LeftLeg, RightLeg, Eyes, Drips. Zet het draaipunt (origin) van elk lichaamsdeel op het gewricht (schouder, heup, nek), zodat ik het later kan animeren.
- Eyes en Drips zijn aparte objecten, zodat ik ze in Roblox op Neon en half doorzichtig kan zetten.
- Kleuren via één kleine palettetextuur (PNG van 16x16 pixels): maak een UV-map waarbij elk vlak op de pixel van zijn kleur valt. Geen losse materialen per kubus.
- Voeg aangrenzende vlakken van dezelfde kleur samen (greedy meshing) en verwijder alle binnenvlakken. Maximaal 4.000 driehoeken per object.
- Pas alle transforms toe (Apply All Transforms) en zet het model met de voeten op Z=0, met de voorkant naar -Y.

WERKWIJZE
1. Controleer eerst of de Blender-koppeling werkt en begin met een lege scène.
2. Bouw het model met Python-code (stap voor stap: romp, hoofd, armen, benen, daarna details).
3. Maak viewport-screenshots van voren, van opzij en schuin van boven (3/4), met een donkerblauwe achtergrond zoals in de referenties.
4. Vergelijk ze met docs/referenties/ en verbeter het model maximaal 3 keer. Vertel per ronde wat je hebt aangepast.
5. Exporteer naar assets/models/enemies/Verdronkene.fbx (met de palettetextuur ernaast) en sla het .blend-bestand op in assets/blender/Verdronkene.blend.
6. Geef me tot slot de stappen om het model in Roblox Studio te importeren en Eyes/Drips op Neon te zetten.

Commit en push de bestanden in `assets/` daarna.

## Stap 3: verder met fase 3 (wapenwinkel en alle wapens)
Maak eerst een kort plan en wacht op mijn akkoord. Dit had de vorige sessie in gedachten:
- **Lobby**: een `WeaponShopService` en een `ShopController`.
  - De winkel opent pas na upgrade 3 (WeaponShop), bij het wapenrek van die upgrade (ProximityPrompt).
  - Een wapen is pas te koop als `StoryStageCleared >= unlockStage` (`Config/Weapons`).
  - De server controleert alles: eigendom, prijs en ontgrendeling (`DataService.addWeapon` en `trySpendCoins`).
  - Het menu is een perkament- of donker paneel in de stijl van `Config/UiTheme` (met MenuStack), met naam, prijs, stats en de status "Te koop na stage X" of "In bezit".
  - Je kiest er ook welk wapen je meeneemt (`Loadout[1]`, en een tweede slot na upgrade 11 Arsenal). Daarvoor zijn nieuwe remotes nodig, zoals BuyWeapon en SetLoadout.
- **Match**: alle 10 wapens werkend in `CombatService` en `WeaponController`:
  - hagel (Jachtgeweer);
  - doorboren (Harpoen, Sluipschutter en Vuurtorenstraal);
  - explosie en brandschade over tijd (Signaalwerper);
  - opwarmen (Minigun, `spinUpTime`);
  - vertragen (Vuurtorenstraal: `slowMultiplier`/`slowDuration`; zet `BaseWalkSpeed` en de vertraging netjes samen met de lichtbundel);
  - een sluipschutter-scope: het viewmodel verbergen, een scope-overlay en FOV 20 (`weapon.scope`/`aimFov`).
- Per wapen een **placeholder-vorm** in `Config/Viewmodel.shapes` (een paar blokken en de plek van de loop), en die vorm ook voor het wapen in de hand (`PlayerService`).
- Wisselen tussen twee wapens (toets 1/2) in een potje als upgrade 11 gekocht is.
- **Studio-test**: met `Config/Studio.luau` (`coins`, `upgradesBought = 3`, `storyStageCleared = 15`) kun je alles kopen. De wapens test je in de Verdedigen-place op de oefenpop.

Daarna volgen de fases uit §12 van `docs/spelplan.md`: 4a/4b vijanden, 5 Verdedigen locatie 1, 6 de boss Mecha-Kolos, 7 moeilijkheden en locatiekeuze, 8 attachments en de werkbank, 9 story stage 1, 10 party en teleporteren, 11 alle upgrade-effecten, 12 story 2–15, 13 locaties 2–10, 14 UI en balans.
