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

**Mit vett észre a QA, és hogyan javítottuk:** folyamatban.

**Ismert hiányok:**
- A játékban még nem látszik, a paladin (#41) és a harcterem (#43) köti be. Az egeret is a harcterem fogja be.
- Több ellenfélnél a legközelebbire kapcsol. Célváltás később lesz.
- A kamera sebességei (egér, kar, követés) becslések, játék közben kell beállítani.

## Patch notes
- Internal [visual]: The combat camera, lock-on and the keyboard, mouse and gamepad controls are ready; nothing uses them in the game yet.
