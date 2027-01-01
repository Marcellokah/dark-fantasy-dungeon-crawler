---
name: idea
description: Játékötletből interjúval specifikációt készít. Akkor használd, ha a felhasználó új funkciót, mechanikát vagy tartalmat vet fel.
argument-hint: [ötlet]
---
Ötlet: $ARGUMENTS

1. Olvasd el, ami kapcsolódik: `docs/specs/`, `docs/decisions/`, `docs/story/bible.md`.
2. Kérdezz, körönként legfeljebb 4 kérdést, AskUserQuestion eszközzel. Csak azt, ami megváltoztatja az eredményt: mit él át a játékos, mikor jó és mikor bosszantó, mi a hatókör, mivel ütközik. Mindig legyen ajánlott válasz. Technikai kérdést ne tegyél fel, azt te döntöd el.
3. Ha már nem marad lényeges kérdés, írd meg a specifikációt a `docs/specs/_template.md` alapján: `docs/specs/NNN-<name>.md`.
   - Az elfogadási feltételek ellenőrizhetők legyenek: bemenet, majd várt eredmény számokkal.
   - Amit te találtál ki, `JAVASLAT` jelölést kap.
   - Ami csak játszva ítélhető meg, az „Emberi próba” alá kerül.
4. Mutasd be röviden, és kérj jóváhagyást. Utána `Állapot: jóváhagyva`. Következő lépés: `/plan NNN`.

Kódot itt ne írj.
