# Nehézségi pontok és az ellenfelek összeállítása (#71)
Dátum: 2027-01-02

**Mi készült el:** minden harci szoba pontokat kap, és abból vásárol ellenfelet. Kiderül, hányan vannak, milyen csoportokban, és mennyi XP meg parázs jár értük, egy és két játékosnál. Jelenet nélkül, a `game/src/rooms/` mappában. A [008-as specifikáció](../specs/008-room-generation.md) 7. és 8. feltétele kész.

**Miért így:**
- A ponttáblázat a `encounter_rules.tres` fájlban állítható. Az ellenfélfajta csak egy név és egy ár, így új ellenfélhez nem kell kód.
- Az ellenfelek ára mindig pontosan kiadja a szoba pontjait. Előbb a létszám dől el, utána a fajták.
- **JAVASLAT:** egy szobában legfeljebb 4 csoport van, az elittel együtt, mert kisebb teremben több nem biztos, hogy elfér 10 méterre egymástól. Ezt a #74 méri ki.
- **JAVASLAT:** az elit a kísérőitől külön áll, így egyedül is kicsalható. Nincs a listában, és külön jár érte a jutalom.
- A #70-ből hiányzó tesztek is elkészültek: a szobák, a területek, a nehéz jel és a növénycsere függetlensége.

**Mit vett észre a QA, és hogyan javítottuk:** mindkét átnézés elsőre PASS lett, apró hibákkal, amelyeket javítottunk. Elit szobában az elittel együtt 5 csoport is lehetett, most legfeljebb 4. Hiányzott teszt arra, hogy minden csoportméret és nyitó ellenfél előfordul, és hogy a kész szoba jutalma jól oszlik el. A 2. kör is PASS. Egy teszthiányt a #73 pótol: a csoportok felosztásának véletlenjét semmi sem védi.

**Ismert hiányok:**
- A játékban még semmi sem használja. A tesztek próbabábukkal futnak, mert csak a kardos csontváz van meg, és annak sincs még ára.
- Ha egy zóna ellenfeleiből nem rakható ki a pontszám, hiba kerül a naplóba, és a szoba ellenfél nélkül marad. A 008-as szerint ilyen zónában nem szabad generálni.

## Patch notes
- Internal: Rooms can choose their enemies from a difficulty budget; it does not appear in the game yet. (#71)
