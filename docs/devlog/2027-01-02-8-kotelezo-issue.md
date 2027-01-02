# Issue nélküli PR nem mehet be (#8)
Dátum: 2027-01-02

**Mi készült el:** a `human-gate` elbukik, ha a PR címe nem hivatkozik létező issue-ra. A devlog és a feladatnapló fájlnevében sem fogadjuk el a `0`-t. A főmenühöz utólag készült issue (#6).

**Miért így:** az első öt PR issue nélkül készült, mert a szabályt semmi nem ellenőrizte. A kapu a main ág kódjával fut, ezért egy PR nem kapcsolhatja ki magának. A dokumentációs ellenőrzés már helyben, a PR megnyitása előtt szól.

**Mit vett észre a QA, és hogyan javítottuk:** egy jó bejegyzés mellett a `0`-s is átment, a napló tartalmát nem néztük, a kapu bekötését pedig nem fedte teszt. Mindhárom javítva, teszttel. Az áttekintés szerint címátírás után a régi zöld jelzés 10–20 másodpercig élt, ezért a kapu már a CI indulásakor is lefut.

**Ismert hiányok:** a kapu új szabálya csak a merge után lép életbe, éles PR-en csak akkor próbálható ki. Ha egy issue-t törölnek, a rá hivatkozó nyitott PR megáll.
