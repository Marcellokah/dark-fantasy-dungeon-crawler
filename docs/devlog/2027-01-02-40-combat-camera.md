# Kamera, célkövetés és irányítás (#40)
Dátum: 2027-01-02

**Mi készült el:**
- Hátulról, 4 méterről követő kamera (`game/scenes/combat/combat_camera.tscn`). Falnál azonnal közelebb jön, és fokozatosan megy vissza.
- Célkövetés 15 méteren belül, látható ellenfélre. Elenged 20 méternél távolabb, 1 másodpercnél hosszabb takarásnál, gombnyomásra, és ha az ellenfél meghal.
- A harc teljes irányítása billentyűzettel, egérrel és kontrollerrel (`game/project.godot`).
- Két fizikai réteg neve: `world` (falak, padló) és `characters`.

**Miért így:**
- A kamera maga vizsgálja a falat minden képkockában. A Godot `SpringArm3D` eleme csak fizikai lépésenként frissül, így gyors fordulásnál egy pillanatra átlátnánk a falon.
- Célkövetésnél 20 fokkal oldalról néz (`JAVASLAT`). Pontosan hátulról a játékos eltakarta a közeli ellenfelet, és nem látszottak az ütései.
- Ha a fal 1 méternél közelebb szorítja, a játékos alakja eltűnik (`JAVASLAT`), különben kitöltené a képet.
- Célkövetés közben az egér és a jobb kar nem forgat (`JAVASLAT`).

**Mit vett észre a QA, és hogyan javítottuk:** az 1. kör nem ment át.
- Ha a játékos 25 centinél közelebb volt a falhoz, vagy a mennyezet nagyon alacsony volt, a kamera átment rajta. Ilyenkor most kisebb helyet hagy a falnál, és ha az sem fér el, a fejnél marad.
- A tesztek nem vették volna észre, ha a célkövetés frissítése kimarad a játékból. Most valódi képkockákkal is ellenőrizzük.

**Ismert hiányok:**
- A játékban még nem látszik, a paladin (#41) és a harcterem (#43) köti be. Az egeret is a harcterem fogja be.
- 60 FPS fölött a játékos remeghet a képen, amíg a fizikai interpoláció nincs bekapcsolva. A harcteremben (#43) kell bekapcsolni, mert az egész projektre állítva a menü kameráját is érintené.
- Célkövetésnél a kamera dőlése állandó. 4 méteres szintkülönbségnél a közeli ellenfél kicsúszhat a képből, sík teremben nem.
- Ha a játékos középpontja 26 centinél közelebb kerül a falhoz, a kamera egy pillanatra a fejhez ugorhat. A paladin (#41) ütközőteste ezért legalább 30 cm sugarú legyen.
- Bekapcsolt fizikai interpolációnál a `snap_behind()` áthelyezés után a régi helyről siklik át, és az interpolációt teszt sem védi. A #43 előtt javítani kell.
- Semmilyen teszt nem védi, hogy a kamera a játékos mozgása után frissüljön (#41).
- Több ellenfélnél a legközelebbire kapcsol. Célváltás később lesz.
- A kamera sebességei (egér, kar, követés) becslések, játék közben kell beállítani.

## Patch notes
- Internal [visual]: The combat camera, lock-on and the keyboard, mouse and gamepad controls are ready; nothing uses them in the game yet.
