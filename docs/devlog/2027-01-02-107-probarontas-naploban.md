# A próbarontás eredménye a naplóban (#107)
Dátum: 2027-01-02

**Mi készült el:** a feladatnapló `trial_breaks` mezője megmutatja, hány szándékos hibával próbálta ki a fejlesztő a saját tesztjeit, és ebből hányat nem vettek észre elsőre. Ha nem volt ilyen próba, egy mondat indokolja. A `check-docs` hibát ad, ha a `game/src` változott, és az új naplóból ez hiányzik. Az `automation-stats` összesíti. Bekerült a második folyamatelemzés is.

**Miért így:** a #94 bevezette a próbarontást, de utána nem lehetett megmondani, hogy lefutott-e. Így az sem dönthető el, hogy használ-e. A régi naplók érvényesek maradnak.

**Mit vett észre a QA, és hogyan javítottuk:** a review után kerül ide.

**Ismert hiányok:** a számot a fejlesztő írja be, a valódiságát semmi nem ellenőrzi. A nyitott PR-eknek is pótolniuk kell a mezőt a következő ellenőrzésükhöz.

## Patch notes
- Internal: Task logs now show whether the developer's tests were tried against deliberate mistakes. (#107)
