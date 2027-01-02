# Menü: festett felület ferde elemekre és a menü színei (#59)
Dátum: 2027-01-02

**Mi készült el:** a festett felület elforgatott és nagyított elemekre is rákerül, szereplőkhöz 32 képpont/méterrel. Elkészült a menü színeinek adatfájlja (`game/assets/menu/campfire.tres`), és egy közös osztály (`MenuSurfaces`), amely ebből nyolc felületet fest: talaj, szikla, távoli kő, fa, acél, szövet, bőr, arany. A játékban ez még nem látszik, a #60, #61 és #62 használja majd.

**Miért így:**
- A `MenuLook` a zónák adatára (`ZoneLook`) épül, így a menü ugyanazzal a festővel készül, mint a zónák, és ugyanúgy megnevezi a hiányzó színt.
- Nagyított elemnél a kő lesz nagyobb, a képpont nem, ezért a katedrális is 16 képpont/méter marad.
- Az egyforma irányba fordított elemeken a textúra átfut, ahogy az egyenes kockákon.
- A kő, a köd és az ég színe a tesztek szerint sem lehet kékes. Így marad meg a zöldesszürke éjszaka.
- A színek `JAVASLAT` jelölésűek, a #60 képein lehet őket megítélni.

**Mit vett észre a QA, és hogyan javítottuk:** a QA-kör eredménye a review után kerül ide.

**Ismert hiányok:** a fém nem csillog külön, a szereplők anyagának fényét a #62 dönti el.

## Patch notes
- Internal: Painted surfaces work on turned blocks, and the menu has its own color set; nothing looks different yet.
