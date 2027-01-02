# A hub emlékezete (#145)
Dátum: 2027-01-02

**Mi készült el:** a legutóbbi hős, hősönként a legutóbbi fegyver és a legyőzött bossok emléktárgyai bekerültek a meglévő mentésbe. Kész az is, mikor izzik a kovácstűz, mikor ég az oltár, és hány gyertya ég a csarnokban. A [011-es specifikáció](../specs/011-hub.md) 8. és 9. feltétele, valamint a 7., 11. és 12. feltételből a mentett adat és a szám. Jelenet nincs, a látvány a #151 feladata.

**Miért így:**
- A `LastingProgress` új `hub` része (`HubMemory`) ugyanúgy mentődik, mint az XP és a bossanyag: változáskor azonnal, a futó játékban a képkocka végén. Egy boss XP-je, anyaga és emléktárgya így egyetlen írás, és az azonnali kilépés sem veszíti el.
- A mentés verziója maradt 2. Ha a `hub` rész hiányzik, a csarnok úgy indul, mint az első napon, és minden más megmarad.
- **JAVASLAT:** ha a mentésben ismeretlen hős, fegyver vagy zóna, zárolt fegyver, vagy más hős fegyvere van, akkor az olyan, mintha sosem választották vagy győzték volna le. Egy átnevezett zóna miatt nem veszhet el az összes XP. A rossz típusú adat viszont sérülésnek számít, mint a mentés többi részénél.
- **JAVASLAT:** egy fegyver feloldása nem választja ki magától az új fegyvert, ahogy a skillváltozat megvétele sem vált át.
- A zónák, a kezdő hős és a gyertyák száma a `hub_rules.tres` fájlban hangolható. Az emléktárgyak helye a zónák sorrendje szerint kötött, nem a győzelmek sorrendje szerint.

**Mit vett észre a QA, és hogyan javítottuk:**
- Az átnézés nem talált hibát. A #151-nek szóló tudnivalókat a bekötésnél vesszük figyelembe: a választott hőst csak sikeres váltás után szabad menteni, és a visszautasított hős helyére a kezdő hős kerüljön.

**Ismert hiányok:**
- A játékban még semmi sem hívja ezt a logikát. A `HubMemory.defeat_boss()` hívása a boss halálakor a futam feladata, a kardos csontváznál nem szabad meghívni.
- Azt, hogy egy hős elkészült-e, a #147 `HubHeroes` osztálya tudja, a mentés nem. Ha egy kézzel átírt mentésben még nem játszható hős áll, a `HubHeroes.choose()` visszautasítja. A #151-nek ilyenkor a `HubRules.first_hero` hőst kell adnia.
- Ha egy zóna fájlját átnevezik, az emléktárgya a következő mentéskor elvész. Ehhez átalakítás kell.
- A Fekete nap is kapott helyet a falon, mert a specifikáció 10 helyet kér, de bosst még nem ír le ott a kánon.

## Patch notes
- Internal: The save file now remembers your last hero, each hero's last weapon and the bosses you have defeated; the Hub that shows them is not in the game yet. Old saves still work. (#145)
