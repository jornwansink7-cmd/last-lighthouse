# Last Lighthouse – spelplan

## Concept en eigen draai

In **Last Lighthouse** verdedig je de laatste vuurtoren aan de kust tegen wezens die 's nachts uit zee komen. De basis is een golven-verdedigingsshooter (golven tegenhouden, schieten, loot en upgrades), maar het **licht** is je tweede wapen.

| Onderdeel | Last Lighthouse |
| --- | --- |
| Doel | Vuurtorendeur verdedigen; vijanden komen uit zee én over de kliffen |
| Wapens | Schieten + een draaiende lichtbundel die monsters vertraagt en verzwakt |
| Ritme | Dag/nacht: overdag strand afzoeken en bouwen, 's nachts verdedigen |
| Loot | Wrakkenwerf: drijfgoed omsmelten, met getij-geluk (vloed = meer kans) |
| Uitrusting | Lenzen voor de lichtbundel (rood = brand, blauw = bevriezen) + mods voor wapens |
| Zeldzame bonussen | Relikwieën uit de diepte, alleen in de zwaarste stand |
| Basis | Deur, ramen en pier versterken + harpoengeschut en netten bouwen |
| Vijanden | Verdronkenen, krabbenlopers, zeewierkruipers, meeuwenzwermen, de Kraken |

In co-op krijgt één speler de rol van **Lichtwachter** en stuurt de bundel, terwijl de anderen schieten.

Gebruik eigen namen, modellen en geluiden.

## Gameplay-loop

Een run bestaat uit dagen en nachten op één kust.

```
Dag (drijfgoed zoeken) → Bouwen (werf en upgrades) → Nacht (5 golven, licht aan) → Deur heel?
   ja  → Beloning (doubloons en loot) → volgende Dag
   nee → Nacht verloren (upgrades blijven) → kust opnieuw
Na nacht 5 volgt de boss; versla hem en de volgende kust gaat open.
```

Overdag (90 seconden) raap je drijfgoed en olie op, smelt je loot om en koop je upgrades. 's Nachts schiet je en richt de Lichtwachter de bundel.

## Systemen

Bouw ze in deze volgorde; elk systeem leunt op het vorige.

| Systeem | Wat het doet | Belangrijkste waarden |
| --- | --- | --- |
| Vuurtoren en deur | De deur heeft levenspunten; valt hij, dan is de nacht verloren | Deur-HP, pantser, reparatie per dag |
| Wapens | Raycast-geweren in first-person | Schade, vuursnelheid, magazijn, herladen, spreiding |
| Lichtbundel | Draait rond; monsters in het licht lopen 40% trager en krijgen 25% extra schade | Draaisnelheid, bereik, olieverbruik per seconde |
| Wrakkenwerf | Drijfgoed omsmelten tot een wapen, mod of lens met een zeldzaamheid | Aantal stukken, getij-geluk, kansen per zeldzaamheid |
| Upgrades | Deur, ramen en pier versterken; harpoengeschut, netten en kruitvaten bouwen | Kosten in doubloons, niveau 1–10 |
| Relikwieën | Passieve bonussen (bijv. +10% schade 's nachts), maximaal 3 tegelijk | Alleen te vinden in de stand Orkaan |

### Valuta

- **Doubloons**: hoofdvaluta. Per overleefde nacht en per monster; voor upgrades en skins.
- **Olie**: alleen tijdens een run. Houdt het licht brandend; vind je overdag of koop je bij.
- **Parels**: zeldzaam. Om een mod of lens opnieuw te rollen of een slechte bonus te verwijderen.

### Zeldzaamheden

Gewoon → Ongewoon → Zeldzaam → Episch → Legendarisch → Mythisch. Meer drijfgoed in één keer omsmelten = hoger getij-geluk. Bij vloed (elke derde dag) telt het geluk dubbel. Mods en lenzen krijgen een cijfer van D tot S.

Alle percentages zijn startwaarden om mee te testen.

## Vijanden, bosses en kusten

| Vijand | Gedrag | Tegenmiddel |
| --- | --- | --- |
| Verdronkene | Loopt langzaam naar de deur en slaat erop | Gewoon schieten |
| Krabbenloper | Snel, komt zijwaarts over de kliffen | Netten, shotgun |
| Zeewierkruiper | Klimt de toren op en valt de lamp aan (licht uit) | Bovenin verdedigen, brandlens |
| Meeuwenzwerm | Vliegend, steelt olie | Snelvuurwapen |
| Ankerdrager | Tank, gooit een anker tegen de deur | Harpoengeschut, vrieslens |
| Mistgeest | Alleen zichtbaar in het licht | Lichtbundel erop richten |

### Bosses

- **De Spookkapitein** (kust 2): roept golven verdronkenen op vanaf zijn schip.
- **De Kraken** (kust 4): tentakels grijpen de pier; schiet ze één voor één weg.
- **De Leviathan** (kust 7): eindbaas, dooft het licht elke 30 seconden.

### Kusten en standen

1. Mistbaai – de tutorial-kust
2. Scheepskerkhof
3. IJskust
4. Vulkaaneiland
5. Koraalrif
6. Stormkaap
7. De Afgrond

Elke kust heeft drie standen: **Kalm**, **Storm** en **Orkaan**. In Orkaan vind je relikwieën. Daarnaast is er **Eindeloze Nacht**: golven tot je deur valt, met een highscore-bord.

## Technische opzet

De server doet alle berekeningen; de client stuurt alleen verzoeken en toont het resultaat. Client en server lezen allebei de Config-bestanden.

```
last-lighthouse/
├─ default.project.json
├─ CLAUDE.md
├─ docs/spelplan.md
└─ src/
   ├─ server/   → ServerScriptService
   │  ├─ WaveService.luau        dag/nacht en golven
   │  ├─ EnemyService.luau       spawnen en lopen
   │  ├─ LighthouseService.luau  lichtbundel en olie
   │  ├─ CombatService.luau      raycast en schade
   │  ├─ LootService.luau        drijfgoed en werf
   │  └─ DataService.luau        ProfileStore-opslag
   ├─ client/   → StarterPlayerScripts
   │  ├─ WeaponController.luau   klikken en effecten
   │  ├─ LightController.luau    bundel richten
   │  └─ UIController.luau       HUD en menu's
   └─ shared/   → ReplicatedStorage
      ├─ Config/  (Enemies, Weapons, Waves, Rarities, Theme)
      └─ Remotes.luau            client-server events
```

## Bouwplan per fase

Eén fase per sessie; testen na elke fase in Roblox Studio (Play, of Test → 2 Clients voor co-op).

### Fase 0 – Project opzetten
Rojo-project met src/server, src/client, src/shared (met shared/Config en shared/Remotes). Luau met --!strict. Git met .gitignore voor Roblox.

### Fase 1 – Vuurtoren en de eerste vijand
EnemyService spawnt een "Verdronkene" bij de zee. Hij loopt met PathfindingService naar de vuurtorendeur en doet elke 1,5 seconde 10 schade. De deur is een model met attribuut Health (start 1000). Vijandwaarden in shared/Config/Enemies.luau. Deur op 0 → RemoteEvent "NightLost".

### Fase 2 – Schieten
Client stuurt bij een klik de richting via een RemoteEvent; de server doet de raycast, checkt vuursnelheid en afstand (anti-exploit) en deelt schade uit. Wapenstats in shared/Config/Weapons.luau. Simpele crosshair en munitieteller.

### Fase 3 – Golven en dag/nacht
WaveService met dag = 90 seconden voorbereiden, nacht = 5 golven. Golven in shared/Config/Waves.luau (welke vijanden, hoeveel, van welke kant). Lighting-tijd schuift mee. Toon "Nacht 3 – Golf 2/5" bovenin.

### Fase 4 – De lichtbundel
LighthouseService: SpotLight bovenin die rondraait. Vijanden in de lichtkegel (server-check met hoek en afstand): 40% trager, 25% meer schade. Licht verbruikt Olie (start 100, -1 per seconde); op 0 gaat het uit. Eén speler kan de bundel overnemen als Lichtwachter via een ProximityPrompt en met de muis richten.

### Fase 5 – Opslaan en upgrades
DataService met ProfileStore (of DataStoreService met session locking) voor Doubloons, upgrades en inventaris. Upgrade-menu voor deur, ramen en pier (niveau 1-10, stijgende kosten) en harpoengeschutten op vaste plekken. Alle aankopen server-gecontroleerd.

### Fase 6 – Wrakkenwerf, mods en lenzen
LootService: overdag spawnt drijfgoed op het strand. Bij de Wrakkenwerf kies je hoeveel stukken je omsmelt; meer = hoger getij-geluk, bij vloed dubbel. Gewogen tabel in shared/Config/Rarities.luau, kansen live in de UI. Output: wapen, mod (D-S) of lens. Parels rollen een mod opnieuw.

### Fase 7 – Bosses, kusten en co-op
Boss "De Spookkapitein" met levensbalk en twee aanvallen. Kustkeuze-menu met Kalm/Storm/Orkaan (Orkaan: meer HP en schade, relikwieën). Groepen tot 4 spelers samen via TeleportService.

### Fase 8 – UI mooi maken
Schermen eerst in Figma (HUD, upgrade-menu, Wrakkenwerf, kustkeuze), daarna ScreenGuis nabouwen met één stijl in shared/Config/Theme.luau.

## Valkuilen

- Vertrouw de client nooit: schade, aankopen en loot-rolls op de server.
- Begin met maximaal 30 vijanden tegelijk; test met de MicroProfiler (Ctrl+F6).
- Session locking voor data; test opslaan in een aparte test-place.
- Alle getallen in Config-bestanden.

## Ideeën voor later

- Logboek van de wachter: dagelijkse opdrachten met parels als beloning.
- Monsterboek: beloning per volle bladzijde verslagen wezens.
- Weer-events: onweer dooft het licht soms; mist maakt mistgeesten sterker.
- Vuurtorenskins: andere lampkleuren en torenstijlen.
- Seizoensevent: winterkust met ijsmonsters in december.
