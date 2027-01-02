# Próbarontás már a fejlesztés végén (#94)
Dátum: 2027-01-02

**Mi készült el:** a `/build` játékkódnál már a QA előtt kéri, hogy a fejlesztő szándékosan elrontott kóddal próbálja ki a saját tesztjeit. Bekerült az első elemzés jelentése is: [2027-01-02](../automation/optimize/2027-01-02.md).

**Miért így:** a gyenge teszt volt a leggyakoribb hiba, 54 eset 22 naplóban, és szinte mindig csak a QA vette észre. Az eszköz már megvolt, csak a fejlesztés lépései közül hiányzott. A QA továbbra is saját rontásokat készít, így a két ellenőrzés független marad.

**Mit vett észre a QA, és hogyan javítottuk:** az első változat nem adott kivételt a csak képen látható feltételekre, és a listából kivett rontásnak nem maradt nyoma. Mindkettő bekerült. A jelentés négy pontatlan mondatát is javítottuk.

**Ismert hiányok:** hogy tényleg kevesebb lesz-e a gyenge teszt, azt a következő elemzés méri. Ára feladatonként néhány perc gépidő.

## Patch notes
- Internal: Developers now try their own tests on purposely broken code before the independent check.
