# A hangzás döntése (#113)
Dátum: 2027-01-02

**Mi készült el:** a hangok és a zene első körének [specifikációja](../specs/009-audio.md) és a [hangzás döntése](../decisions/011-hangzas.md). A feladatok: #113–#120 és a bővített #44.

**Miért így:** a projektgazda ritka zenét, dungeon synth stílust és támadásjelző hang nélküli harcot kért. Az első kör egy helyen, a harccal és a Gótikus kriptával próbálja ki az irányt, mielőtt a többi zóna hangot kap. Az `audio-design` skill nem kell, a telepített `godot-prompter:audio-system` elég.

**Mit vett észre a QA, és hogyan javítottuk:** még nem futott.

**Ismert hiányok:** hang még nincs a játékban. A 001-es specifikáció a csúszkákkal (#114) és a menüzenével (#117) együtt változik.

## Patch notes
- Internal: The direction of sound and music is decided: rare dungeon synth music and real, gritty effects.
