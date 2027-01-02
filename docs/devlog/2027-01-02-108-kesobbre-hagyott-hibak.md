# A későbbre hagyott hiba bekerül a célfeladatba (#108)
Dátum: 2027-01-02

**Mi készült el:** ha egy kisebb hiba későbbi feladatra marad, a naplóban `deferred_to` mezőt kap. Az `automerge` a merge bekapcsolása előtt megjegyzésként beírja abba az issue-ba, kipipálható listaként. Kézzel: `node tools/defer.mjs <napló>`. A `/build` az issue megjegyzéseit is elolvassa.

**Miért így:** hét naplóban 15 hiba maradt későbbre, és ezt csak a napló tudta, amit a következő feladat nem olvas. Az `automerge` minden PR-nél lefut, ezért a beírás nem felejthető el. Lezárt vagy nem létező célfeladatnál megáll, mert ott senki nem venné észre.

**Mit vett észre a QA, és hogyan javítottuk:** a review után kerül ide.

**Ismert hiányok:** ha egy naplóban átírják a hiba szövegét, az új szöveg is bekerül a régi mellé. A 74-es előtti naplók átadott hibáit nem írtuk be utólag.

## Patch notes
- Internal: Small bugs left for a later task are now written into that task. (#108)
