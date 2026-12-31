# Last Lighthouse – Spelplan

> Dit ontwerp vervangt het oude plan (dag/nacht op één kust, doubloons, olie, wrakkenwerf, relikwieën). Alleen de **lichtbundel** blijft zoals hij was.
> Alle getallen zijn startwaarden en staan in `src/shared/Config/`, zodat ze later bij te stellen zijn.

---

## 1. Het idee

Je bent de laatste vuurtorenwachter. Je eiland is oud en overgroeid en de vuurtoren is kapot. Je verdient coins door zombies en andere wezens te verslaan en gebruikt die om je eiland en de vuurtoren te herstellen. Ondertussen zoek je in de story mode naar overlevenden.

| Onderdeel | Wat |
| --- | --- |
| **Lobby** | Je eigen eiland met de laatste vuurtoren: je base. Hier koop je upgrades en wapens en zet je attachments op. |
| **Story mode** | 15 stages: je vaart naar eilanden en zoekt naar bevolking. |
| **Verdedigen** | Losse potjes: je beschermt een andere vuurtoren tegen 5 waves per level. 10 locaties met elk 7 levels. |

Solo of co-op met maximaal 4 spelers.

---

## 2. Stijl, sfeer en camera

Screenshots in `docs/referenties/` zijn een **stijlvoorbeeld** voor sfeer, bouwstijl en camera. We maken eigen ontwerpen: geen modellen, logo's, namen of UI één-op-één kopiëren.

| Bestand | Laat zien |
| --- | --- |
| `locatiekeuze.webp` | Perkamentpanelen, boss in het midden, drops rechts, ruiten voor de levels, party-slots, moeilijkheid en Start |
| `hud-water.webp`, `hud-strand.webp` | HUD: wave-ruit bovenin, HP vuurtoren links, vijanden rechts, HP-balk en wapenkaart rechtsonder, groot wapen in beeld |
| `boss-zwakke-plek.webp` | Enorme boss met gloeiende zwakke plek en melding "schiet nu", kill-melding links |
| `haven-sfeer.png` | Nachtelijke haven: turquoise water, gele en turquoise lantaarns, wrakken |

Ook gedeeld (nog niet als bestand in de map): een boss met een ketting en de waarschuwing "Pas op voor de ketting", en blokkerige zombies met petjes, gescheurde kleding en gloeiende gele ogen.

### Bouwstijl: voxel

- Alles (wezens, wapens, gebouwen, rotsen, schepen) is opgebouwd uit **kleine blokjes**: hoekig en gedetailleerd.
- Wezens zijn blokkerige figuren met grote hoofden: bleekgroene huid, **gloeiende gele ogen**, gescheurde kleding, petten, schedels. Elke rol heeft een eigen silhouet (een reus is 3–4× zo groot, een vlieger heeft vleugels).
- Bosses zijn **enorm** (5–10× een speler), met **gloeiende zwakke plekken** (Neon) waar je op moet schieten, en een eigen aanval met een korte tekst in beeld.
- De echte modellen maak jij in Blockbench of MagicaVoxel (import als MeshParts). Tot die tijd bouwt de code **grijze placeholders** van een paar Parts met de juiste grootte, in een vaste map en met een duidelijke naam, zodat ze later één-op-één te vervangen zijn. Geen honderden losse Parts per wezen.

### Sfeer en licht

- Vooral **'s nachts**: donkerblauwe/paarse lucht, mist, gloeiend turquoise water.
- Lantaarns met warm geel of fel turquoise licht (PointLights), met Bloom.
- Lighting: Technology `Future`, nachttijd, `Atmosphere` met lichte mist, `ColorCorrection` iets koel en verzadigd, `Bloom` voor gloed.
- Per locatie een eigen kleurstemming in `Config/Themes.luau` (vulkaan rood-oranje, maan grijs-blauw, neon paars-roze, enz.).

### Camera en wapen (first-person)

- Altijd **first-person**. Het wapen staat **groot rechtsonder** (viewmodel vast aan de camera) met blokkerige armen. In het midden een klein wit kruisje.
- Het viewmodel beweegt mee: sway bij draaien, bob bij lopen, terugslag en mondingsvuur bij schieten, herlaad-animatie.
- **Richten** (rechtermuisknop): wapen naar het midden, FOV 70 → 50. **Sluipschuttergeweer**: wapen verdwijnt, scope-overlay, FOV 20. Loslaten = terug.
- Het viewmodel bestaat alleen op de client; andere spelers zien het normale wapen in de hand van je personage.

### UI-stijl

- Donkere panelen met **gouden randen**, fantasy/serif-lettertype: **Grenze Gotisch** voor koppen, **Fondamento** voor tekst (beide in Roblox beschikbaar).
- **HUD in een gevecht:** bovenin het midden een ruit met het wavenummer, links de HP van de vuurtoren in %, rechts het aantal vijanden (of de levensbalk van de boss). Rechtsonder je HP-balk en een **wapenkaart** (naam, zeldzaamheid als kleurverloop, kogels zoals 19/19). Coins rechtsonder.
- **Locatiekeuze:** perkamentpanelen. Links de details van het level, midden de boss, rechts de mogelijke drops, onderin een rij ruiten voor de levels, de party-slots en knoppen Normaal/Hard/Nightmare en Start.
- Een melding links bij een kill-beloning of drop (bijv. "+3, Gewoon").

---

## 3. Coins (de enige valuta)

- Coins krijg je **alleen door kills**, niet voor het halen van een level.
- Hoe groter en sterker het wezen, hoe meer coins (zie §7).
- Hoe hoger de moeilijkheid, hoe meer coins per kill.
- Verlies je een potje, dan houd je wat je al verdiend hebt.
- In co-op krijgt **iedereen in de groep** de coins van elke kill (geen kill-stealing).
- Coins groeien mee: van een paar honderd per potje op locatie 1 tot ruim een miljoen op locatie 10 (`DefenseLocations.coinsPerLocation`, `Power.coins`). Ook de coins van ontmantelen en van de schat groeien mee met de verste plek die je op Normaal gehaald hebt, en het geluksrad geeft een half, een heel of twee gewonnen potjes van die plek (`shared/CoinUtil`).

---

## 4. De lobby: het eiland

Een eiland met in het midden de laatste vuurtoren. Aan het begin is alles oud, kapot en overgroeid (klimop, gaten in muren, kapotte steigers, omgevallen hekken, mos). Je herstelt het met **14 upgrades**.

**Hoe het werkt:**
- Bij elke plek staat een bouwbord met naam, prijs en een ProximityPrompt "Herstellen".
- Elke upgrade heeft twee modellen: **Kapot** en **Hersteld**. Na aankoop volgt een kort herstel-effect (stof, vonken, geluid) en wordt het herstelde model zichtbaar.
- De lobby is een gedeelde server, maar **elke speler ziet zijn eigen eiland**: welk model zichtbaar is, regelt de client op basis van de eigen opgeslagen data.
- Upgrades gaan **in volgorde**; het volgende bord licht op.
- Aan het begin kun je **story stage 1–5** spelen met een oude roeiboot aan de kapotte haven, en heb je een **pistool**.

**Stand:** goedgekeurd op 14-12-2026, gebouwd in stap 3 (zie hoofdstuk 5). Nieuwe volgorde en de Drankenhut op 28-12-2026.

| # | Upgrade | Prijs | Effect in het spel |
| --- | --- | --- | --- |
| 1 | Haven herstellen | 250 | Ontgrendelt de modus Verdedigen |
| 2 | Smederij (met spooksmid) | 750 | Kisten laten smeden en kopen, wapens kiezen |
| 3 | Werkbank | 2.000 | Attachments op wapens zetten en wisselen |
| 4 | Botenhuis | 5.000 | Schrootexpeditie, opdrachten, Story stages 6–10; het plein en de paden worden mee opgeknapt (+20% loopsnelheid in de lobby) |
| 5 | Kraaienmarkt | 10.000 | Attachments opnieuw loten voor Schroot |
| 6 | Tovenaarstoren | 25.000 | De tovenaar betovert je attachments voor Schroot |
| 7 | Vuurtorenlamp repareren | 60.000 | Lichtbundel +25% bereik |
| 8 | Drankenhut | 120.000 | Dranken voor meer geluk, coins, Schroot, schade of HP |
| 9 | Radiotoren | 250.000 | Story stages 11–15 bereikbaar |
| 10 | Arsenaal | 500.000 | Tweede wapenslot (wisselen in een potje) |
| 11 | Wachtershuisje | 900.000 | +20% max HP in alle modes |
| 12 | Kampvuurplein | 1.500.000 | Tussen waves 15% HP terug |
| 13 | Trofeeënhal | 2.500.000 | Toont bosses + ranglijst |
| 14 | De vuurtoren | 5.000.000 | Vuurtoren volledig hersteld, eiland bloeit; lichtbundel maximaal + titel "Laatste Wachter" |

De lichtbundel werkt in Verdedigen vanaf het begin, maar zwak. Kisten die je verdient voordat de smederij er is, blijven bewaard.

**Dranken** (Drankenhut, een kikker verkoopt ze). Je hebt er één tegelijk; hij begint vanzelf bij je volgende potje en werkt alleen voor jezelf. Drie maten: Klein (1 potje, alleen coins), Middel (3 potjes) en Groot (6 potjes), die twee kosten ook Schroot; meer van dezelfde telt op tot 12 potjes. De prijs in coins groeit mee met hoe ver je bent.

| Drank | Werking |
| --- | --- |
| Geluksdrank | Verdedigen: meer kans op zeldzame attachments. Story: de kist van een moeilijkheid hoger (Nightmare: 50% kans op een extra kist) |
| Muntendrank | +50% coins (kost alleen Schroot) |
| Schrootdrank | +50% Schroot van een expeditie |
| Krachtdrank | +20% schade |
| Levensdrank | +25% HP |

---

## 5. Wapens, tiers en kisten

Bouwvolgorde: (1) wapens met tiers, (2) kisten, kraampje en animatie, (3) nieuwe volgorde van upgrades en attachments door te winnen in Verdedigen, (4) uiterlijk: smederij met spooksmid en smeed-animatie, daarna 15 themakisten (elke stage een eigen kist), dan 3D-modellen van de wapens, dan de rest van de lobby (elke plek eerst verlaten, na de upgrade opgeknapt). Bij stap 1 begint iedereen met een nieuw opgeslagen spel.

- Wapens komen **alleen uit kisten**. Je hebt van elk wapen één exemplaar, met een **tier**: F, E, D, C, B, A, S, SS, SSS. Je begint met een pistool F en houdt wapens voor altijd.
- Je neemt 1 wapen mee in een potje (2 na upgrade Arsenaal).
- De tier vermenigvuldigt de schade (`Config/Power`): elke tier is **3 keer** zo sterk als de vorige, dus F ×1, E ×3, D ×9 … S ×729, SS ×2.187, SSS ×6.561. Een SSS-wapen zonder attachments doet ongeveer 1 miljoen schade per seconde. Elke tier heeft een eigen kleur op het wapen en de wapenkaart.
- Bij dezelfde tier zijn de negen gewone wapens met herladen meegerekend ongeveer even sterk (150-171 per seconde op tier F), maar schieten ze anders. De drie beste bestaan pas vanaf tier S en zijn iets sterker.

| Vanaf tier F | Alleen S, SS en SSS |
| --- | --- |
| Pistool, Revolver, Kleine SMG, Zware SMG, Pompgeweer, Granaatwerper, Stormgeweer (type AK), Legergeweer (type M4), Gevechtsgeweer (type SCAR) | Sluipschuttergeweer, Lichte mitrailleur, Minigun |

Echte wapennamen gebruiken we niet (vaak beschermde merken).

### Robuxwinkel

Goedgekeurd 30-12-2026. Er wordt niets geloot in de winkel zelf. Waarden in `Config/Shop`.

**Voorraad** (goedgekeurd 30-12-2026, vervangt de regel "geen coins of Schroot te koop"): coins (3, 8 of 20 gewonnen potjes) en Schroot (150, 400 of 1.000) voor 49, 99 en 199 Robux, en een grote drank van elke soort (6 potjes) voor 59. Coins, Schroot en de Geluksdrank noemt Roblox betaalde kans: die zijn alleen te koop als `PolicyService` het voor die speler toestaat. Wie het niet mag, ziet alleen de vier andere dranken en kan gekochte coins en Schroot nooit aan kisten, kraai, tovenaar of Geluksdrank uitgeven. Alle kansen moeten vooraf in procenten te zien zijn.

- **Voor altijd:** Grote kist (60 attachments, 99 Robux) en VIP (gouden naam, titel Erewachter, skin Erewacht, 199).
- **In een potje, een keer per potje:** opstaan in Story (25), vuurtoren 50% herstellen in Verdedigen (35, niet in Eindeloos).
- **Uiterlijk:** zes wapenskins voor al je wapens (Zeeman en Bos 99, IJs en Spook 149, Lava en Goud 199), eigen kleur lichtbundel (79, alle zes de kleuren), huisdier dat meeloopt (Krab Karel 149, Meeuw Mies 199, Kleine kraken 249; de Nachtuil en het Gouden draakje zitten alleen in de pakketten Wachter en Legende).
- **Bedankje:** titel Beschermer en je naam op het bedankbord bij de haven (50, 200 of 500, elk een keer; geen Schroot).
- **Plek:** een winkelboot bij de haven en een knop op het eiland.
- **Acht wapenpakketten**, elke twee upgrades een nieuw; alleen het pakket van je eigen upgrades is te koop, elk een keer. Heb je dat wapen al in die tier of beter, dan krijg je een extra skin (staat er vooraf bij). Het attachment heeft altijd de hoogste bonus van zijn rarity, neemt geen plek in, en je kunt het niet ontmantelen of bij de kraai verloten; het telt niet mee voor titels (die geven Schroot).

| Pakket | Upgrades | Wapen | Attachment | Extra | Robux |
| --- | --- | --- | --- | --- | --- |
| Strandjutter | 0-1 | Kleine SMG E | Ongewoon E | - | 79 |
| Visser | 2-3 | Pompgeweer D | Ongewoon D | - | 99 |
| Matroos | 4-5 | Stormgeweer C | Zeldzaam C | skin | 149 |
| Schipper | 6-7 | Gevechtsgeweer B | Zeldzaam B | skin | 199 |
| Stuurman | 8-9 | Legergeweer A | Episch A | skin | 249 |
| Kapitein | 10-11 | Sluipschuttergeweer S | Episch S | skin | 299 |
| Wachter | 12-13 | Lichte mitrailleur SS | Legendarisch SS | skin en huisdier | 399 |
| Legende | 14 | Minigun SSS | Mythisch SSS | gouden skin en huisdier | 499 |

### Kisten

- Elke keer dat je een story stage haalt, krijgt iedereen in de groep de kist van die stage; stages met een boss (5, 10, 15) geven er de eerste keer twee (per moeilijkheid), daarna één. Ongeopende kisten blijven bewaard.
- Met coins koop je bij de smid alleen de kist van de hoogste stage die je hebt gehaald. De kansen staan er altijd bij.
- Een kist geeft altijd één wapen: eerst wordt de tier geloot (tabel), dan een wapen dat in die tier bestaat (elk evenveel kans).
- Nieuw wapen: je krijgt het erbij. Hogere tier dan je had: je wapen wordt beter, attachments blijven erop. Dezelfde of een lagere tier: dubbel, je krijgt 10% van de kistprijs terug.
- Een kist die je op Hard of Nightmare verdient, heeft betere kansen: 10% (Hard) of 25% (Nightmare) kans dat het wapen één tier hoger is dan de tabel. Die kisten zijn niet te koop.
- Openen gebeurt op het aambeeld: de spooksmid slaat het slot kapot, er komt gloeiend metaal uit en hij smeedt het. Bij elke klap kan de kleur een tier omhoog springen; pas aan het eind zie je waar het stopt. Dan sist het in het water en zweeft het wapen in beeld met naam, tier en nieuw, beter of dubbel. Hoe beter de tier, hoe groter: A vlammen en een witte flits, S bliksem en vuurwerk, SS donker met een schuddend beeld, SSS een lichtzuil door het dak. Overslaan kan met een klik.

Kansen in procenten:

| Stage | Prijs | F | E | D | C | B | A | S | SS | SSS |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | 150 | 80 | 18 | 2 | | | | | | |
| 2 | 400 | 65 | 28 | 6 | 1 | | | | | |
| 3 | 1.000 | 50 | 33 | 14 | 3 | | | | | |
| 4 | 2.000 | 35 | 36 | 21 | 7 | 1 | | | | |
| 5 | 4.000 | 22 | 35 | 28 | 12 | 3 | | | | |
| 6 | 8.000 | 12 | 30 | 32 | 19 | 6 | 1 | | | |
| 7 | 16.000 | | 24 | 34 | 26 | 13 | 3 | | | |
| 8 | 30.000 | | 14 | 31 | 31 | 18 | 5 | 1 | | |
| 9 | 55.000 | | 6 | 25 | 33 | 24 | 10 | 2 | | |
| 10 | 100.000 | | | 17 | 32 | 29 | 17 | 4,5 | 0,5 | |
| 11 | 170.000 | | | 9 | 27 | 33 | 22 | 7,5 | 1,5 | |
| 12 | 300.000 | | | | 20 | 33 | 30 | 13 | 3,5 | 0,5 |
| 13 | 500.000 | | | | 12 | 29 | 34 | 18 | 6 | 1 |
| 14 | 800.000 | | | | 5 | 23 | 36 | 24 | 10 | 2 |
| 15 | 1.200.000 | | | | | 15 | 35 | 30 | 16 | 4 |

---

## 6. Attachments: door te winnen in Verdedigen

- Win je een level in Verdedigen, dan krijgt elke speler in de groep **1 willekeurig attachment**, elke keer opnieuw. Verlies je, dan niets. Story-bosses geven er geen meer.
- Elk level, elke locatie en elke moeilijkheid geeft betere kansen, op de zeldzaamheid én op de tier (`rarityChances` en `tierChances` in `Config/Attachments`: van locatie 1 level 1 gelijkmatig naar locatie 10 level 7). **Goddelijk** (boven Mythisch) krijg je alleen door te winnen op Nightmare: 0,1 tot 1%. Op locatie 1 bestaan Legendarisch, Mythisch en Goddelijk nog niet, en Mythisch win je alleen op Hard en Nightmare. De kraai en Eindeloos geven hem niet.
- op de **werkbank** zet je ze op je wapens; daarvoor blijven ze in je inventaris.
- Een attachment past op elk wapen, zolang het slot klopt.
- Inventaris: maximaal 30. Ontmantelen op de werkbank levert coins op: een vaste prijs per zeldzaamheid en tier, voor iedereen gelijk.

**Slots (elk wapen heeft er 4):**

| Slot | Mogelijke bonus |
| --- | --- |
| Vizier | + nauwkeurigheid, + bereik |
| Loop | + schade, – spreiding |
| Magazijn | + magazijngrootte, – herlaadtijd |
| Grip | + vuursnelheid, – terugslag |

**Zeldzaamheid en bonus:**

De bonus is vast per zeldzaamheid en gaat keer de tier (F 1, E 1,08, D 1,16, C 1,25, B 1,33, A 1,42, S 1,5, SS 1,75, SSS 2). Ontmantelen in coins:

| Zeldzaamheid | Bonus | F | E | D | C | B | A | S | SS | SSS |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Gewoon | 5% | 20 | 30 | 40 | 60 | 100 | 160 | 250 | 400 | 800 |
| Ongewoon | 8% | 50 | 75 | 100 | 150 | 250 | 400 | 600 | 1.000 | 2.000 |
| Zeldzaam | 12% | 150 | 225 | 300 | 450 | 750 | 1.200 | 1.800 | 3.000 | 6.000 |
| Episch | 17% | 500 | 750 | 1.000 | 1.500 | 2.500 | 4.000 | 6.000 | 10.000 | 20.000 |
| Legendarisch | 23% | 1.500 | 2.250 | 3.000 | 4.500 | 7.500 | 12.000 | 18.000 | 30.000 | 60.000 |
| Mythisch | 30% + 15% | 5.000 | 7.500 | 10.000 | 15.000 | 25.000 | 40.000 | 60.000 | 100.000 | 200.000 |
| Goddelijk (alleen op Nightmare) | 40% + 20% | 15.000 | 22.500 | 30.000 | 45.000 | 75.000 | 120.000 | 180.000 | 300.000 | 600.000 |

**Kansen in procenten** (eerste en laatste level; ertussen gelijkmatig):

| Level | Moeilijkheid | Gewoon | Ongewoon | Zeldzaam | Episch | Legendarisch | Mythisch | Goddelijk | Tier S of hoger |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Locatie 1, level 1 | Normaal | 72 | 22 | 5,5 | 0,5 | 0 | 0 | 0 | 1 |
| Locatie 1, level 1 | Hard | 50 | 33 | 14 | 3 | 0 | 0 | 0 | 1,7 |
| Locatie 1, level 1 | Nightmare | 25,3 | 37,4 | 27,3 | 10,1 | 0 | 0 | 0 | 3 |
| Locatie 10, level 7 | Normaal | 25 | 33 | 28 | 11,5 | 2,5 | 0 | 0 | 7 |
| Locatie 10, level 7 | Hard | 5 | 22 | 36 | 26 | 9 | 2 | 0 | 12 |
| Locatie 10, level 7 | Nightmare | 0 | 8 | 30 | 36 | 19 | 6 | 1 | 21 |

---

## 7. Vijanden: 9 rollen + boss

Elk thema gebruikt dezelfde **9 rollen**, elk met een eigen uiterlijk en naam per thema. De code heeft dus 9 gedragingen; een thema is alleen een andere skin en naam.

| Rol | Gedrag | HP | Coins |
| --- | --- | --- | --- |
| Loper | Loopt naar het doel en slaat | 200 | 5 |
| Renner | Snel, weinig HP | 120 | 6 |
| Vlieger | Vliegt over obstakels | 160 | 8 |
| Kruiper | Klimt de vuurtoren op en valt de lamp aan (licht even uit) | 180 | 8 |
| Spuger | Valt van afstand aan | 220 | 10 |
| Ontploffer | Rent naar je toe en ontploft | 140 | 10 |
| Schildrager | Schild aan de voorkant: breekt na 5 schoten, of raak hem van opzij | 500 | 15 |
| Genezer | Geneest vijanden in de buurt | 300 | 15 |
| Reus | Traag, veel HP, grote schade | 1.600 | 40 |
| Boss | Eigen aanvallen per thema, levensbalk bovenin, zwakke plekken | 30.000 × `healthScale` | 500 |

**Moeilijkheid:**

| Stand | HP vijanden | Schade vijanden | Coins per kill | Ontgrendeld na |
| --- | --- | --- | --- | --- |
| Normaal | ×1 | ×1 | ×1 | – |
| Hard | ×1,55 (0,4 tier) | ×1,07 | ×1,5 | alle 7 levels op Normaal op die locatie |
| Nightmare | ×5,2 (1,5 tier) | ×1,5 | ×3 | alle 7 levels op Hard op die locatie |
| Eindeloos | begint op ×1, groeit | begint op ×1, groeit | begint op ×1, groeit | alle 7 levels op Hard op die locatie |

**Eindeloos** (`Config/Endless`): rondes van 5 waves, de laatste met de grote baas. Elke wave na de vijfde geeft ×1,25 HP, ×1,04 schade en ×1,18 coins, en per ronde komen er 25% meer vijanden (hooguit 24 per wave). Elke 5 waves komt de baas terug; versla je hem, dan herstelt 15% van de vuurtoren. Elke 10 waves krijgt iedereen een attachment (wave 10 met de kansen van Normaal, 20 van Hard, vanaf 30 van Nightmare). In een pauze mag je stoppen; alles wat je verdiend hebt houd je altijd. Per locatie wordt je hoogste wave bewaard, met een top 10 in de Trofeeënhal.

Elke volgende locatie heeft ×4 HP en vraagt 8/9 wapentier meer (elke tier doet ×4,76 schade); binnen een locatie loopt de HP met 58% op. Locatie 1 is te doen met F, locatie 10 alleen met SSS, of met SS en heel goede attachments (Mythisch of beter). Regel: elke vijand op Hard is zwakker dan in level 1 van de volgende locatie. Per locatie ook ×1,08 schade en ×2 coins (gelijkmatig over de zeven levels). De grote baas heeft op Normaal 22.000 HP op locatie 1 en 63 miljoen op locatie 10. De vuurtoren heeft 2.000 HP en per volgende locatie ×1,05.

Maximaal ~30 vijanden tegelijk.

---

## 8. Game mode: Verdedigen

- Je vaart naar een andere vuurtoren en beschermt die. De vuurtoren heeft HP; op 0 heb je verloren.
- Elke locatie heeft **7 levels** (`Config/DefenseLevels`), op elke moeilijkheid. Een level heeft **5 waves**: vier van **12 vijanden** en dan een **baas met 11 vijanden**. Hoe hoger het level, hoe zwaarder de rollen.
- **Level 1–4 en 6**: een aanvoerder als baas. **Level 5**: een speciale, nieuwe baas per locatie. **Level 7**: de grote baas van de locatie, die op de helft van zijn HP woedend wordt.
- Level 1 tot en met 4 en level 6 eindigen met een **aanvoerder** (`Config/Captains`): een grote versie van een vijand van die locatie, met een gloeiende zwakke plek, een levensbalk en eigen aanvallen. Level 1 roept versterking, level 2 stormt over een rode baan, level 3 bestookt je van ver, level 4 heeft een schild dat na 15 schoten breekt, level 6 is een reus.
- De levels gaan op volgorde open. Na een gewonnen level kun je meteen door naar het volgende.
- Elk gewonnen level geeft een attachment; de kans op Zeldzaam en beter is iets lager dan in de tabel (×0,8, level 5 ×0,85, level 7 ×0,9).
- Tussen de waves 15 seconden pauze.
- De volgende locatie gaat open als je op de vorige alle 7 levels op **Normaal** hebt gehaald.

- **Level 5** (`Config/SpecialBosses`): elke locatie heeft een eigen speciale baas met één regel:
  - **Beschermd** (De Stroomkoning, Het Moederschip, De Vleesetende Plant): schiet eerst drie gloeiende bronnen kapot; op de helft van zijn HP komen ze één keer terug.
  - **Splitst** (De Lavagolem, De Sneeuwreus, De Schaduwtweeling): op de helft van zijn HP zijn het er twee, die de rest van de HP delen.
  - **Duikt weg** (De Reuzenmurene, De Wolkenwalvis): verdwijnt en komt boven in een rode cirkel bij een speler.
  - **Dubbelgangers** (De Sfinx, De Spiegelgeest): er staan er drie, alleen de echte heeft gloeiende plekken.
- **Level 7** (`Config/BossRage`): op de helft van zijn HP wordt de grote baas woedend (sneller, vaker aanvallen) en de locatie zelf gevaarlijk: stroomuitval, lavaregen, meteoren, sneeuwstorm, lekken, zandstorm, gif, bliksem of scheuren.
- **Eigen aanval per grote baas** (`Config/BossSpecials`), als tweede aanval en daarna om de drie keer:
  - Mecha-Kolos: magneet, ren van hem weg. Vulkaandraak: vuurvlucht, ga uit de rode baan.
  - Kraterwurm: zwaartekracht weg, ga in een blauwe cirkel. IJsmammoet: vrieskou, blijf bewegen.
  - Kraken: tentakel, schiet hem kapot. Zandfarao: zijn masker licht op, kijk weg.
  - Spookwachter: blijf in het bewegende licht. Tempelgolem: rollende stenen, ga in het gat staan.
  - Stormfeniks: bliksemschild, even niet schieten. Schaduwkoning: je schaduw volgt je, blijf lopen.
- **Eigen aanval van de bazen van Story en de Schrootexpeditie** (zelfde regels):
  - Spookkapitein: *Lichten uit*, alles wordt donker en je ziet alleen zijn ogen; schijn erop en zijn klap gaat niet door.
  - Rioolreus: *Slijmvloed*, de vloer loopt vol; spring op een vlot.
  - Leviathan: *Staartveeg*, twee keer laag over de grond; spring eroverheen.
  - De Sloper: *Dynamiet*, drie bundels die aftellen; schiet ze kapot (3 schoten) of ren weg.
  - De Ploegbaas: *Stopfluit*, sta stil bij rood.
  - De Proefreus: *Besmetting*, je verliest HP tot je een spuit met tegengif pakt.

### Lichtbundel (blijft uit het oude plan)

- Bovenin de vuurtoren draait een lichtbundel. Vijanden in het licht lopen **40% trager** en krijgen **25% meer schade**.
- Een speler kan de bundel overnemen en met de muis richten (rol: **Lichtwachter**).
- Werkt vanaf het begin. Upgrade 7 geeft +25% bereik, upgrade 14 maakt hem maximaal.
- Een Kruiper die de lamp bereikt, zet het licht even uit.
- Er is geen olie meer: de bundel brandt zolang hij werkt.

### Wave-opbouw (12 per wave)

Van licht (1) naar zwaar (6); een level neemt hier vier waves uit, ook tussen twee in (2,5 = half 2 en half 3). Elke locatie heeft een eigen lijst.

| Wave | Samenstelling |
| --- | --- |
| 1 | 8 lopers, 4 renners |
| 2 | 6 lopers, 3 renners, 3 vliegers |
| 3 | 4 lopers, 2 renners, 2 vliegers, 2 kruipers, 2 spugers |
| 4 | 3 lopers, 2 vliegers, 2 spugers, 2 ontploffers, 2 schildragers, 1 reus |
| 5 | 2 renners, 2 kruipers, 2 spugers, 2 schildragers, 2 genezers, 2 reuzen |
| 6 | 2 vliegers, 2 kruipers, 2 ontploffers, 2 schildragers, 1 genezer, 3 reuzen |
| Baas | Baas + 11 vijanden, vooral lopers |

### De 10 locaties

| # | Locatie | Vijanden (voorbeelden) | Grote baas (level 7) |
| --- | --- | --- | --- |
| 1 | Neon-vuurtoren (futuristisch) | Robotzombies (loper), drones (vlieger), laserspuwers (spuger), mecha-reuzen | Mecha-Kolos |
| 2 | Vulkaanvuurtoren | Lavazombies, vuurvogels, magmaspuwers, magmareuzen | De Vulkaandraak |
| 3 | Maanbasis | Hoog springende maanzombies, alien-drones, kraterspuwers, ruimtereuzen | De Kraterwurm |
| 4 | Poolvuurtoren | IJszombies, sneeuwuilen, ijspinguïns (ontploffer), yeti's (reus) | De IJsmammoet |
| 5 | Onderwaterkoepel | Viszombies, haaien (renner), kwallen (genezer), krabbenreuzen | De Kraken |
| 6 | Woestijnvuurtoren | Mummies, gieren, schorpioenen (schildrager), zandreuzen | De Zandfarao |
| 7 | Spookvuurtoren (kerkhof) | Skeletten, vleermuizen, geesten (kruiper), grafreuzen | De Spookwachter |
| 8 | Jungletempel | Apenzombies, papegaaien, gifslangen (spuger), gorillareuzen | De Tempelgolem |
| 9 | Wolkeneiland (zwevend) | Stormzombies, bliksemvogels, wolkengeesten, donderreuzen | De Stormfeniks |
| 10 | De Afgrond | Schaduwwezens in alle rollen | De Schaduwkoning |

---

## 9. Game mode: Story mode

- **15 stages**, elke stage moeilijker: stage 1 en 2 vragen een wapen van tier F, stage 15 een S met goede attachments of een SS (`StoryStages.powers`), Hard één tier meer en Nightmare twee; de schade stijgt ×1,05 per stage. Vijanden lopen er 30% sneller dan hun basissnelheid, en nadat je de aanwijzing hebt komen er op de terugweg nog twee groepjes.
- Elke stage kan op **Normaal, Hard en Nightmare**. Hard gaat open na Normaal op die stage, Nightmare na Hard; de volgende stage gaat open na Normaal. Hard: één wapentier sterker (×3 HP), ×1,3 schade, ×1,5 coins. Nightmare: twee tiers (×9 HP), ×1,5 schade, ×3 coins, bovenop de stage (`Difficulty.story`). De beloning is vooral de betere kist (hoofdstuk 5).
- Eén verhaal: vijf mensen (Mara, Bram, Ilse, Tobias en Noor) zijn verdwenen in de storm. Je volgt hun spoor van eiland naar eiland.
- Elke stage is een eigen kaart met een eigen route. Je komt aan met de boot, leest één zin over waar je bent, en doet een paar **zoekstappen** na elkaar. Voorwerpen liggen elk potje ergens anders.
- Onderweg komen groepen vijanden op je af, getriggerd door zones op de route.
- De laatste stap geeft de **aanwijzing** naar het volgende eiland. Gevonden aanwijzingen kun je teruglezen in het stage-menu. Daarna loop je terug naar de boot; de volgende stage gaat open.
- Kom je 2 minuten niet verder, dan krijg je een tip.
- Doel: 5 tot 8 minuten per stage, de laatste iets langer.
- Stage 5, 10 en 15 hebben een **boss**. Winnen geeft de kist van die stage (met boss de eerste keer twee, daarna één). Attachments komen alleen uit Verdedigen.
- In **stage 15** bevrijd je de vijf overlevenden en breng je ze naar de boot. Daarna wonen ze als NPC's op je eigen eiland.
- Stage 6–10 vereisen het Botenhuis, stage 11–15 de Radiotoren.

| Stage | Eiland | Zo zoek je | Bijzonder |
| --- | --- | --- | --- |
| 1 | Krabbeneiland | Kasten en kisten in het dorp, huis van de havenmeester | Uitleg |
| 2 | Meeuwenrots | Drie radio-onderdelen naar de hut dragen, radio afstemmen | Zigzagpad de klif op, vliegende vijanden |
| 3 | Mangrovemoeras | Voetsporen volgen, planken wegschieten, paalwoning doorzoeken | Doolhof van vlonders, water vertraagt |
| 4 | Scheepswrakbaai | Duiken naar logboekbladzijden, sleutel en logboek in de wrakken | Adem onder water |
| 5 | Spookschipkust | Tekens met je zaklamp, slot van de kajuit | Boss: De Spookkapitein |
| 6 | Mijneneiland | Hendels in volgorde, puin ruimen, kamp doorzoeken | Donkere mijn met een lift |
| 7 | IJsschots | Voetsporen, graven met de detector, poolkamp | IJswater, IJsbeerreus |
| 8 | Pirateneiland | Kaartstukken opgraven, code van het fort, gebarsten muur | Schatkamer: ongeveer 2.200 coins |
| 9 | Kwallenlagune | Hengelen, antennes aanzetten, radio, standhouden | Elektrisch water |
| 10 | Vervallen havenstad | Gereedschap in de huizen, rioolhek openbreken | Boss: De Rioolreus in het riool |
| 11 | Paddenstoelenwoud | Ontvanger volgen, zware accu dragen, havenkaart | Gifwolken |
| 12 | Stormklif | Schakelaars vasthouden, krassen met je zaklamp, weerstation | Onweer schakelt licht uit |
| 13 | Lavakust | Meetposten vrijmaken, metingen dragen | Stapstenen over lava, Vulkaanschildpad |
| 14 | Mistarchipel | Drie lantaarnhuizen in vrije volgorde, tekens | Vijanden alleen zichtbaar in je zaklamp |
| 15 | De Laatste Haven | Voetsporen naar vijf overlevenden achter sloten en puin | Boss: De Leviathan, daarna iedereen naar de boot |

---

## 10. Co-op en flow

- Solo of met maximaal 4 spelers. In de lobby maak je een party en kies je bij de haven mode, locatie/stage en moeilijkheid.
- De groep gaat samen via TeleportService naar een eigen server voor het potje en daarna terug naar de lobby.
- De groepsleider kiest; iedereen moet de gekozen stage of locatie al ontgrendeld hebben.

---

## 11. Techniek

- Rojo, Luau met `--!strict`, bestanden `.luau`.
- **Server-authoritative**: schade, kills, coins, aankopen, upgrades en attachment-drops alleen op de server. De client stuurt verzoeken via `shared/Remotes.luau`.
- Config in `src/shared/Config/`: `Themes`, `Upgrades`, `Weapons`, `Attachments`, `Enemies`, `Difficulty`, `DefenseLocations`, `Waves`, `StoryStages` (plus kleine hulpbestanden zoals `Lighthouse`, `Places` en `UiTheme`).
- Vijandgedrag: **één module per rol** (`EnemyRoles/Walker.luau`, enz.). Een thema geeft alleen skin en naam.
- Opslaan met ProfileStore: coins, gekochte upgrades, wapens, attachments (slot, zeldzaamheid, bonus), uitrusting per wapen, story-voortgang, gehaalde moeilijkheden per locatie, geredde overlevenden.
- Maximaal ~30 vijanden tegelijk.

### Drie places met Rojo

Eén Roblox-experience met drie places, elk met een eigen Rojo-projectbestand:

| Project | Place | Server-code | Client-code |
| --- | --- | --- | --- |
| `lobby.project.json` | Lobby (start-place) | `src/lobby/server` | `src/lobby/client` |
| `defense.project.json` | Verdedigen | `src/match/server` + `src/defense/server` | `src/match/client` |
| `story.project.json` | Story mode | `src/match/server` + `src/story/server` | `src/match/client` |

- `src/shared` (Config, Remotes, gedeelde modules) en `src/common/server` (DataService, ProfileStore) zitten in alle drie.
- `src/match` bevat wat Verdedigen en Story delen: schieten, viewmodel, vijanden, HUD.
- In Studio open je per place een eigen bestand en verbind je Rojo met het juiste project (`rojo serve lobby.project.json`, enz.), elk op een eigen poort.
- Teleporteren werkt alleen in de gepubliceerde game. In Studio start een match-place met een test-instelling (`Config/Places.luau`), zodat je zonder lobby kunt testen.

### Mappenstructuur (doel)

```
src/
├─ shared/          → ReplicatedStorage.Shared   (Config, Remotes, UiKit, …)
├─ common/server/   → in elke place: DataService, ProfileStore
├─ lobby/           → lobby-place: eiland, upgrades, winkel, werkbank, party
├─ match/           → gedeeld door Verdedigen en Story: combat, viewmodel, vijanden, HUD
├─ defense/         → Verdedigen: waves, vuurtoren-HP, lichtbundel, boss
├─ story/           → Story: route, doorzoeken, aanwijzingen
└─ world/           → kaarten (.model.json) met grijze placeholders
```

---

## 12. Bouwplan per fase

Elke fase eindigt met iets wat je in Studio kunt testen. Test-instellingen (start-coins, ontgrendelingen, start-wave) staan in Config en werken alleen in Studio.

| Fase | Inhoud | Testbaar resultaat |
| --- | --- | --- |
| **0 – Opruimen en nieuwe structuur** | Oude systemen weg (dag/nacht, olie, doubloons, wrakkenwerf, relikwieën, lenzen, mods, kusten). Nieuwe mappen en drie Rojo-projecten. Nieuwe DataService-template (oude testdata wordt gereset). Lettertypen en UiKit naar de nieuwe stijl. | Alle drie de places bouwen en starten zonder fouten |
| **1 – Lobby-eiland + sfeer + upgrade 1** | Grijs eiland met kapotte vuurtoren, lantaarns, `Themes.luau` (Future, mist, Bloom), coins-teller, upgrade-borden in volgorde, upgrade 1 Kapot → Hersteld per speler met effect | Coins krijgen (Studio-instelling), vuurtoren herstellen; alleen jij ziet hem hersteld |
| **2 – First-person + viewmodel + pistool** | First-person camera, viewmodel rechtsonder (placeholder), sway, bob, terugslag, mondingsvuur, herladen, richten (FOV 50), crosshair, wapenkaart en HP-balk in de HUD | In de Verdedigen-place rondlopen en op een oefenpop schieten |
| **3 – Wapenwinkel + alle wapens** | Upgrade 3, winkel-UI, 10 wapens in Config, te koop na een story stage (Studio-instelling), sniper-scope (FOV 20), hagel, doorboren, brand, minigun-opwarmen, vertragende straal | Wapens kopen in de lobby, allemaal testen in de match-place |
| **4a – Vijanden deel 1** | Rol-modules + placeholders: Loper, Renner, Vlieger (de oude vliegfout goed oplossen), Spuger, Reus. Coins per kill naar de hele groep + kill-melding links | Vijanden spawnen, vallen aan en geven coins |
| **4b – Vijanden deel 2** | Kruiper (klimt, licht uit), Ontploffer, Schildrager (alleen van opzij), Genezer | Elke rol apart te spawnen en te testen |
| **5 – Verdedigen: locatie 1** | Neon-vuurtoren-kaart (placeholder), vuurtoren-HP, 6 waves van 12, 15 s pauze, lichtbundel (upgrade 1/8/15), Lichtwachter, HUD met wave-ruit, HP % en vijanden, winnen/verliezen | Een heel potje tot wave 6 spelen |
| **6 – Boss: Mecha-Kolos** | Bossysteem (levensbalk bovenin, zwakke plekken in Neon, aanvallen met tekst in beeld), wave 7 | Wave 7 halen en de boss verslaan |
| **7 – Moeilijkheden + locatiekeuze** | Normaal/Hard/Nightmare, ontgrendelen per locatie, perkament-locatiekeuze bij de haven (upgrade 2), voortgang opslaan | Moeilijkheid kiezen; Hard gaat open na Normaal |
| **8 – Attachments + werkbank** | Drop na de boss, beloningsscherm, inventaris (max 30), werkbank (upgrade 4), 4 slots, ontmantelen, bonussen tellen mee in de wapenstats | Boss verslaan, attachment opzetten, wapen wordt sterker |
| **9 – Story: stage 1 Krabbeneiland** | Route vanaf de haven, trigger-zones, doorzoeken (3 s), aanwijzing in het laatste gebouw, terug naar de boot, stage-voortgang (ontgrendelt wapens) | Stage 1 uitspelen; de Revolver verschijnt in de winkel |
| **10 – Party, co-op en teleporteren** | Party maken in de lobby, leider kiest, ontgrendel-check, teleport naar een match-server en terug, coins voor iedereen | Werkt in de gepubliceerde game; in Studio via Test → 2 spelers |
| **11 – Alle 15 upgrades** | Kapot/hersteld-modellen en effecten van upgrade 2–15 (HP, loopsnelheid, coins, tweede wapenslot, kampvuur, klifkanon, trofeeënhal, titel) | Alles kopen en elk effect zien |
| **12 – Story 2–15** | In blokken (2–5, 6–10, 11–15) met de bosses Spookkapitein, Rioolreus en Leviathan, speciale regels per stage, overlevenden als NPC's in de lobby | Per blok uitspeelbaar |
| **13 – Locaties 2–10** | Kaarten, thema's, skins/namen per rol en 9 bosses | Elke locatie speelbaar |
| **14 – UI en balans** | Alle UI mooi maken (eventueel eerst in Figma), geluid, balans van getallen | Speelt als een af spel |

De echte voxelmodellen kunnen in elke fase de placeholders vervangen.
