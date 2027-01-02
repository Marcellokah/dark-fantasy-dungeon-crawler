# Külön zene- és effekthangerő (#114)
Dátum: 2027-01-02

**Mi készült el:** két új hangcsatorna, a Music és az Effects, mindkettő a fő hangerő alatt. A Settings képernyőn mindkettő saját csúszkát kapott, 0–100% között, 5%-os lépésekben. A menü hangjai az Effects csatornán szólnak.

**Miért így:** a csatornák a Godot saját elrendezésfájljában vannak (`default_bus_layout.tres`), így a szerkesztőben is hangolhatók. A régi beállításfájl fő hangereje megmarad, a két új érték 100%-ról indul.

**Mit vett észre a QA, és hogyan javítottuk:** hibát nem talált. A valódi menüt billentyűvel és egérrel is végigpróbálta, és mérte a csatornák hangszintjét.

**Ismert hiányok:** zene még nincs, ezért a Music csúszkának egyelőre nincs hallható hatása (#117).

## Patch notes
- New: Separate Music and Effects volume in the settings.
