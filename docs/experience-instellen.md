# De drie places in één experience zetten

Teleporteren werkt alleen tussen places van **dezelfde experience**. Nu zijn "last lighthouse" (lobby), "last-lighthouse gimma" (Verdedigen) en "last-lighthouse story" (Story) drie losse experiences.

## Stappen

1. Ga naar de Creator Hub → **Creations** en open de experience van de lobby ("last lighthouse").
2. Kies links **Places** → **Add Place** (of "Create Place"). Maak twee nieuwe places: "Verdedigen" en "Story".
3. Open in Studio de place **last-lighthouse gimma** en kies **File → Publish to Roblox As...**. Kies de lobby-experience en daarin de nieuwe place "Verdedigen" (overschrijven).
4. Doe hetzelfde met **last-lighthouse story** → place "Story".
5. Kopieer bij elke place het place-id (Creator Hub → Places, of het getal in de link).
6. Vul de ids in `src/shared/Config/Places.luau` in: `lobbyPlaceId`, `defensePlaceId` en `storyPlaceId`.
7. Zet in de experience-instellingen (Creator Hub → **Configure** → Places/Permissions) het toestaan van teleports tussen places aan, als die optie er staat. Publiceer daarna de lobby opnieuw.

Open vanaf nu in Studio de places via de lobby-experience: Asset Manager → Places, of dubbelklik de place in de Creator Hub. Verbind daarna Rojo opnieuw met dezelfde poorten (34872 lobby, 34873 Verdedigen, 34874 Story).

## Testen

Teleporteren werkt niet in Studio. Test in de gepubliceerde game (Play op de website), met een vriend of een tweede account voor co-op.
