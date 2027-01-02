# 004: A másik hét zóna látványa
Állapot: `JAVASLAT`, a projektgazda utólag nézi át
Jelenetek: game/scenes/zones/ alatt sunken_canals, hungry_kitchens, burnt_library, frozen_prison, blind_mine, root_heart, black_sun

## Mit él át a játékos
Minden zónában van legalább egy dolog, amit sehol máshol nem lát: víz, kemence, égő könyvespolc, jégbe fagyott rab, kristály, lüktető gyökér vagy fekete nap. Az alapok: [003](003-zone-look.md), [zónák](../story/zones.md).

## Szabályok
- A tereptárgyak külön elemek (`game/src/zones/features/`), a zóna adatfájlja sorolja fel őket. Egy elem több zónában is használható.
- A nagy tereptárgyaknak van ütközése. A terem közepe minden zónában szabad.
- Ezek a látvány elemei: a víz még nem lassít, a tűz még nem sebez.

| Zóna | Saját elemek | Fény |
|---|---|---|
| 2. Elsüllyedt csatornák | víz a járda két oldalán, rozsdás rács, kiömlő víz | fáklya, halvány nyaláb a terem végén, tükröződés |
| 3. Éhező konyhák | téglakemence, rézüst, láncon lógó húskampó | csak a kemencék |
| 5. Elégett könyvtár | 12 könyvespolc, minden harmadik ég, izzó lapok, pernye | csak a tűz |
| 6. Fagyott börtön | jégcsap, jégbe fagyott rab, cellarács, hóesés | négy holdsugár, halvány derengés a rabok mögött |
| 8. Vak bánya | sín, lila kristály | két lámpás a kezdőhelyeknél |
| 9. Gyökérszív | falon kúszó gyökér, lüktető ér | a szívverésre lüktető fény |
| 10. Fekete nap | hibátlan sötét kő, arany faragás, fekete nap a terem végén | csak a nap koronája |

## Elfogadási feltételek
1. Ha a hét jelenet betöltődik, akkor hiba nélkül felépül, és mind a tíz zónának más az adata.
2. Ha egy 0,4 m sugarú, 1,8 m magas test bármelyik zónában végigmegy a középvonalon, akkor nem akad el, és a falaknál megáll.
3. Ha egy sugár a fal felé indul 1 m magasan, akkor a konyhában, a könyvtárban és a börtönben mind a 12 falszakaszban eltalál egy tárgyat, a csatornában 6-ban.
4. Ha a konyha húskampói felépülnek, akkor semmi nem lóg 2,6 m alá, és minden lánc eléri a boltívet.
5. Ha a Fekete nap terme felépül, akkor minden fényforrása legfeljebb 3 m-re van a naptól, és a fal meg a padló minden színének fényessége 0,45 alatti.
6. Ha a Vak bánya felépül, akkor pontosan 2 erős fény van benne, mindkettő legfeljebb 1,5 m-re egy kezdőhelytől.
7. Ha a csatorna felépül, akkor a középső 5 m-es járda száraz.
8. Ha a Gyökérszív lüktet, akkor az erek és a hozzájuk kötött fény erőssége minden képkockában azonos.
9. Ha bármelyik zóna 1920×1080 felbontáson fut a leggyengébb fejlesztői gépen (AMD Radeon 680M), akkor legalább 60 FPS.

## Emberi próba
- Melyik zóna tetszik a legkevésbé, és miért?
- A Vak bánya félelmetes vagy csak idegesítően sötét?
- A Fekete nap méltó-e a futam legvégéhez?
- Nem túl egyszínű-e a Gyökérszív vöröse?

## Nem része
- A zónák veszélyeinek működése, ellenfelei, bossai, hangjai és valódi pályái.

## Feladatok
#29, kész, a 9. feltétel mérése hiányzik. A 10. zóna #34-ben új ötletet kapott, mert a tiszta fehér terem bántotta a szemet. Köd és részecskék: [005](005-living-air.md).
