# A későbbre hagyott hiba bekerül a célfeladatba (#108)
Dátum: 2027-01-02

**Mi készült el:** ha egy kisebb hiba későbbi feladatra marad, a naplóban `deferred_to` mezőt kap. Az `automerge` a merge bekapcsolása előtt megjegyzésként beírja abba az issue-ba, kipipálható listaként. Kézzel: `node tools/defer.mjs <napló>`. A `/build` az issue megjegyzéseit is elolvassa.

**Miért így:** tizenegy naplóban 22 hiba maradt későbbre, és ezt csak a napló tudta, amit a következő feladat nem olvas. Az `automerge` minden PR-nél lefut, ezért a beírás nem felejthető el. Lezárt vagy nem létező célfeladatnál megáll, mert ott senki nem venné észre. Ha a hiba már be van írva, a lezárt feladat nem akadály.

**Mit vett észre a QA, és hogyan javítottuk:** az 1. kör elbukott.
- A `/build`-be írt parancs csak a megjegyzéseket mutatta, a feladat feltételeit nem.
- A repó nyilvános, ezért egy kívülálló megjegyzése is feladatnak számított volna. Most csak a közreműködőké számít.
- A GitHubot olvasó részt alig védte teszt. A pótlék most megjegyzi, amit beírtak, és hibát is tud adni.
- Az `automerge` hibás naplóból és lezárt PR-nél is írt volna. Most előbb ellenőriz.
- Ugyanazt a naplót egy futásban kétszer is beírta volna.
- A 2. kör után a `/build` parancsa a feladat felelősét és állapotát is mutatja, és a törölt napló tesztje valóban törlést vizsgál.

**Ismert hiányok:** ha egy naplóban átírják a hiba szövegét, az új szöveg is bekerül a régi mellé. A 74-es előtti naplók átadott hibáit nem írtuk be utólag.

## Patch notes
- Internal: Small bugs left for a later task are now written into that task. (#108)
