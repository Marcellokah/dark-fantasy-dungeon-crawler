# Az ajtók ajánlata és a nehéz ajtó (#70)
Dátum: 2027-01-02

**Mi készült el:** kiderül, hány ajtó nyílik egy szoba előtt, és mit ígér mindegyik: páncél vagy rúna, melyik növény, nehéz-e, vagy melyik elit vár mögötte. Jelenet nélkül, a `game/src/run/` mappában. A [008-as specifikáció](../specs/008-room-generation.md) 4. és 5. feltétele kész.

**Miért így:**
- Ha a két ajtó egyforma lenne, csak az egyik növénye változik. Ha a tárgyat is újra sorsolnánk, 70 helyett kb. 67,5% lenne a páncél.
- **JAVASLAT:** ahol két nehéz ajtó is elfér, ott 50% eséllyel van kettő. A specifikáció csak annyit mond, hogy 1 vagy 2. Az arány a `door_rules.tres` fájlban állítható.
- A zóna elitjeit a hívó adja meg, mert elit még nincs a játékban.
- A #69-ből hiányzó két teszt is elkészült: a zónaajtók, illetve a kezdő zóna és az első sorrend függetlensége.

**Mit vett észre a QA, és hogyan javítottuk:** mindkét átnézés elsőre PASS lett. A QA 90 000 ajtópáron nem talált szabálysértést, de négy helyen hiányzott teszt: a szobák, a területek, a nehéz oldal és a növénycsere véletlenének függetlenségére. Ezeket a #71 pótolja.

**Ismert hiányok:** a játékban még semmi sem használja. Az ajtó modellje és a jelei a #78, a tényleges jutalom a #75 része. Az elit szoba ajtója nem mond tárgyat és növényt, mert a jutalma kötött.

## Patch notes
- Internal: The rules of the two doors, their rewards and hard rooms are ready; they do not appear in the game yet. (#70)
