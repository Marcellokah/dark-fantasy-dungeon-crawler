---
name: story
description: A forgatókönyv és a játékvilág írása, bővítése és ellentmondás-ellenőrzése. Akkor használd, ha történetről, szereplőről, helyszínről, párbeszédről vagy lore-ról van szó.
argument-hint: [ötlet | check]
---
Kérés: $ARGUMENTS

1. Olvasd el: `docs/story/bible.md`, az érintett fejezet és szereplők, `docs/story/open-questions.md`.
2. Kérdezz vissza (legfeljebb 4 kérdés): mit érezzen a játékos, mit tud meg, mi marad titok.
3. Írd meg a jelenetet a `docs/story/script/_template.md` szerint. Azonosító: `CH01-S03`. Kiadott azonosítót ne számozz át.
4. Amit nem a felhasználó mondott, az elé `**JAVASLAT:**` kerül. Csak kifejezett jóváhagyás után vedd le a jelölést: onnantól kánon.
5. Ellentmondást ne oldj fel csendben. Vedd fel az `open-questions.md` fájlba, és kérdezz rá.
6. `node tools/check-docs.mjs`, devlog bejegyzés, PR.

Souls-szerű történetmesélés: kevés kimondott magyarázat, a világ a helyszínekből, tárgyleírásokból és töredékekből áll össze. Minden jelenetnél írd le, hogyan jelenik meg a játékban, ne csak azt, mi történik.

`check`: a teljes `docs/story/` átnézése. Ellentmondások, elvarratlan szálak, jóváhagyásra váró javaslatok, és mely jeleneteknek nincs még specifikációja.
