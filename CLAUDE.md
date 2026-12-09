# Last Lighthouse

Roblox-spel: verdedig een vuurtoren tegen zeemonsters. Overdag voorbereiden, 's nachts golven tegenhouden met geweren en een draaiende lichtbundel.

Het volledige spelplan staat in `docs/spelplan.md`. Lees dat bestand voordat je aan een nieuwe fase begint.

## Werkwijze

- Werk één fase tegelijk (zie "Bouwplan per fase" in docs/spelplan.md).
- Maak eerst een kort plan van wat je gaat aanpassen en wacht op akkoord voordat je code schrijft.
- Leg na elke fase in 3-5 regels uit hoe ik het in Roblox Studio test.
- Communiceer in het Nederlands; code, bestandsnamen en comments in het Engels.

## Techniek

- Rojo-project: `src/server` → ServerScriptService, `src/client` → StarterPlayerScripts, `src/shared` → ReplicatedStorage.
- Luau met `--!strict`, bestanden eindigen op `.luau`.
- Server-authoritative: schade, aankopen, loot-rolls en opslaan gebeuren alleen op de server. De client stuurt alleen verzoeken via RemoteEvents in `shared/Remotes.luau`.
- Alle spelwaarden (HP, schade, kansen, kosten, golven) staan in `src/shared/Config/`. Nooit getallen hard in services zetten.
- Opslaan met ProfileStore (of DataStoreService met session locking).
- Houd rekening met performance: maximaal ~30 vijanden tegelijk tot er geoptimaliseerd wordt.
