# Tartós fejlődés mentése (#15)
Dátum: 2027-01-02

**Mi készült el:** a négy karakter XP-je és skilljei, a fegyverek és a bossanyag bekerül az egyetlen mentésbe, minden szerzéskor és vásárláskor azonnal. A `SaveGame.load_progress()` egy `LastingProgress` objektumot ad, amely magát menti. A [002-es specifikáció](../specs/002-progression.md) 1. feltételéből az XP és a bossanyag megmaradása kész, a többi elvesztése a #16 feladata.

**Miért így:**
- A mentés 2-es verziójú. Az 1-es verzióból a pálya megmarad, a fejlődés üresen indul. A régi fájl betöltéskor nem változik, csak az első szerzéskor íródik át.
- A mentés egészben sérültnek számít, ha bármelyik része az, és a futó játék sem írja felül. Csak a New Game cseréli le, mint eddig.
- Ha az írás nem sikerül, a régi mentés megmarad, a `save_failed` jelzés szól, és a szerzemény a memóriában marad. A következő változás vagy a `save_now()` újra megpróbálja.
- **JAVASLAT:** ha később drágul egy skill vagy változik az XP-görbe, és egy karakter többet költött, mint amennyi most járna neki, akkor az XP-je megmarad, és minden skillpontját visszakapja újraosztásra. A többi karakter és a fegyverek nem változnak. A fegyverek ára nem okoz ilyet, mert ott a maradék anyag van elmentve.
- **JAVASLAT:** ha egy karakter hiányzik a mentésből, üresen indul, ahogy a hiányzó kezdő fegyver is. Így egy később hozzáadott karakter nem teszi olvashatatlanná a régi mentést. Az ismeretlen karakter viszont sérülésnek számít.
- A #11-ből maradt két apróság is kész. A fegyverek listája csak a karakterek adataiban van, a `weapon_rules.tres` onnan veszi, és teszt őrzi, hogy egyeznek. A mentett egész számokat egy közös függvény (`SavedNumber.whole`) olvassa, a 2^53 fölötti számot mindenhol visszautasítja.

**Mit vett észre a QA, és hogyan javítottuk:**
- Az átnézés folyamatban van.

**Ismert hiányok:**
- A játékban még semmi sem szerez XP-t vagy bossanyagot, és a sikertelen mentést egyik képernyő sem írja ki. Ez a #16 és a #19 feladata.
- A játékos nem kap üzenetet, ha egy árváltozás miatt visszakapta a pontjait.
- Ha egy karakter, fegyver vagy skill kikerül a játékból, vagy csökken a skillek száma vagy a legnagyobb fegyverszint, a régi mentés sérültnek számít. Ilyen változáshoz új mentési verzió és átalakítás kell.
- Ha a mentett pálya jelenetfájlját átnevezik, a mentés sérültnek számít, mint eddig. Most már a fejlődés is benne van, ezért átnevezéskor erre figyelni kell.
- A valóban megtelt lemezt nem lehetett kipróbálni. A teszt egy nem írható és egy félbemaradt ideiglenes fájllal ellenőrzi ugyanezt.

## Patch notes
- Internal: The save file now keeps XP, skills, weapons and Boss Essence; the game does not hand them out yet. Old saves still work. (#15)
