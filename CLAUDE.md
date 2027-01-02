# Dark fantasy dungeon crawler (munkacím)

Souls-szerű, kockás 3D világ festett, koszos pixelart textúrákkal, dinamikus fényekkel. Godot 4.8, típusos GDScript, Forward+.
Ketten fejlesztik. Az ötlet és a játékélmény megítélése az övék, a megvalósítás Claude-é.

## Munkamenet
`/idea` → `/plan` → `/build <issue>` (kód, QA, javítás, PR). Történethez `/story`, a folyamat javításához `/optimize`.
Kis, egyértelmű kérésnél nem kell `/idea` és `/plan`, de a QA és a dokumentáció akkor sem marad el.

## Szabályok
- Kreatív döntést (történet, hangulat, játékszabály, egyensúly) ne hozz meg csendben: kérdezz, vagy jelöld `JAVASLAT`-nak.
- Minden PR-hez issue tartozik, kis feladatnál is. Munka előtt hozd létre, és a PR címe `(#issue)`-val végződjön. `#0` nincs.
- A main ágra csak PR-rel kerül változás. Merge: `node tools/automerge.mjs <PR>`. A PR-t sosem te hagyod jóvá.
- Minden PR-t a `qa` és a `reviewer` agent néz át, kézi jóváhagyás nem kell. Az eredményt a `tools/review.mjs` rögzíti, új commit után újra. Ha csak a main frissült bele, és a PR saját fájljai nem változtak, nem kell új QA. Ember csak 3 sikertelen javítókör után dönt (`needs-human`).
- Tesztet ne törölj, ne hagyj ki és ne gyengíts azért, hogy zöld legyen. Hibajavításhoz előbb a hibát megfogó teszt készül.
- Csak azt mondd késznek, amit lefuttattál. Ha valami nem ellenőrizhető, írd le.
- Egy jelenetfájlt (`.tscn`) egyszerre csak egy ág módosít. Kezdés előtt nézd meg a nyitott PR-eket.
- `game/addons/` külső kód, ne módosítsd.

## Kód
- Kód, fájlnév, commit: angol. Dokumentáció és beszélgetés: magyar.
- `game/src/<terület>/` logika, `game/scenes/` jelenetek, `game/assets/` modellek és hangok, `game/tests/` a `src` tükörképe (`*_test.gd`).
- Minden változó, paraméter és visszatérés típusos. A hangolható érték `@export`, nem szám a kód közepén.
- A szabályok (sebzés, állóképesség, állapotok) jelenet nélkül is tesztelhetők legyenek.
- Commit: `feat|fix|docs|test|chore: rövid leírás (#issue)`.

## Látvány
- Festett, koszos felület: szabálytalan kövek, repedések, kopott faragás, kevés szín, durva képernyőpixelek. Zónánként más színek és fény. Oka: `docs/decisions/009-festett-pixelstilus.md`, a zónák: `docs/story/zones.md`.
- Kockás formák, egész képpontra illesztett méretek. Textúra: 16 képpont/méter a világon, 32 a szereplőkön (`JAVASLAT`).
- Textúraszűrés: nearest, sosem elmosott. A fény, árnyék és köd modern és dinamikus.
- Csak a stílus kockás: nincs bontás és építés, nincs voxelmotor. A harci szobák szabályokból épülnek, a bossterem és a pihenő kézzel tervezett (`docs/specs/008-room-generation.md`).
- Betű: Jacquard 12 csak nagy, rövid feliratra, Jersey 10 minden másra, a rácsuk többszörösein (`docs/decisions/005-betutipusok.md`).
- Dark fantasy: fakó színek, kevés fényforrás. Nem vidám, nem mesekönyvszerű.

## Parancsok
- `node tools/test.mjs` teljes teszt. Szűkítve: `--suite res://tests/<fájl>`
- `node tools/mutate.mjs <lista.json>` elkapják-e a tesztek a szándékosan elrontott kódot
- `node tools/screenshot.mjs --scene res://scenes/<x>.tscn` kép a `.qa/` mappába; adott pillanat és nézőpont: `--set Camera:flight=0.7`, `--camera x,y,z --look-at x,y,z`, `--fixed-fps 60`
- `node tools/assets.mjs crop|measure <kép>` részlet kinagyítása, átlagszín és fényesség (`--area x,y,szélesség,magasság`)
- `node tools/review.mjs <PR> --qa … --reviewer … --rounds … --report … --reviewed …` review rögzítése
- `node tools/risk.mjs --tests-only` gyengült-e teszt
- `node tools/check-docs.mjs --base main` dokumentáció
- `node tools/perf.mjs --scene res://scenes/<x>.tscn` betöltés, GPU-idő, FPS; egyedül fusson
- `node tools/doctor.mjs` hiányzó eszközök

## Dokumentáció
Minden PR-hez új fájl kell: `docs/devlog/`. Játékkódnál `docs/automation/log/` is. Sablonok: `_template` fájlok. A devlog `## Patch notes` része angol, a `node tools/patch-notes.mjs` ebből készít `PATCH_NOTES.md` fájlt.
Kánon: `docs/story/`. Döntések oka: `docs/decisions/`. Részletes folyamat: `README.md`.

## GodotPrompter
Új Godot-rendszer előtt (nem meglévő kód módosításakor) hívd meg az illő `godot-prompter:*` skillt. Subagentekre is érvényes. Ha az ottani folyamat ütközik az ittenivel, ez a fájl az erősebb.
