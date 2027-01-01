# 001: Godot 4 a motor
Dátum: 2027-01-01 · Döntötte: a projektgazda

**Helyzet:** A fejlesztést Claude végzi, ketten dolgoznak egy repóban, és minden változást automatikusan kell tesztelni.

**Döntés:** Godot 4.8, GDScript, Forward+ renderelő.

**Elvetett lehetőségek és okuk:** Az Unreal Engine 5 fényei erősebbek, de a pályái és Blueprintjei binárisak, a CI-hoz saját gép kellene. A Unity CI-jához licenckezelés kell, és a jelenetei nehezebben egyesíthetők.

**Következmény:** Claude közvetlenül írja a jeleneteket, és a CI ingyenes gépen is fut. A csúcsminőségű fényekért többet kell dolgozni.
