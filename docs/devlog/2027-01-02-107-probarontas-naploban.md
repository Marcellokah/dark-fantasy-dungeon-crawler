# A próbarontás eredménye a naplóban (#107)
Dátum: 2027-01-02

**Mi készült el:** a feladatnapló `trial_breaks` mezője megmutatja, hány szándékos hibával próbálta ki a fejlesztő a saját tesztjeit, és ebből hányat nem vettek észre elsőre. Ha nem volt ilyen próba, egy mondat indokolja. A `check-docs` hibát ad, ha a `game/src` változott, és az új naplóból ez hiányzik. Az `automation-stats` összesíti. Bekerült a második folyamatelemzés is.

**Miért így:** a #94 bevezette a próbarontást, de utána nem lehetett megmondani, hogy lefutott-e. Így az sem dönthető el, hogy használ-e. A régi naplók érvényesek maradnak.

**Mit vett észre a QA, és hogyan javítottuk:** a naplók leírása és mintája nem ismerte az új mezőt, a hibaüzenet pedig nem mondta meg, milyen hosszú indoklás kell. Három részletre nem volt teszt: a statisztika kiírására, a tört számra és a hibás naplóra. Az elemzés 15 későbbre hagyott hibát írt, valójában 22 volt.

**Ismert hiányok:** a számot a fejlesztő írja be, a valódiságát semmi nem ellenőrzi. Két apróságra nincs teszt: arra, hogy a statisztika csak a még nem elemzett naplókat összesíti, és a hibaüzenet 15 karakteres határára. A nyitott PR-eknek is pótolniuk kell a mezőt a következő ellenőrzésükhöz.

## Patch notes
- Internal: Task logs now show whether the developer's tests were tried against deliberate mistakes. (#107)
