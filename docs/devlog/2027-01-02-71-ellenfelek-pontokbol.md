# Nehézségi pontok és az ellenfelek összeállítása (#71)
Dátum: 2027-01-02

**Mi készült el:** minden harci szoba pontokat kap, és abból vásárol ellenfelet. Kiderül, hányan vannak, milyen csoportokban, és mennyi XP meg parázs jár értük, egy és két játékosnál. Jelenet nélkül, a `game/src/rooms/` mappában. A [008-as specifikáció](../specs/008-room-generation.md) 7. és 8. feltétele kész.

**Miért így:**
- A ponttáblázat a `encounter_rules.tres` fájlban állítható. Az ellenfélfajta csak egy név és egy ár, így új ellenfélhez nem kell kód.
- Az ellenfelek ára mindig pontosan kiadja a szoba pontjait. Előbb a létszám dől el, utána a fajták.
- **JAVASLAT:** egy szobában legfeljebb 4 csoport van, mert több nem férne el 10 méterre egymástól.
- Az elit nincs a listában, külön áll, és külön jár érte a jutalom.
- A #70-ből hiányzó tesztek is elkészültek: a szobák, a területek, a nehéz jel és a növénycsere függetlensége.

**Mit vett észre a QA, és hogyan javítottuk:** az átnézés még nem futott le.

**Ismert hiányok:**
- A játékban még semmi sem használja. A tesztek próbabábukkal futnak, mert csak a kardos csontváz van meg, és annak sincs még ára.
- Ha egy zóna ellenfeleiből nem rakható ki a pontszám, hiba kerül a naplóba, és a szoba ellenfél nélkül marad. A 008-as szerint ilyen zónában nem szabad generálni.

## Patch notes
- Internal: Rooms can choose their enemies from a difficulty budget; it does not appear in the game yet. (#71)
