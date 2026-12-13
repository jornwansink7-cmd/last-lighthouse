# De drie places in één experience zetten

Teleporteren werkt alleen tussen places van **dezelfde experience**. Nu zijn "last lighthouse" (lobby), "last-lighthouse gimma" (Verdedigen) en "last-lighthouse story" (Story) drie losse experiences. De lobby-experience blijft; de andere twee places komen daarbij.

## Deel 1: places toevoegen (één keer)

1. Open in Studio **last-lighthouse gimma** en kies **File → Publish to Roblox As...**
2. Kies de experience **last lighthouse** en daarin **Add as a new place** (een nieuwe place toevoegen). Noem hem "Verdedigen".
   - Let op: kies **niet** de bestaande place "last lighthouse", want dan overschrijf je de lobby.
   - Zie je die knop niet? Maak dan eerst in de Creator Hub (**Creations → last lighthouse → Places**) een nieuwe place en kies die in Studio.
3. Doe hetzelfde met **last-lighthouse story**: nieuwe place "Story" in de experience **last lighthouse**.
4. Kopieer de place-ids van "Verdedigen" en "Story": Creator Hub → **Creations → last lighthouse → Places**, het getal in de link van de place.
5. Zet de ids in `src/shared/Config/Places.luau` bij `defensePlaceId` en `storyPlaceId` (of geef ze aan Claude). `lobbyPlaceId` is al ingevuld.

## Deel 2: publiceren (na elke wijziging die je echt wilt testen)

1. Start de drie Rojo-servers en klik in elke Studio-place op **Connect**: 34872 lobby, 34873 Verdedigen, 34874 Story.
2. Controleer dat elk venster bij de goede poort hoort. Publiceer dan alle drie de places met **File → Publish to Roblox** (Alt+P).
3. Heb je het spel nog open staan? Sluit het en start het opnieuw: oude servers gebruiken nog de oude versie.

Vergeet je een place, dan draait daar nog de oude code.

## Deel 3: testen

Teleporteren werkt niet in Studio. Speel via de Roblox-website (de experience mag op privé blijven staan; als maker kun je hem dan toch spelen). In het echte spel begin je met 0 coins: `Config/Studio` werkt alleen in Studio.

Alleen:

- [ ] Story: praat met de roeiboot → stage 1 → je ziet "Op weg naar Krabbeneiland" en komt daar aan.
- [ ] Na winst of verlies: "Terug naar eiland" → je staat weer op je eiland, met de verdiende coins.
- [ ] Na winst van stage 1: stage 2 is open.
- [ ] Koop de upgrades Vuurtoren en Haven → motorboot → Neon-vuurtoren → je komt in Verdedigen aan op de gekozen locatie en moeilijkheid.
- [ ] Zet in de lobby de muziek zachter → in een potje staat de schuif nog zo.
- [ ] Verlaat het spel en kom terug: coins, upgrades en wapens zijn er nog.

Met een vriend of tweede account (die moet de experience kunnen openen):

- [ ] Samen bij de boot staan → jullie komen in hetzelfde potje, zonder anderen.
- [ ] "Terug naar eiland" brengt jullie samen terug.

Gaat er iets mis: druk **F9**, tabblad Log → **Server**, en kopieer de regels met `[TeleportUtil]` of rode tekst.

## Veilig houden

Laat in de experience-instellingen **Enable Studio Access to API Services** uit. Staat die aan, dan schrijft Studio de testinstellingen (75.000 coins) in je echte opgeslagen gegevens.
