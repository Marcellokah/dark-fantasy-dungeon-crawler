# A katedrális csarnoka (#148)
Dátum: 2027-01-02

**Mi készült el:** a hub csarnoka bejárható a paladinnal (`game/scenes/hub/hub.tscn`, `game/src/hub/`). A kaputól az akna pereméig egyenes, 20 méteres út vezet. Az út mellett áll a kovácsműhely, az oltár, a próbabábu, a négy hős térdelőhelye és a tíz kampó az emléktárgyaknak. A [011-es specifikáció](../specs/011-hub.md) 15. és 19. feltétele kész.

**Miért így:**
- A csarnok a zónák közös építőjére (`ZoneBuilder`) épül, így ugyanaz a kő, fény és köd, csak az alaprajza saját. Az építő annyit változott, hogy a `glow_box` visszaadja, amit készített: a gyertyalángokat így lehet számolni.
- Az állomások helyét a jelenetben lévő jelölők adják, ezért a #151 ugyanoda teheti a hősöket és a bábut.
- Az oszlopok úgy állnak, hogy a kapuból minden állomás és kampó látszódjon.
- Az akna peremének nyílását rács zárja el (`LiftGate`), amíg a #151 be nem köti a liftet.
- **JAVASLAT:** tizenkét gyertya ég alapból, emléktárgyanként öttel több. Minden láng 28 fokban az akna felé hajlik.
- **JAVASLAT:** az aknából hideg, kékes fény és pára jön. Az oltár csupasz kő, kialudt gyertyákkal, hogy ne hasonlítson a mélység véroltárára.

**Mit vett észre a QA, és hogyan javítottuk:** az 1. kör mindkét oldalról PASS volt, de a QA próbarontásai teszthiányokat találtak. Nem derült volna ki, ha a kamera nincs bekötve, ha a kampók egymásra csúsznak, ha a moraj elnémul, vagy ha át lehet sétálni egy oszlopon vagy az oltáron. Mindegyikre készült teszt. Fejlesztés közben az egyperces bejárás terhelt gépen néha elakadt egy sarkon. Az első javítása után viszont már nem vette észre, ha hiányzik az akna egyik pereme, ezért egy külön teszt félméterenként megnyomja a peremet és a falakat.

**Eldöntendő:** a kapuhoz legközelebbi négy kampó szabadon látszik a kapuból, de az induló képen nincs rajta, csak ha a játékos oldalra fordul. Ha mind a tíznek rögtön látszania kell, a kampókat át kell rendezni.

**Teljesítmény:** mind a 62 gyertyával, 1920×1080-ban, AMD Radeon 680M-en, 2700 képkockán át mérve 80 FPS, a GPU-idő közepe 10,5 ms. A kamera közben a kapunál állt. Az izzó kovácstűz és az égő oltár még nincs kész, ezért a mérést a #151-ben meg kell ismételni.

**Ismert hiányok:** a játékból még nem lehet ide jutni, ez a #151 része. A hősök, a lift, a két képernyő és az emléktárgyak sincsenek bekötve, a bábu még nem üthető. Az akna moraja helyettesítő, kiszámolt hang. A színeket, a fényt és a hangzást csak képen és játszva lehet megítélni, ezekre nincs teszt.

## Patch notes
- Internal: [visual] The candlelit hall of the cathedral can be walked through, from the gate to the shaft; the game does not lead there yet. (#148)
