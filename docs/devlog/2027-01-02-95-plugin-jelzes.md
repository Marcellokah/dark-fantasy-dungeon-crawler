# Jelzés, ha a Godot-skillek hiányoznak (#95)
Dátum: 2027-01-02

**Mi készült el:** a `tools/doctor.mjs` és a munkamenet indulása szól, ha a godot-prompter plugin nincs telepítve, és megadja a javító parancsot. A beállítási útmutató mostantól felhasználói hatókörrel telepít.

**Miért így:** hat feladatban nem futottak le a kötelező skillek, és ez csak utólag derült ki. A plugin egy ideiglenes mappához volt telepítve, a sessionök viszont külön worktree-ben dolgoznak.

**Mit vett észre a QA, és hogyan javítottuk:** az új teszt a valódi repóban indította el az indító hookot, és ezzel olvasottnak jelölte a fejlesztő új patch notes sorait. Most külön ideiglenes repóban fut. Az üres útvonalú telepítés sem számít többé jónak, és a javító parancs szövegét is őrzi teszt.

**Ismert hiányok:** a telepítést a fejlesztőnek kell lefuttatnia, minden gépen egyszer. A jelzés a telepítési listát nézi, azt nem, hogy a plugin be is töltődött-e.

## Patch notes
- Internal: New sessions warn when the Godot skills are not installed.
