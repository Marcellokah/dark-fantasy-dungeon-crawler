# Tartós fejlődés mentése (#15)
Dátum: 2027-01-02

**Mi készült el:** a négy karakter XP-je és skilljei, a fegyverek és a bossanyag bekerül az egyetlen mentésbe, minden szerzéskor és vásárláskor, legkésőbb a képkocka végén. A `SaveGame.load_progress()` egy `LastingProgress` objektumot ad, amely magát menti. A [002-es specifikáció](../specs/002-progression.md) 1. feltételéből az XP és a bossanyag megmaradása kész, a többi elvesztése a #16 feladata.

**Miért így:**
- A mentés 2-es verziójú. Az 1-es verzióból a pálya megmarad, a fejlődés üresen indul. A régi fájl betöltéskor nem változik, csak az első szerzéskor íródik át.
- A mentés egészben sérültnek számít, ha bármelyik része az, és a futó játék sem írja felül. Csak a New Game cseréli le, mint eddig.
- Mentéskor a régi fájl előbb `.bak` néven félrekerül, aztán kerül a helyére az új, végül a `.bak` törlődik. Ha a játék közben leáll, és nincs `save.json`, akkor a `.bak` számít a mentésnek. A `.tmp` sosem, mert egy sikertelen New Game üres fejlődése is lehet benne.
- A futó játéknak a `load_progress(true)` hívás kell: ekkor egy képkocka összes változása egyetlen írással megy ki a képkocka végén, akkor is, ha a játék éppen kilép. Olvasás előtt a `SaveGame` kiírja, ami még vár. A paraméter nélküli hívás minden változást külön és azonnal ír, a korábbi tesztek ezt rögzítik.
- New Game után a korábban betöltött fejlődés már nem írhat a mentésbe.
- Ha az írás nem sikerül, a régi mentés megmarad, a `save_failed` jelzés szól, és a szerzemény a memóriában marad. A következő változás vagy a `save_now()` újra megpróbálja.
- **JAVASLAT:** ha később drágul egy skill vagy változik az XP-görbe, és egy karakter többet költött, mint amennyi most járna neki, akkor az XP-je megmarad, és minden skillpontját visszakapja újraosztásra. A többi karakter és a fegyverek nem változnak. A fegyverek ára nem okoz ilyet, mert ott a maradék anyag van elmentve.
- **JAVASLAT:** ha egy karakter hiányzik a mentésből, üresen indul, ahogy a hiányzó kezdő fegyver is. Így egy később hozzáadott karakter nem teszi olvashatatlanná a régi mentést. Az ismeretlen karakter viszont sérülésnek számít.
- A #11-ből maradt két apróság is kész. A fegyverek listája csak a karakterek adataiban van, a `weapon_rules.tres` onnan veszi. Az azonosítókat a `weapon_collection_test.gd` kiírt listája őrzi. A mentett egész számokat egy közös függvény (`SavedNumber.whole`) olvassa, a 2^53 fölötti számot mindenhol visszautasítja.

**Mit vett észre a QA, és hogyan javítottuk:**
- Windowson a mentés eltűnt, ha az ideiglenes fájl közben nyitva volt, vagy a játék az átnevezés közben állt le. Ezt oldja meg a `.bak`.
- Minden változás külön fájlírás volt, egy bossnál kettő is. Most képkockánként egy.
- Egy New Game előtt betöltött fejlődés visszaírta a régi állást az új játék fölé. Most hibát kap.
- A fegyverlisták tesztje ugyanazt az adatot hasonlította önmagához. A valódi őr a `weapon_collection_test.gd`: egy elírt azonosítóra elbukik.
- A 2. kör hibátlan volt, három apróság a #79-re maradt: két egyszerre élő fejlődés-objektum felülírhatja egymást, a fegyverlista tesztje még önmagával hasonlít, és írásvédett mentésfájl után az írás hibát ad.

**Ismert hiányok:**
- A fájlírás a fő szálon maradt. Egy bossjutalom (XP és bossanyag) mentése 100 mérésből mediánban 4–5 ms, legfeljebb 10–12 ms, a javítás előtt 9–24 ms és 25–69 ms volt (három-három futás, közben más is használta a gépet). Lassú lemezen ez akadás lehet. Háttérszálnál a sorrendet, az olvasást és a kilépést is össze kellene hangolni, ezért ez most kimaradt.
- Ha a játék összeomlik, az éppen futó képkocka szerzeménye elvész. Rendes kilépésnél nem.
- A #16-nak a `load_progress(true)` hívást kell használnia, különben minden változás külön írás marad.
- A játékban még semmi sem szerez XP-t vagy bossanyagot, és a sikertelen mentést egyik képernyő sem írja ki. Ez a #16 és a #19 feladata.
- A játékos nem kap üzenetet, ha egy árváltozás miatt visszakapta a pontjait.
- Ha egy karakter, fegyver vagy skill kikerül a játékból, vagy csökken a skillek száma vagy a legnagyobb fegyverszint, a régi mentés sérültnek számít. Ilyen változáshoz új mentési verzió és átalakítás kell.
- Ha a mentett pálya jelenetfájlját átnevezik, a mentés sérültnek számít, mint eddig. Most már a fejlődés is benne van, ezért átnevezéskor erre figyelni kell.
- A valóban megtelt lemezt nem lehetett kipróbálni. A teszt egy nem írható és egy félbemaradt ideiglenes fájllal ellenőrzi ugyanezt.

## Patch notes
- Internal: The save file now keeps XP, skills, weapons and Boss Essence; the game does not hand them out yet. Old saves still work. (#15)
