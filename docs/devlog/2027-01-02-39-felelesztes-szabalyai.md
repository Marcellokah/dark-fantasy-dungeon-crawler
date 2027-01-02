# A felélesztés szabályai (#39)
Dátum: 2027-01-02

**Mi készült el:** a földre kerülés, a 30 másodperces idő, a 3 másodperces felélesztés és a halmozódó életbüntetés szabályai, jelenet nélkül (`game/src/combat/revival.gd`). A számok a `RevivalRules` erőforrásban hangolhatók. A `Health` kapott egy `revive()` metódust. A játékban még nem látszik: a megjelenése a hálózattal együtt készül el.

**Miért így:** a büntetés egyetlen módosítóforrás a statisztikákon, minden felélesztés lecseréli, a pihenőszoba pedig egyszerűen leveszi. A más forrásból jövő százalékokkal összeadódik, ahogy a 002-es specifikáció írja: +15%-os étellel az első felélesztés után 120 helyett 114 a maximum.

Amire a specifikáció nem tért ki, ott a legegyszerűbb olvasat készült el:
- `JAVASLAT`: pontosan 30 másodpercnél a játékos meghal, kivéve, ha a társa abban a fizikai lépésben már nyomja a gombot. Ekkor a felélesztés végigmehet.
- `JAVASLAT`: megszakítás után a 30 másodperc onnan folytatódik, ahol megállt. Újabb földre kerüléskor elölről indul.
- `JAVASLAT`: ha a megütött társ végig nyomva tartja a gombot, nem kell újra lenyomnia. A 3 másodperc akkor indul újra, amikor már nem tántorog. Ezt a hívó kód adja meg, mert a szabály csak azt kapja meg, hogy a társ éppen segít-e.
- `JAVASLAT`: a felélesztett játékos legalább 1 élettel kel fel, és nem kap külön védettséget.

**Mit vett észre a QA, és hogyan javítottuk:** a QA és az átnézés kódhibát nem talált, 10 saját rontásukat mind elkapták a tesztek.

**Ismert hiányok:** nincs bekötve a játékosba. Nincs szabály arra, mi történik, ha mindkét játékos a földön van: most mindkettőnek külön telik az ideje.

## Patch notes
- Internal: Rules for reviving a fallen partner, not in the game yet.
