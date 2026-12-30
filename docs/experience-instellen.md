# De vier places publiceren en testen

Het spel is één experience, "last lighthouse", met vier places. De ids staan al in `src/shared/Config/Places.luau`.

| Studio-venster | Poort | Publiceren over place | Place-id |
| --- | --- | --- | --- |
| last lighthouse | 34872 | last lighthouse (het eiland) | 138910589005143 |
| last-lighthouse gimma | 34873 | Verdedigen | 121335218863833 |
| last-lighthouse story | 34874 | Story | 126080234990352 |
| last lighthouse schroot | 34875 of 34785 | Schrootexpeditie | 121803059000903 |

## Publiceren

Doe altijd alle vier na elkaar. Vergeet je er een, dan draait daar de oude code en kunnen spelers daar andere opgeslagen gegevens hebben.

1. Controleer dat elk venster met de goede poort verbonden is (Rojo-plugin, **Connect**) en dat er geen potje loopt.
2. **last lighthouse**: kies **File → Publish to Roblox** (Alt+P).
3. **De andere drie** horen bij oude losse experiences. Kies daar **File → Publish to Roblox As...** → experience "last lighthouse" → de place uit de tabel → overschrijven. Kies nooit de place "last lighthouse" zelf, want dan overschrijf je het eiland.
4. Heb je het spel nog open staan? Sluit het en start het opnieuw: oude servers gebruiken nog de oude versie.

## De pagina van het spel (naam, tekst, icoon en plaatjes)

Alles staat in `assets/store/`. De plaatjes komen uit `assets/blender/store_art.py` en `tools/store_text.py`.

1. Ga naar create.roblox.com, kies **Creations** en klik op "last lighthouse".
2. Klik links op **Configurations → Places** en kies de place met het sterretje (het eiland). Alles hieronder staat in het menu van die place.
3. **Basic Settings**: vul de naam en de tekst hieronder in en klik op **Save**.
4. **Icon**: zet het op **Image**, klik op **Change**, kies `icoon.png` en klik op **Save Changes**.
5. **Thumbnails**, tab **Experience Detail Page**: voeg de vijf plaatjes toe, in de volgorde van de nummers.
6. **Thumbnails**, tab **Home Page**: klik op **Edit active thumbnails**, zet er twee tot vijf aan en klik op **Save changes** en **Start**. Roblox zoekt dan zelf uit welk plaatje het beste werkt.

Roblox keurt elk plaatje eerst. Tot die tijd zien andere spelers het nog niet.

Naam: Last Lighthouse

```
Jij bent de laatste vuurtorenwachter. Elke nacht komen er wezens uit het donker. Houd het licht brandend!

🏝️ Herstel je eigen eiland, van ruïne tot gouden vuurtoren
🗼 Verdedig 10 vuurtorens, van een neonstad tot de maan
⛵ Vaar langs 15 eilanden en zoek de overlevenden
🎒 Doorzoek verlaten gebieden op schroot en ontsnap met de boot
👹 Versla grote bazen
🔫 Verzamel 12 wapens en maak ze sterker

Speel alleen of samen met maximaal 4 spelers.
```

Regels van Roblox voor nieuwe plaatjes: geen wapen dat op iemand of op de kijker gericht is, geen bloed, en geen belangrijke tekst onderaan (daar komt soms het aantal spelers overheen).

## Testen

Teleporteren werkt niet in Studio. Speel via de Roblox-website (de experience mag op privé blijven staan; als maker kun je hem dan toch spelen). In het echte spel begin je met 0 coins: `Config/Studio` werkt alleen in Studio.

Alleen:

- [ ] Story: stap in de vissersboot → stage 1 → je ziet "Op weg naar Krabbeneiland" en komt daar aan.
- [ ] Na winst of verlies: "Terug naar eiland" → je staat weer op je eiland, met de verdiende coins.
- [ ] Na winst van stage 1: stage 2 is open.
- [ ] Koop de upgrade Haven → motorboot → Neon-vuurtoren → je komt in Verdedigen aan op de gekozen locatie en moeilijkheid.
- [ ] Zet in de lobby de muziek zachter → in een potje staat de schuif nog zo.
- [ ] Verlaat het spel en kom terug: coins, upgrades en wapens zijn er nog.

Met een vriend of tweede account (die moet de experience kunnen openen):

- [ ] Samen bij de boot staan → jullie komen in hetzelfde potje, zonder anderen.
- [ ] "Terug naar eiland" brengt jullie samen terug.

### Schrootexpeditie (vierde place)

Eerst alle vier de places publiceren (zie boven).

Alleen:

- [ ] Herstel het botenhuis → bij de zeilboot verschijnt "Op expeditie" → kies gebied 1 → je ziet het laadscherm en komt in de Verlaten buitenwijk aan.
- [ ] Doorzoek een paar hopen: je hoort gerommel en een metalen tik, de rugzak loopt op (2-4 per hoop, 5-8 per krat, 9-14 per wrak).
- [ ] Vul de rugzak tot 250: je hoort een zware klap en ziet "Je rugzak is vol".
- [ ] Schiet de vuurpijl af bij de boot: knal, 60 s aftellen, de laatste 10 s tikken, dan een scheepshoorn als de boot er is.
- [ ] Stap in de zone: "Ontsnapt!", je hoort de overwinning, en terug op het eiland staat je Schroot bovenin.
- [ ] Laat je doodmaken: "Gevallen", je houdt de helft.
- [ ] Na ontsnappen uit gebied 1 is gebied 2 open (en na 2 gebied 3).
- [ ] Na ontsnappen op Normaal is Hard open in dat gebied (en na Hard Nightmare): je krijgt meer schroot per hoop en je rugzak is groter.
- [ ] Hoe lang duurde een volle rugzak in gebied 1? Doel is ongeveer 8 minuten; in gebied 2 en 3 10-12.

Met een vriend of tweede account:

- [ ] Samen bij de zeilboot → jullie komen in dezelfde expeditie.
- [ ] Een van jullie valt neer: je hoort hijgen, de ander houdt E bij "Overeind helpen" → je staat weer op (je hoort weer ademhalen).
- [ ] Niemand helpt binnen 30 s → die speler is eruit met de helft.
- [ ] Een van jullie ontsnapt, de ander niet: de ander speelt door en kan de boot opnieuw roepen.
- [ ] Vijanden zijn met twee spelers merkbaar sterker (meer HP).

Gaat er iets mis: druk **F9**, tabblad Log → **Server**, en kopieer de regels met `[TeleportUtil]` of rode tekst.

### Kraaienmarkt (lobby, upgrade 5)

Eerst één keer: importeer `assets/models/lobby/IslandG.fbx` in de lobby-place (dan zet Claude de ids erin). Zonder import zie je grijze blokken en geen kraai; handelen werkt wel.

- [ ] Koop upgrade 5 bij de visser → de vervallen kraam zakt weg en de Kraaienmarkt komt omhoog.
- [ ] De kraai zit op zijn stok, kijkt naar je als je voor de kraam loopt, hupt af en toe en zegt iets (je hoort hem krassen).
- [ ] E bij "Handelen" → menu met al je attachments, ook die op een wapen zitten.
- [ ] Kies er een → drie knoppen met prijzen; met te weinig Schroot zijn ze grijs.
- [ ] Tier, Zeldzaamheid en Allebei: de uitkomst draait (tikken), landt groen of rood, de kraai klappert en zegt iets, Schroot gaat eraf.
- [ ] Een attachment dat op een wapen zit en verandert → het wapen is in een potje ook echt anders.
- [ ] Loop weg van de kraam → het menu sluit.
- [ ] Voelen de prijzen goed? (Een Zeldzaam attachment kost per keer 60 / 180 / 204 Schroot; een volle rugzak in gebied 1 is 250.)

## Tovenaarstoren

Eerst: `IslandH.fbx` importeren in de lobby en de ids aan Claude geven (zonder die import zie je grijze blokken en geen tovenaar).

- [ ] Koop upgrade 6 (Tovenaarstoren) bij de visser: de vervallen toren zakt weg en de nieuwe komt omhoog.
- [ ] De tovenaar staat voor de deur, kijkt je aan en zegt iets als je dichtbij komt.
- [ ] Druk E bij de tovenaar: het menu opent met al je attachments.
- [ ] Kies een attachment en klik Betoveren: de uitkomst draait, landt in een kleur, de tovenaar heft zijn staf met vonken, je hoort een klokkenspel. De Schroot gaat eraf (Zeldzaam 130, Mythisch 340).
- [ ] Een Zeldzaam attachment met een betovering: Betoveren zegt "Geen plek vrij". Leegmaken (52) maakt de plek weer vrij.
- [ ] Een Mythisch attachment heeft twee plekken, een Goddelijk drie (Goddelijk krijg je alleen door te winnen op Nightmare).
- [ ] Zet het betoverde attachment op een wapen in de werkbank: het wapen geeft gekleurde vonkjes, ook in Verdedigen en bij een andere speler.
- [ ] In een potje: vijanden branden (Vuur), krijgen sneeuwvlokjes (IJs), groene belletjes (Gif), een flits met zap-geluid (Bliksem), sterren boven hun hoofd (Verdoven) of een stoomwolk met gesis (Stoom).
- [ ] Met twee spelers: Heilig licht (Licht + Bloeddorst) geneest ook je teamgenoot bij een kill.
- [ ] Werkt het ook in Story en de Schrootexpeditie?
- [ ] Voelen de prijzen goed? Gemiddeld: één bepaalde soort op een Zeldzaam ~1.000 Schroot, een willekeurige III ~2.000, een bepaalde soort III ~12.000 (drie keer niveau I van dezelfde soort op drie attachments telt samen ook als III).

## Drankenhut

Eerst: `IslandK.fbx` importeren in de lobby (zonder die import zie je gekleurde blokken en geen kikker; kopen werkt wel).

- [ ] Koop upgrade 4 (Botenhuis): het plein en de paden worden tegelijk mooi en je loopt sneller.
- [ ] Koop upgrade 8 (Drankenhut): de camera vliegt naar het hutje aan het pad naar de klif.
- [ ] De kikker roert in zijn ketel, kijkt je aan en zegt iets als je dichtbij komt.
- [ ] E bij "Dranken kopen": vijf dranken, drie maten. Na het kopen borrelt de ketel in de kleur van de drank.
- [ ] Koop een andere drank terwijl je er nog een hebt: de knop vraagt eerst "Drank weggooien?".
- [ ] Begin een potje (in Verdedigen: bij de eerste wave): links staat welke drank werkt en hoeveel potjes er nog over zijn.
- [ ] Muntendrank: het eindscherm telt de extra coins mee. Schrootdrank: je brengt anderhalf keer zoveel mee.
- [ ] Met twee spelers: alleen wie de drank dronk merkt er iets van.
- [ ] Voelen de prijzen goed?

## Opdrachten voor Schroot (prikbord)

`IslandI.fbx` is geïmporteerd. Daarna alle vier de places opnieuw publiceren.

- [ ] Vóór het Botenhuis staat er een kapot bord en zegt het "Herstel eerst: Botenhuis". Erna hangt er een nieuw bord met drie opdrachten.
- [ ] Speel een potje: er komt een melding als je verder bent, en een geluid als een opdracht klaar is.
- [ ] Terug op het eiland staat er een gouden "!" boven het bord. Ophalen geeft het Schroot.
- [ ] Wissel een opdracht: de knop verdwijnt daarna tot de volgende dag.
- [ ] Kom de volgende dag terug: drie andere opdrachten, en wat klaar was maar niet opgehaald is uitbetaald.
- [ ] Samen: winnen, waves en bazen tellen voor iedereen; vijanden en schroothopen alleen voor wie het deed.
- [ ] Is de beloning goed? Makkelijk 40, gewoon 80, moeilijk 150 Schroot (een volle rugzak in gebied 1 is 250).
- [ ] Telefoon: is het menu leesbaar en zijn de knoppen groot genoeg?

## Story-stages 1 t/m 15

`StoryMapB.fbx` en `StoryMapC.fbx` zijn geïmporteerd. Daarna lobby en Story opnieuw publiceren.

### Alleen

- [ ] Je leest bij aankomst eerst één zin over het eiland, daarna wat je moet doen.
- [ ] Noteer per stage: hoeveel minuten, hoe vaak dood, en waar je niet wist wat je moest doen. Doel: 5 tot 8 minuten, latere stages iets langer.
- [ ] Doe 2 minuten niets nuttigs → er komt een tip ("Tip: ...").
- [ ] Speel elk zoekspelletje een keer echt: slot (5, 7, 10), hengelen (9), radio (2, 9), code (8). Te makkelijk of te moeilijk?
- [ ] Schiet puin kapot (3, 8, 13): dat moet net zo goed werken als wegtrekken.
- [ ] Stage 5: alle vier de tekens tellen mee en de sleutel verschijnt.
- [ ] Stage 6: de lift brengt je naar beneden, en onderaan gaat na het kamp de uitgang open.
- [ ] Stage 10: is het gevecht in de rioolhal te doen?
- [ ] Stage 15: alle vijf de mensen komen bij de boot en staan daarna op je eigen eiland.
- [ ] Stage-menu bij de vissersboot: je ziet hoe je zoekt, wat je krijgt en de aanwijzing die je al gevonden hebt.

### Samen (2 tot 4 spelers)

- [ ] Iedereen ziet dezelfde opdracht en teller, en leest de zin bij aankomst.
- [ ] Een draagt, de ander schiet: de vijanden gaan vooral op de drager af.
- [ ] De een houdt een schakelaar vast terwijl de ander er ook een doet (9, 12).
- [ ] Een speler gaat dood → de ander kan de stage afmaken. Iedereen dood → verloren.
- [ ] De drager gaat dood → het voorwerp ligt op de grond en is weer op te pakken.
- [ ] Stage 15: allebei kunnen een gevallen overlevende overeind helpen.
- [ ] Na het winnen krijgt iedereen de kist en komen jullie samen terug op het eiland.

### Telefoon

- [ ] De opdracht en de tips zijn leesbaar en staan niet over de knoppen.
- [ ] Oppakken en neerleggen lukt met een vinger.
- [ ] De zoekspelletjes passen op het scherm en reageren op tikken.
- [ ] Loopt het soepel op de grote kaarten (6, 10, 15)?

## Robuxwinkel

De eerste 25 producten staan sinds 30-12-2026 op Roblox en hun nummers staan in `Config/Shop`. In Studio opent het koopvenster van Roblox als testaankoop: dat kost niets.

### Aanmaken op create.roblox.com

De plaatjes staan in de map `assets/products` (512 × 512, een voorbeeld van alle 36 in `assets/previews/products.png`). Alles wat belangrijk is staat binnen de koperen ring, want Roblox kan een plaatje rond afsnijden.

Een prijs of tekst veranderen doe je op create.roblox.com bij Monetisatie; pas de prijs daarna ook aan in `Config/Shop`. Een nieuw product zonder nummer (`robloxId = 0`) toont "Binnenkort".

| Nr | Soort | Naam | Prijs | Tekst | Plaatje |
| --- | --- | --- | --- | --- | --- |
| 1 | Pass | Grote kist | 99 | Bewaar 60 attachments in plaats van 30. | `MoreSpace.png` |
| 2 | Pass | VIP | 199 | Een gouden naam boven je hoofd, de titel Erewachter en de skin Erewacht. | `Vip.png` |
| 3 | Developer Product | Opstaan | 25 | Story: sta een keer weer op waar je viel, met al je HP. | `StandUp.png` |
| 4 | Developer Product | Vuurtoren herstellen | 35 | Verdedigen: de vuurtoren krijgt de helft van zijn HP terug. | `RepairLighthouse.png` |
| 5 | Developer Product | Pakket Strandjutter | 79 | Kleine SMG E met een Ongewoon magazijn E. | `PackBeach.png` |
| 6 | Developer Product | Pakket Visser | 99 | Pompgeweer D met een Ongewone loop D. | `PackFisher.png` |
| 7 | Developer Product | Pakket Matroos | 149 | Stormgeweer C met een Zeldzame voorgreep C en de skin Matroos. | `PackSailor.png` |
| 8 | Developer Product | Pakket Schipper | 199 | Gevechtsgeweer B met een Zeldzame achtergreep B en de skin Schipper. | `PackSkipper.png` |
| 9 | Developer Product | Pakket Stuurman | 249 | Legergeweer A met een Epische loop A en de skin Stuurman. | `PackHelmsman.png` |
| 10 | Developer Product | Pakket Kapitein | 299 | Sluipschuttergeweer S met een Epische achtergreep S en de skin Kapitein. | `PackCaptain.png` |
| 11 | Developer Product | Pakket Wachter | 399 | Lichte mitrailleur met een Legendarisch magazijn, de skin Wachter en huisdier Nachtuil. | `PackKeeper.png` |
| 12 | Developer Product | Pakket Legende | 499 | Minigun SSS met een Mythische loop SSS, de skin Legende en huisdier Gouden draakje. | `PackLegend.png` |
| 13 | Developer Product | Skin Zeeman | 99 | Voor al je wapens. | `SkinNavy.png` |
| 14 | Developer Product | Skin Bos | 99 | Voor al je wapens. | `SkinForest.png` |
| 15 | Developer Product | Skin IJs | 149 | Voor al je wapens. | `SkinIce.png` |
| 16 | Developer Product | Skin Spook | 149 | Voor al je wapens. | `SkinGhost.png` |
| 17 | Developer Product | Skin Lava | 199 | Voor al je wapens. | `SkinLava.png` |
| 18 | Developer Product | Skin Goud | 199 | Voor al je wapens. | `SkinGold.png` |
| 19 | Developer Product | Eigen lichtbundel | 79 | Kies een kleur voor de lichtbundel in Verdedigen. | `Beam.png` |
| 20 | Developer Product | Huisdier Krab Karel | 149 | Gaat overal met je mee. Alleen voor de sier. | `PetCrab.png` |
| 21 | Developer Product | Huisdier Meeuw Mies | 199 | Gaat overal met je mee. Alleen voor de sier. | `PetSeagull.png` |
| 22 | Developer Product | Huisdier Kleine kraken | 249 | Gaat overal met je mee. Alleen voor de sier. | `PetKraken.png` |
| 23 | Developer Product | Bedankje | 50 | De titel Beschermer en je naam op het bedankbord. | `Thanks50.png` |
| 24 | Developer Product | Groot bedankje | 200 | De titel Beschermer en je naam hoger op het bedankbord. | `Thanks200.png` |
| 25 | Developer Product | Reuzenbedankje | 500 | De titel Beschermer en je naam bovenaan bij de grootste steun. | `Thanks500.png` |

### Nieuwe producten: coins, Schroot en grote dranken

Maak deze elf aan als **Developer Product** en geef daarna de nummers door; tot dan staat er "Binnenkort".

| Nr | Naam | Prijs | Tekst | Plaatje | Nummer |
| --- | --- | --- | --- | --- | --- |
| 26 | Handvol coins | 49 | Coins van 3 gewonnen potjes. Het aantal zie je in de winkel en groeit met je mee. | `CoinsHandful.png` | 3756568456 |
| 27 | Zak coins | 99 | Coins van 8 gewonnen potjes. Het aantal zie je in de winkel en groeit met je mee. | `CoinsBag.png` | 3756568912 |
| 28 | Kist coins | 199 | Coins van 20 gewonnen potjes. Het aantal zie je in de winkel en groeit met je mee. | `CoinsChest.png` | 3756569152 |
| 29 | Bakje Schroot | 49 | 150 Schroot. | `ScrapTray.png` | 3756569483 |
| 30 | Krat Schroot | 99 | 400 Schroot. | `ScrapCrate.png` | 3756569792 |
| 31 | Lading Schroot | 199 | 1.000 Schroot. | `ScrapLoad.png` | 3756570049 |
| 32 | Grote Krachtdrank | 59 | 20% meer schade, 6 potjes lang. | `PotionStrength.png` | 3756570934 |
| 33 | Grote Levensdrank | 59 | 25% meer HP, 6 potjes lang. | `PotionHealth.png` | 3756571113 |
| 34 | Grote Muntendrank | 59 | 50% meer coins, 6 potjes lang. | `PotionCoins.png` | 3756571289 |
| 35 | Grote Schrootdrank | 59 | 50% meer Schroot, 6 potjes lang. | `PotionScrap.png` | 3756571421 |
| 36 | Grote Geluksdrank | 59 | Betere kansen op attachments en kisten, 6 potjes lang. Alle kansen staan in de winkel onder Details. | `PotionLuck.png` | 3756571554 |

Volgorde, want coins, Schroot en de Geluksdrank zijn voor Roblox "betaalde kans" (paid random items):

1. Publiceer eerst alle vier de places met de knoppen Details erin.
2. Vul op create.roblox.com de vragenlijst van het spel (Publish settings, Content ratings; heette eerst Maturity & Compliance) opnieuw in en antwoord dat er betaalde kansitems in zitten.
3. Maak de producten aan, geef de nummers door en publiceer nog een keer.

Het spel vraagt per speler aan Roblox of betaalde kans mag. Mag het niet (zoals bij jouw account), dan ziet die speler alleen de vier andere dranken.

### Testen na het invullen en publiceren (alle vier de places tegelijk)

- [ ] Voorraad: op jouw account staan alleen vier dranken. Vraag iemand bij wie het wel mag of hij coins, Schroot en de Geluksdrank ziet.
- [ ] Smederij, Kraaienmarkt, Tovenaarstoren en Drankenhut (Geluksdrank): de knop Details toont alle kansen.
- [ ] Met een Geluksdrank zijn de kansen in het locatiemenu hoger en toont het stage-menu een betere kist.
- [ ] Winkel [B] toont de echte prijzen; kopen opent het venster van Roblox. In het echte spel betaal je echt.
- [ ] Koop Opstaan op het eiland, ga weg en kom terug: "Je hebt er nog 1" staat er nog.
- [ ] Koop een pakket of skin, ga weg en kom terug: hij is nog van jou en niet opnieuw te koop.
- [ ] Samen in Verdedigen: de bundel krijgt de kleur van de lichtwachter, en je ziet de skin op het wapen van de ander.
- [ ] Val in Story: het scherm vraagt of je wilt opstaan, en de bewaarde wordt eerst gebruikt.
- [ ] Zakt de vuurtoren onder 50%, dan verschijnt "Toren herstellen [H]".
- [ ] Is de muis vrij in het venster van Roblox als je in een potje koopt?
- [ ] Je huisdier loopt met je mee op het eiland en in alle drie de soorten potjes, en een ander ziet hem ook.
- [ ] Koop een Bedankje: je naam staat binnen een paar minuten op het bord bij de winkelboot.
- [ ] Begin een potje met een beter wapen in vak 1: je hebt dat meteen in je hand.
- [ ] Samen: de een valt, de ander leeft nog: er loopt geen klok. Allebei gevallen: 15 seconden.

## Controller en PlayStation

Knoppen (PlayStation, tussen haakjes Xbox): linkerstick lopen, rechterstick kijken, kruisje (A) springen,
R2 schieten, L2 richten, vierkant (X) gebruiken en herladen, driehoek (Y) ander wapen, rondje (B) menu
sluiten, neerleggen of het licht loslaten. Pijltjes: links opties; op het eiland omhoog titels en rechts
de winkel; in Verdedigen omhoog licht aan/uit, rechts toren herstellen en omlaag stoppen (Eindeloos).

- [ ] De naam van de knop op het scherm klopt (vierkant, R2 en zo) en er staat nergens nog een toets.
- [ ] Eiland: een menu openen, met de stick de cursor bewegen, iets kiezen, een lijst scrollen, sluiten.
- [ ] Draait de camera prettig, ook bij richten en met de Sluipschutter?
- [ ] Verdedigen: een level spelen, wapen wisselen, lichtwachter worden en weer loslaten.
- [ ] Story: kast openen, slot, radio, kluis, iets dragen en neerleggen.
- [ ] Zijn de teksten op de tv groot genoeg en valt er niets buiten beeld?

## Openingsfilm

- De eerste keer dat je het eiland opkomt zie je de film (na de import van `IslandN.fbx`); kom daarna opnieuw binnen: hij mag niet nog een keer komen.
- Klik twee keer om over te slaan. Kijk of je knoppen terug zijn en of je kunt lopen.
- Opties, "Openingsfilm bekijken": daarna sta je weer waar je stond.

## Testlijst per platform

Eerst alle vier de places publiceren. Een apparaat werkt pas als het in de instellingen van de experience bij de apparaten aan staat. In het Roblox-menu kun je bij de instellingen de prestatiecijfers aanzetten; dan zie je de beelden per seconde (fps).

### Elk apparaat (ongeveer 10 minuten)

- [ ] Het spel laadt en je komt op het eiland zonder zwarte of grijze gebouwen.
- [ ] Een level van Verdedigen, een stage van Story en een expeditie van een paar minuten spelen: valt het spel ergens uit?
- [ ] Loopt het soepel op het drukste moment (veel vijanden, een baas)?
- [ ] Opties (M, of de knop): kies Licht en daarna Mooi. Je ziet de schaduwen verdwijnen en terugkomen.
- [ ] Verlaat het spel en kom terug: je keuze staat er nog. Op een ander soort apparaat kies je apart.

### Telefoon

- [ ] Lopen, draaien en schieten tegelijk, met twee duimen.
- [ ] Richten, herladen, wapen wisselen en de knop Auto (schiet vanzelf).
- [ ] Alle knoppen zijn te raken en zitten niet onder je duim of achter de camera van je telefoon.
- [ ] Menu's: met je vinger op en neer schuiven, een attachment kiezen bij de kraai, een upgrade kopen.
- [ ] Op een oude telefoon: laat Opties op Automatisch staan. Hapert het, dan staat er na ongeveer een halve minuut "Nu: licht".
- [ ] Wordt de telefoon erg heet, of sluit het spel vanzelf na een kwartier?

### Tablet

- [ ] Hetzelfde als op de telefoon; menu's zijn in hun geheel te zien.
- [ ] Bij de knoppen kun je met je duimen als je de tablet vasthoudt.

### Pc en laptop

- [ ] Alles met muis en toetsenbord; Opties met M.
- [ ] Een oude laptop: wordt het vanzelf licht, en loopt het dan beter?
- [ ] Laat het spel een minuut op de achtergrond staan: het mag daarna niet op licht staan.

### PlayStation en Xbox

- [ ] De lijst onder "Controller en PlayStation" hierboven.
- [ ] Opties met pijltje links: Beeld kiezen met de cursor.

## Veilig houden

Laat in de experience-instellingen **Enable Studio Access to API Services** uit. Staat die aan, dan schrijft Studio de testinstellingen (75.000 coins) in je echte opgeslagen gegevens.

### Uitleg voor nieuwe spelers

Test dit met een account dat het spel nog nooit gespeeld heeft.

- [ ] Je krijgt bovenin "Eerste stappen 1 van 5" en lichtjes naar de spookvisser.
- [ ] Na stage 1 en terug op het eiland gaat de uitleg verder met de haven.
- [ ] In je eerste potje Verdedigen verschijnen tips op een geel briefje, in het tweede potje niet meer.
- [ ] Na je eerste kist verdwijnt de uitleg en komt hij niet meer terug.
- [ ] Telefoon: twee keer op Overslaan tikken stopt de uitleg.
- [ ] Het geluksrad is dicht tot je alle vijf de stappen gedaan hebt (de laatste is je eerste kist openen). Draai je na Overslaan aan het rad, dan komt de uitleg terug.

### Geluksrad (lobby, naast de laan naar het plein)

- [ ] Er zweeft een geel "!" boven het rad en het draait langzaam. Druk op E: het menu opent met het rad, de kansen en de dagen op rij.
- [ ] Klik op Gratis draaien: het rad stopt bij de prijs die eronder staat, en pas dan veranderen je coins of Schroot.
- [ ] Daarna staat er "Morgen weer" en is het "!" weg. Kom de volgende dag terug (na 01:00 of 02:00 Nederlandse tijd): dag 2 is aan de beurt.
- [ ] Sla een dag over: je gaat één dag terug, niet naar het begin.
- [ ] Dag 7 geeft een extra draai.
- [ ] De coins op het rad worden hoger als je een volgend level of een volgende stage haalt.
- [ ] Verlaat het spel en kom terug: je kunt niet nog een keer draaien.

### Titels (knop linksonder op het eiland, of T)

- [ ] Je krijgt kort na het laden een melding over de titels die je al verdiend had, met 50 Schroot per titel. De volgende keer komt die melding niet nog een keer.
- [ ] Kies een andere titel met Dragen en zet hem uit met Afdoen. Verlaat het spel en kom terug: je keuze is bewaard.
- [ ] Met twee spelers: de ander ziet je naam en titel boven je hoofd, op het eiland en in een potje. Zelf zie je hem niet.
- [ ] Verdien er een in een potje (bijvoorbeeld stage 1 van Story): de melding komt meteen.

### Levels in Verdedigen

- [ ] Had je een locatie al gehaald? Dan zijn daar alle 7 levels groen op die moeilijkheid.
- [ ] Een nieuwe locatie begint bij level 1; level 2 is grijs tot je level 1 wint.
- [ ] Na een gewonnen level staat er een groene knop voor het volgende level. Die start meteen, zonder terug te varen.
- [ ] Na level 7 op Normaal gaan Hard en de volgende locatie open.
- [ ] Met twee spelers: heeft een van de twee het level nog niet open, dan kunnen jullie er niet samen heen.
- [ ] Aanvoerders: heeft elk level (1-4 en 6) een andere? Kun je de rode baan van level 2 ontwijken en breekt het schild van level 4?
- [ ] Level 5: snap je de regel van de baas zonder uitleg? Neon = drie kristallen kapotschieten, Vulkaan = breekt in tweeën, Onderwater = rode cirkel ontwijken, Woestijn = de echte van drie vinden.
- [ ] Level 5 met twee spelers: tellen schoten van jullie allebei op de bronnen?
- [ ] Level 7: op de helft van zijn HP wordt de baas rood en gebeurt er iets met de locatie. Is het spannend, maar nog te doen?
- [ ] Druk na een verloren level 7 op Opnieuw spelen: zijn licht en lantaarns weer normaal?
- [ ] Eigen aanval van de grote baas (level 7, tweede aanval): snap je uit de tekst wat je moet doen, en is het op tijd te ontwijken?
- [ ] Eigen aanval van de bazen van Story (5 donker, 10 slijm, 15 staart) en de expeditie (dynamiet, stopfluit, besmetting): duidelijk en op tijd te ontwijken? Ook met twee spelers.
- [ ] Onderwater met twee spelers: kan je vriend jou uit de tentakel schieten?
- [ ] Spook met twee spelers: heeft ieder zijn eigen licht, of samen een als jullie dicht bij elkaar staan?

### Eindeloos (Verdedigen)

- [ ] Win level 7 van een locatie op Hard: het eindscherm zegt "Eindeloos ontgrendeld!" en in het menu bij de motorboot is de vierde knop open.
- [ ] Na wave 5 gaat het door met wave 6 en komt de baas terug op wave 10.
- [ ] Druk in een pauze twee keer op X (of op Stoppen): je ziet hoe ver je kwam, met stempel RECORD als het je beste is.
- [ ] Met twee spelers: het potje stopt pas als jullie allebei op Stoppen drukken.
- [ ] Terug op het eiland staat je record in het menu en na een paar minuten op het rechterbord achterin de Trofeeënhal (ranglijsten werken niet in Studio).

### Moeilijkheid in Story

- [ ] Na Normaal gaat Hard open op die stage, na Hard Nightmare. De andere stages blijven zoals ze waren.
- [ ] Linksboven in het potje staat de gekozen moeilijkheid.
- [ ] De kist die je krijgt heet bijvoorbeeld "Kist 1 Hard" en ligt bij de smid onder het kaartje Hard, met zijn eigen kansen.
- [ ] Met twee spelers: heeft een van de twee Hard nog niet open, dan kunnen jullie er niet samen heen.

### Badges aanmaken (één keer)

Een badge maak je op create.roblox.com: kies het spel "last lighthouse", dan Engagement en Badges, en Create Badge. Neem de naam en de tekst uit de tabel en het plaatje uit `assets/badges/`. Kijk voor je op maken klikt of het gratis is: Roblox laat je maar een paar gratis badges per dag maken, de rest kan een andere dag. Geef daarna van elke badge het nummer door (het staat in het adres van de pagina van de badge). Dat komt in `id` in `Config/Titles.badges`; tot dan slaat het spel die badge over. Wie hem al verdiend had, krijgt hem de volgende keer dat hij speelt.

| Plaatje | Naam | Tekst |
|---|---|---|
| `01_welkom.png` | Welkom op het eiland | Je hebt voor het eerst voet op je eiland gezet. |
| `02_eerste_tocht.png` | De eerste tocht | Je hebt stage 1 van Story gehaald. |
| `03_eerste_vuurtoren.png` | Het licht brandt nog | Je hebt je eerste vuurtoren verdedigd. |
| `04_eerste_baas.png` | Eerste baas | Je hebt je eerste baas verslagen. |
| `05_ontsnapt.png` | Net op tijd | Je bent voor het eerst ontsnapt met Schroot. |
| `06_zeven_dagen.png` | Zeven dagen op rij | Je hebt 7 dagen op rij aan het geluksrad gedraaid. |
| `07_redder.png` | Redder | Je hebt alle vijf de overlevenden thuisgebracht. |
| `08_vuurtorenheld.png` | Vuurtorenheld | Je hebt alle tien de vuurtorens verdedigd. |
| `09_bazenjager.png` | Bazenjager | Je hebt alle 13 bazen van de Trofeeënhal verslagen. |
| `10_laatste_wachter.png` | Laatste Wachter | Je hebt het hele eiland hersteld. |

- [ ] Na het invullen en publiceren: kom op het eiland, je krijgt "Welkom op het eiland" (badges werken niet in Studio).

## Antwoorden voor de Contentclassificatie (IARC-vragen)

Gelden voor de versie zonder sigaar en rum, dus publiceer die eerst. Verandert het spel, vul de lijst dan opnieuw in.

- Geweld: ja. Tegen mensen en niet-mensen, fantasiewereld, geanimeerd, onrealistische reacties, vaak en van dichtbij. Geen bloed.
- Angst: ja.
- Seksualiteit, gokthema's, taal, verslavende middelen, grove humor: nee.
- Digitale aankopen: ja, ook willekeurige items. Geld, crypto of NFT's: nee.
- Berichten tussen spelers: ja (de chat van Roblox). Blokkeren, rapporteren en chatmoderatie: ja.
- Locatie delen, nazisymbolen, Korea, terrorisme, realistische misdrijven: nee.
