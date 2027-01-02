# 005: A harc alapjai
Állapot: jóváhagyva
Jelenetek: game/scenes/combat/combat_camera.tscn, game/scenes/combat/paladin.tscn, game/scenes/combat/skeleton_swordsman.tscn, game/scenes/combat/duel_hall.tscn, game/scenes/combat/combat_hud.tscn, game/scenes/menu/main_menu.tscn

Ez az első játszható változat: egy karakter, egy fegyver, egy ellenfél, egy terem. Minden szám **JAVASLAT**: a specifikációval együtt jóvá lett hagyva, de kiinduló érték, és hangolható.

## Mit él át a játékos
Belép egy romos terembe, karddal és pajzzsal. A túlsó végén egy csontváz fordul felé. Minden ütésnek súlya van, és ha elindult, nem vonható vissza. Ezért figyelni kell: kivárni a csapást, elgurulni, a pajzs mögé állni, vagy a pontos pillanatban hárítani és beledöfni.

Ha meghal, tudja, mit rontott el, és pár másodperc múlva újra próbálhatja. A tempó súlyos, de gyors, a Dark Souls 3 és az Elden Ring a minta.

## Szabályok

### A játékos
- Paladin, kard és pajzs: 120 élet, 100 állóképesség, 0 védelem. Az élet és a sebzés a 002-es specifikáció szabályai szerint működik.
- Futás 4,5 m/s, sprint 6,5 m/s, blokkolva 2 m/s.
- Egyszerre egy művelet fut. Ha a játékos egy művelet utolsó 0,2 másodpercében nyom gombot, a következő művelet utána azonnal elindul.

### Támadás
| Ütés | Előkészület | Talál | Visszatérés | Sebzés | Állóképesség |
|---|---|---|---|---|---|
| Könnyű 1. és 2. | 0,30 s | 0,10 s | 0,35 s | 20 | 18 |
| Könnyű 3. | 0,40 s | 0,12 s | 0,50 s | 26 | 18 |
| Nehéz | 0,65 s | 0,15 s | 0,60 s | 40 | 30 |
| Döfés hárítás után | 0,40 s | 0,10 s | 0,70 s | 60 | 0 |

- A könnyű ütések hármas sorozatot alkotnak. Ha a visszatérés végéig nem jön új ütés, a sorozat elölről indul.
- Az ütés nem szakítható meg. A visszatérés második felét gurulás megszakíthatja.
- Egy ütés ugyanazt az ellenfelet egyszer sebzi.
- Találatkor a kép rövid időre megakad (könnyű ütésnél 0,06, nehéznél 0,10 másodperc), szikra és hang jelzi a találatot.

### Állóképesség
- Gurulás 22, hárítás 10, sprint 12 másodpercenként. A blokkolt ütés annyiba kerül, amennyi a sebzése.
- 0,6 másodperccel a művelet vége után kezd töltődni, másodpercenként 40-et. Felemelt pajzzsal csak 20-at.
- Ütni, gurulni és hárítani akkor lehet, ha 0-nál több van. A költség 0-ig viheti le, alá nem.
- Ha blokkolás közben elfogy, a védelem áttörik: az ütés még nem sebez, de a játékos 1 másodpercig tántorog.

### Gurulás
- 0,65 másodperc, 4 méter, a mozgás irányába. Ha a játékos áll, hátrafelé.
- A 0,05. és a 0,40. másodperc között sebezhetetlen.

### Pajzs és hárítás
- A felemelt pajzs az elölről, legfeljebb 60 fokos szögből jövő ütést teljesen kivédi. Oldalról és hátulról nem véd.
- **Hárítás:** külön gomb. A lenyomás utáni 0,08. és 0,28. másodperc között hárít, a teljes művelet 0,7 másodperc. Csak elölről véd.
- Sikeres hárításnál a játékos nem sebződik, az ellenfél 2 másodpercig védtelen. Ha 2,5 méteren belülről könnyű ütést indít, döfés lesz belőle, és közben sebezhetetlen.
- Rosszul időzített hárításnál az ütés teljesen talál.

### Sebződés
- A játékos találatkor 0,4 másodpercig megtántorodik, és a megkezdett művelete megszakad. A tántorgás alatt és utána még 0,3 másodpercig nem sebezhető újra, hogy a csontváz ne tudja sarokba szorítva folyamatosan ütni.
- A kettős csapás második ütése emiatt nem talál, ha az első már sebzett.

### Kamera és célkövetés
- Hátulról, 4 méterről követi a játékost. Falnál közelebb jön, és nem lát át rajta.
- A célkövetés 15 méteren belül kapcsolható be a látható ellenfélre. A karakter ilyenkor felé fordul, és oldalazva mozog. A kép mindkettőjüket mutatja.
- Kikapcsol gombnyomásra, az ellenfél halálakor és 20 méternél távolabb.
- A célpontok közötti váltás akkor készül el, amikor több ellenfél lesz.

### Irányítás
| Művelet | Billentyűzet és egér | Kontroller |
|---|---|---|
| Mozgás / kamera | WASD / egér | bal kar / jobb kar |
| Könnyű / nehéz ütés | bal egérgomb / E | RB / RT |
| Pajzs / hárítás | jobb egérgomb / F | LB / LT |
| Gurulás / sprint | szóköz / Shift | B / bal kar benyomva |
| Célkövetés | Q vagy középső egérgomb | jobb kar benyomva |
| Menü | Esc | Start |

A menü két pontja: Resume és Main Menu. A játék közben nem áll meg, mert két játékosnál sem állhatna.

### Az ellenfél: kardos csontváz (Skeleton Swordsman)
- 80 élet, 0 védelem, 2,5 m/s. 12 méteren belül veszi észre a játékost, vagy ha megütik.

| Támadás | Előkészület | Visszatérés | Sebzés | Esély |
|---|---|---|---|---|
| Gyors vágás | 0,50 s | 0,70 s | 18 | 45% |
| Kettős csapás | 0,45 s, majd újabb 0,40 s | 0,90 s | 14 + 14 | 30% |
| Késleltetett nagy ütés | 1,10 s | 1,20 s | 35 | 25% |

- 2,2 méteren belülről támad, két támadás között 0,6–1,4 másodpercet vár. Ugyanaz a támadás legfeljebb kétszer jön egymás után, ezért a tényleges arányok kicsit eltérnek a táblázattól.
- Előkészület közben lassan a játékos felé fordul. Amikor a kard elindul, már nem fordul, így ki lehet lépni előle.
- Mindhárom támadásnak jól felismerhető, eltérő mozdulata van. Mindhárom kivédhető, hárítható és kikerülhető.
- **Kibillentés:** ha 3 másodpercen belül legalább 40 sebzést kap, 0,8 másodpercre megtántorodik, és a támadása megszakad. Utána 3 másodpercig nem billenthető ki újra. A hárítás ettől függetlenül mindig működik.

### A terem, halál és győzelem
- A harctér Marcell Benőtt romok mintatermére épül (003-as specifikáció), külön jelenetben, hogy az övé ne változzon. Amíg az nincs a mainben, egyszerű próbaterem helyettesíti.
- A New Game és a Continue ebbe a terembe visz.
- A kijelzőn a játékos élete és állóképessége, valamint az ellenfél élete látszik. Minden szöveg angol.
- Halálkor „YOU DIED” felirat, 3 másodperc múlva a terem újraindul: teljes élet, teljes állóképesség, új ellenfél.
- Győzelemkor „VICTORY” felirat, és egy gombbal újrakezdhető.
- Gyógyulás ebben a változatban nincs.

### Felélesztés két játékosnál
Most csak a szabályok készülnek el, jelenet nélkül. A játékban a hálózattal együtt jelenik meg. Marcellokah döntése, a számok **JAVASLAT**.

- 0 életnél a játékos a földre kerül, és a társának 30 másodperce van feléleszteni. Ha nem sikerül, meghal.
- A felélesztés 3 másodperc, és elölről kezdődik, ha közben a felélesztőt megütik. Felélesztés közben a 30 másodperc nem telik.
- A felélesztett játékos legnagyobb élete a következő pihenőszobáig 20%-kal kisebb. Ez minden felélesztésnél halmozódik, legfeljebb 60%-ig. Ennek a csökkentett maximumnak a 40%-ával kel fel.
- A pihenőszobában a maximum visszaáll, a jelenlegi élet nem nő.

## Elfogadási feltételek
1. Ha 100 állóképességgel egy könnyű ütést indít, akkor 82 marad. Az ütés vége után 0,5 másodperccel még 82, 1,1 másodperccel 100.
2. Ha 5 állóképességgel gurul, akkor a gurulás végrehajtódik, és 0 marad. 0-val sem ütés, sem gurulás, sem hárítás nem indul.
3. Ha három könnyű ütést indít egymás után, akkor a sebzésük 20, 20 és 26. A csontváz a 4. könnyű ütéstől vagy a 2. nehéz ütéstől hal meg.
4. Ha egy ütés közben gurulni próbál az előkészület alatt, akkor az ütés végigmegy. Ha a visszatérés második felében, akkor azonnal gurul.
5. Ha egy ütés végigsöpör az ellenfélen, akkor pontosan egyszer sebez, 30, 60 és 144 FPS mellett is.
6. Ha egy ütés a gurulás 0,20. másodpercében éri, akkor nem sebződik. Ha a 0,50. másodpercben, akkor igen.
7. Ha állóképessége 100, és felemelt pajzzsal elölről 18 sebzésű ütést véd ki, akkor az élete 120, az állóképessége 82. Ugyanez hátulról 102 életet hagy.
8. Ha 30 állóképességgel 35 sebzésű ütést véd ki, akkor az élete nem változik, az állóképessége 0, és 1 másodpercig semmit sem tud indítani.
9. Ha a hárítás megnyomása után 0,15 másodperccel éri ütés elölről, akkor nem sebződik, és az ellenfél 2 másodpercig védtelen. Ha 0,05 vagy 0,40 másodperccel utána éri, akkor sebződik.
10. Ha hárítás után 1 másodperccel, 2 méterről könnyű ütést indít, akkor a döfés 60 életet vesz el. 2,1 másodperccel a hárítás után sima könnyű ütés lesz belőle.
11. Ha 14 méterre van a látható ellenfél, akkor a célkövetés bekapcsol. 16 méterre, vagy ha fal takarja, akkor nem. Bekapcsolva 21 méterre érve kikapcsol.
12. Ha a játékos háttal a falnak áll, akkor a kamera a falon belül marad.
13. Ha a csontváz 1000 támadást választ rögzített véletlenmaggal, akkor az arányuk körülbelül 41, 31 és 27%, legfeljebb ±5 százalékpont eltéréssel, és ugyanaz sosem jön háromszor egymás után.
14. Ha a csontváz 3 másodpercen belül két 20-as ütést kap, akkor a támadása megszakad, és 0,8 másodpercig nem támad. A következő 3 másodpercben újabb 40 sebzés nem billenti ki.
15. Ha a játékos mozdulatlanul áll a csontváz előtt, akkor meghal. A 7. gyors vágás vagy a 4. nagy ütés már biztosan megöli.
16. Ha a játékos meghal, akkor 3 másodperc (±0,2) múlva 120 élettel, 100 állóképességgel és egy 80 életű csontvázzal újraindul a terem. Tíz újraindítás után sem marad a jelenetben régi ellenfél.
17. Ha a főmenüben a New Game pontot választja, akkor a harcterem töltődik be. A menüből a Main Menu pont visszavisz a tábortűzhöz.
18. Ha csak billentyűzetet és egeret, vagy csak kontrollert használ, akkor minden művelet elérhető.
19. Ha a terem 1920×1080 felbontáson fut a fejlesztői gépen (AMD Radeon 680M), akkor harc közben 30 másodperc átlagában legalább 60 FPS.
20. Ha egy 120 életű játékost felélesztenek, akkor 38/96 élettel kel fel. A második felélesztés után 28/72, a harmadik után 19/48, és a negyedik után is 19/48. A pihenőszobában 19/120 lesz.
21. Ha a földön lévő játékost 30 másodpercig nem élesztik fel, akkor meghal. Ha a felélesztőt 2 másodperc után megütik, akkor újra 3 másodperc kell.

## Emberi próba
Ez a specifikáció legfontosabb része: a harc érzését csak játszva lehet megítélni.

- Jó érzés-e eltalálni a csontvázat? Van-e súlya a kardnak?
- Igazságosnak érzed-e a halálodat?
- Felismered-e időben mindhárom támadást?
- Sikerül-e a hárítás 10–15 próbálkozás után, és megéri-e a kockázatot?
- Használod-e mind a hármat: gurulás, pajzs, hárítás? Vagy az egyik mindig jobb?
- Zavar-e a kamera, főleg a falnál és célkövetés közben?
- Kényelmes-e az irányítás egérrel és kontrollerrel is?
- Van-e kedved azonnal újrapróbálni?

## Nem része
- Több ellenfél egyszerre, célváltás, boss.
- A többi karakter és fegyver, skillek, rúnák, fegyverszintek.
- Gyógyital, növények, tárgyak, parázs, XP.
- A felélesztés megjelenése és a hálózat.
- Végleges modellek, zene, gombok átállítása.

## Feladatok
| Issue | Feladat | Feltételek | Ettől függ | Jelenet |
|---|---|---|---|---|
| #35 | műveletek időzítése és állóképesség | 1, 2, 4 | nincs | – |
| #36 | gurulás, pajzs, hárítás és megtántorodás szabályai | 6, 7, 8, 9 | #35 | – |
| #37 | ütések találata, sorozat és döfés | 3, 5, 10 | #36 | – |
| #38 | a csontváz döntései és kibillentése | 13, 14 | nincs | – |
| #39 | a felélesztés szabályai | 20, 21 | nincs | – |
| #40 | kamera és célkövetés | 11, 12 | nincs | `combat_camera.tscn` |
| #41 | a paladin mozgása, irányítása és mozdulatai | 18 | #37 | `paladin.tscn` |
| #42 | a kardos csontváz modellje és viselkedése | 15 | #37, #38 | `skeleton_swordsman.tscn` |
| #43 | harcterem, kijelző, halál és újraindulás | 16, 17, 19 | #40, #41, #42 | `duel_hall.tscn`, `combat_hud.tscn`, `main_menu.tscn` |
| #44 | a találatok súlya (megakadás, szikra, hangok) | emberi próba | #43 | `duel_hall.tscn` |

Sorrend, egy soron belül párhuzamosan:
1. #35, #38, #40
2. #36
3. #37
4. #41, #42
5. #43: az első játszható változat
6. #44, majd közös hangolás

A felélesztés (#39) bármikor elkészülhet, a játszható változat nem vár rá.
