# Növények, főzés, ételek és italok (#14)
Dátum: 2027-01-02

**Mi készült el:** a [002-es specifikáció](../specs/002-progression.md) 14., 15., 16. és 23. feltételének szabályai, valamint a növények, ételek és italok angol neve (22.), jelenet nélkül, a `game/src/brewing/` mappában: az 5 növény adata, az erszény, a 4 helyes öv, a főzés és az evés, a hatások ideje és az 1 másodperces, megszakítható ivás. A `Health` új `heal()` függvényt kapott.

**Miért így:**
- Egy növény egy adatfájl a `plants/` mappában, minden szám ott vagy a `brewing_rules.tres` fájlban hangolható.
- A gyógyulás mindig az italtól eltelt teljes időből számolódik, nem lépésenként kerekítve, ezért a képkockaszám nem változtat rajta. Az ivás vége a lépésen belülre is eshet, a maradék idő már a hatásból megy le.
- A főzés és az evés visszautasításának oka van (`Cooking.Problem`), hogy a pihenőszoba képernyője ki tudja írni.
- Ha a kiválasztott ital elfogy, a következő fajta lesz kiválasztva, ahogy a [010-es specifikáció](../specs/010-hud.md) kéri.
- **JAVASLAT:** a specifikációban csak a növények és a gyógyital neve szerepel. A többi ital és étel neve a növényéből készült: „Ashroot Potion”, „Bloodmoss Food”.
- **JAVASLAT:** minden ital külön övhelyet foglal, az egyformák is.
- **JAVASLAT:** a gyógyítás a megiváskori legnagyobb élet 40%-a, lefelé kerekítve. A gyógyulás közben ivott második gyógyital az elsőt újraindítja, a hátralévő része elvész.
- **JAVASLAT:** a halál a folyamatban lévő gyógyulást leállítja.
- **JAVASLAT:** ugyanannak a növénynek az étele és az itala összeadódik (hamugyökér: +35% sebzés).
- **JAVASLAT:** a ködfűből készült étel csak a legnagyobb állóképességet növeli, a jelenlegit nem, az magától feltöltődik.

**Mit vett észre a QA, és hogyan javítottuk:** a QA és az átnézés elsőre átengedte. Egy apróság a #16-ra maradt: ivás közben semmi nem méri, hogy a gyógyulás megáll a maximumnál (a végén igen). A 23. feltétel parázsos része (58/108) a #16-ban készül el.

**Próbarontások:** 48 szándékos hibából egyet nem vettek észre elsőre a tesztek: más fajta ital elfogyása elvihette a kiválasztást. Erre a teszt ki lett egészítve. Egy további rontás ártalmatlannak bizonyult, ezért kikerült a listából: ha az `advance()` nem nézi meg újra, hogy tart-e még az ivás, a megszakított ital akkor sem hat, mert üres italt az öv nem ad ki.

**Ismert hiányok:** a játékban még semmi sem használja. Az erszény és az öv futamhoz kötése, valamint az ételek megszűnése a pihenőbe lépéskor (`FoodEffects.wear_off()`) a #16, a képernyő a #18 része. Ütéskor az ivást a harcnak kell megszakítania (`Drinking.interrupt()`). Skillek még nincsenek, ezért a holdbogyó itala csak jelet küld (`skills_readied`).

## Patch notes
- Internal: The rules of the five plants are ready: cooking food, brewing potions, the potion belt and drinking; they do not appear in the game yet. (#14)
