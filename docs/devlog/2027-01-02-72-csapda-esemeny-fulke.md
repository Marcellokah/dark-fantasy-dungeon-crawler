# Csapda, eseményajtó és titkos fülke elosztása (#72)
Dátum: 2027-01-02

**Mi készült el:** kiderül, melyik szobában van csapda és milyen, melyik harc után nyílik eseményajtó és mi van mögötte, és hol rejtőzik titkos fülke. Jelenet nélkül, a `game/src/run/` mappában. A [008-as specifikáció](../specs/008-room-generation.md) 15., 18. és 22. feltétele kész.

**Miért így:**
- Az események listája adat (`special_rules.tres`). A haldokló vándor addig nincs benne, amíg nincs megírva a története.
- A csapda a szobához tartozik, nem az ajtóhoz, ezért rossz választással sem lehet kikerülni vagy behúzni. A jelei a teremben lesznek (#83).
- **JAVASLAT:** a két csapdafajta egyformán gyakori (`closing_door_share`).
- **JAVASLAT:** közvetlenül az elit után ritkábban van csapda, ha más szoba is szóba jön (`after_elite_share`). Ott sosem nehéz az ajtó, ezért két sorrendnél a csapdák háromnegyede oda került volna. Most kb. 55%, mert két nehéz ajtó mellett csak ez a szoba marad.
- **JAVASLAT:** minden normál szoba 20% eséllyel rejthet fülkét, de területenként csak egy marad meg. Így a területek kb. 59%-ában van, egy futamban átlagosan kettőnél kevesebb.

**Mit vett észre a QA, és hogyan javítottuk:** az 1. körben mindkét átnézés PASS lett, apró hibákkal. A csapdák torlódtak az elit utáni szobában, most egyenletesebbek. A két csapdafajta aránya a kódban állt, most állítható. Nem volt teszt arra, hogy a fülkék és a csapdák helye egyenletes, és hogy egymástól függetlenek. A 2. kör is PASS. Két kódmegjegyzés többet állít a mértnél, ezt a #74 pontosítja.

**Ismert hiányok:** a játékban még semmi sem használja. A csapda működése a #76, az ajtó a #78, a jelek és a fülke látványa a #83 része. A fülkében most mindig parázs van, mert nincs megírt történet.

## Patch notes
- Internal: Ambushes, event doors and hidden niches get their places in a run; they do not appear in the game yet. (#72)
