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
- Futás 4,5 m/s, sprint 6,5 m/s, blokkolva 2 m/s. Ha a sprint és a pajzs gombját egyszerre tartja nyomva, a pajzs az erősebb: 2 m/s, és a sprint nem fogyaszt.
- Művelet az ütés, a döfés, a gurulás és a hárítás. Egyszerre egy fut.
- Ha a játékos legfeljebb 0,2 másodperccel azelőtt nyom gombot, hogy az új művelet elindulhatna, akkor az a lehető legkorábban elindul. A korábban nyomott gomb elvész. Több közül az utolsó számít, sebződéskor törlődik.
- **Mozgás:** művelet és tántorgás közben a mozgás gombja nem mozgat. A könnyű ütés 0,6, a nehéz 1,0 métert visz előre az előkészület alatt, de az ellenféltől 1 méterre megáll. A döfés és a hárítás nem visz előre.
- **Fordulás:** ütésnél csak az előkészület alatt, másodpercenként legfeljebb 360 fokkal. Célkövetésnél a célpont felé, nélküle a mozgás gombjának irányába; ha az nincs nyomva, az irány nem változik. A találati idő kezdetétől a művelet végéig nem fordul. Hárításnál ugyanez a szabály.
- Szabadon mozogva másodpercenként 720 fokkal fordul: célkövetés nélkül a mozgás irányába, felemelt pajzzsal is.
- Célkövetésnél az előre gomb a célpont felé visz, nem a kamera irányába (`JAVASLAT`).
- A pajzs nem művelet: addig van fent, amíg a gombot nyomva tartja. Művelet és tántorgás közben lent van, utána magától visszaemelkedik.

### Egy pillanatban történő események
- A harc szabályai a fizikai lépésben futnak, és a maradék időt átviszik, így a képkockaszám nem változtat rajtuk.
- Egy lépésben előbb minden találat összegyűlik, és csak utána hatnak. A node-ok sorrendje nem dönthet.
- Egy csapás és egy célpont között az első érintkezés dönt: sebez, kivédték, hárították vagy kikerülték. Utána az a csapás azt a célpontot már nem érinti.
- Ha a játékos és az ellenfél egyszerre hal meg, a játékos vesztett.

### Támadás
| Ütés | Előkészület | Talál | Visszatérés | Sebzés | Állóképesség |
|---|---|---|---|---|---|
| Könnyű 1. és 2. | 0,30 s | 0,10 s | 0,35 s | 20 | 18 |
| Könnyű 3. | 0,40 s | 0,12 s | 0,50 s | 26 | 18 |
| Nehéz | 0,65 s | 0,15 s | 0,60 s | 40 | 30 |
| Döfés hárítás után | 0,40 s | 0,10 s | 0,70 s | 60 | 0 |

- A találatot a távolság és a szög dönti el a teljes találati idő alatt, a penge csak látvány. Hatótáv a két alak középpontja között: könnyű 2,2 m és 110 fokos ív, nehéz 2,4 m és 90 fokos ív.
- A könnyű ütések hármas sorozatot alkotnak. A sorozat folytatódik, ha a következő könnyű ütés legfeljebb 0,3 másodperccel a visszatérés vége után elindul. Nehéz ütés, gurulás, hárítás, döfés vagy sebződés után elölről indul.
- Az ütést a játékos nem szakíthatja meg. Kivétel a visszatérés második fele, ahonnan gurulás indulhat.
- Találatkor a két érintett alak mozdulata rövid időre megáll (könnyű ütésnél 0,06, nehéznél 0,10 másodperc), szikra és hang jelzi a találatot. Ezalatt a két alak minden harci számlálója is áll, a világ és a többi szereplő nem. A csontváz nagy ütése, a döfés és a hárítás 0,10, a csontváz többi ütése és a blokkolás 0,06 másodpercet kap. Az elfogadási feltételek idői megakadás nélkül értendők.

### Állóképesség
- Gurulás 22, hárítás 10, sprint 12 másodpercenként. A blokkolt ütés annyiba kerül, amennyi a sebzése.
- 0,6 másodperccel a művelet vagy a sprint vége után kezd töltődni, másodpercenként 40-et. Felemelt pajzzsal csak 20-at. Blokkolt ütésnél a várakozás az ütéstől számít.
- Ütni, gurulni, hárítani, sprintelni és pajzsot emelni akkor lehet, ha 0-nál több van. A költség 0-ig viheti le, alá nem. Kivétel a döfés: az 0-nál is elindul.
- Ha sprint közben elfogy, a játékos futásra vált. Újra sprintelni csak a gomb újbóli lenyomásával lehet.
- **Áttörés:** ha egy blokkolt ütés 0-ra viszi, az az ütés még nem sebez, de a játékos 1 másodpercig tántorog. Közben semmit sem indíthat, és teljesen sebezhető.

### Gurulás
- 0,65 másodperc, 4 méter, a mozgás irányába. Ha a játékos áll, hátrafelé.
- Célkövetés nélkül a gurulás irányába néz utána. Célkövetésnél, vagy ha hátrafelé gurul, az iránya nem változik (`JAVASLAT`).
- A játékos és az ellenfél nem megy át egymáson, gurulva sem (`JAVASLAT`).
- A 0,05. és a 0,40. másodperc között sebezhetetlen.

### Pajzs és hárítás
- A felemelt pajzs teljesen kivédi az elölről jövő ütést. Elölről: a támadó iránya legfeljebb 60 fokkal tér el balra vagy jobbra attól, amerre a játékos néz. A hárításra ugyanez a szög érvényes.
- **Hárítás:** külön gomb. A lenyomás utáni 0,08. és 0,28. másodperc között hárít, a teljes művelet 0,7 másodperc.
- Sikeres hárításnál a játékos nem sebződik, az ellenfél 2 másodpercig védtelen: nem mozog és nem támad.
- **Döfés:** ha ezalatt az ellenfél felé nézve (legfeljebb 60 fok eltéréssel), 2,5 méteren belülről könnyű vagy nehéz ütést indít, döfés lesz belőle. Az biztosan talál, és közben a játékos sebezhetetlen. Nem számít, hogy a csontváz melyik oldalán áll. Az ellenfél a döfés végéig védtelen marad akkor is, ha a 2 másodperc közben letelik. A döfés végén mindig magához tér, akkor is, ha a 2 másodpercből még maradna. Egy hárítás után egy döfés jár. A visszatérésének második feléből is ki lehet gurulni: a döfés ekkor ér véget.
- Rosszul időzített hárításnál az ütés teljesen talál.

### Sebződés
- A játékos sebződéskor 0,4 másodpercig megtántorodik, és a megkezdett művelete megszakad. Ez alatt és utána még 0,3 másodpercig nem sebezhető újra, hogy a csontváz ne tudja sarokba szorítva folyamatosan ütni.
- A kettős csapás második ütése emiatt nem talál, ha az első már sebzett. Az áttörés nem ad ilyen védettséget.
- Ha tántorgás közben újabb ütés sebez, a két tántorgás nem adódik össze: a később lejáró számít, és a védettség ennek a vége után tart még 0,3 másodpercig.
- A jól időzített hárítás a védettség alatt is sikeres: az ellenfél védtelen lesz.

### Kamera és célkövetés
- Hátulról, 4 méterről követi a játékost. Falnál közelebb jön, és nem lát át rajta.
- A célkövetés 15 méteren belül kapcsolható be a látható ellenfélre. A karakter ilyenkor felé fordul, és oldalazva mozog. A kép mindkettőjüket mutatja: a kamera ilyenkor 20 fokkal oldalról néz, hogy a játékos ne takarja el a közeli ellenfelet (`JAVASLAT`).
- Célkövetés közben az egér és a jobb kar nem forgatja a kamerát (`JAVASLAT`).
- Ha a fal 1 méternél közelebb szorítja a kamerát, a játékos alakja eltűnik, hogy ne töltse ki a képet (`JAVASLAT`).
- Kikapcsol gombnyomásra, az ellenfél halálakor, 20 méternél távolabb, és ha fal takarja az ellenfelet 1 másodpercnél tovább.
- A célpontok közötti váltás akkor készül el, amikor több ellenfél lesz.

### Irányítás
| Művelet | Billentyűzet és egér | Kontroller |
|---|---|---|
| Mozgás / kamera | WASD / egér | bal kar / jobb kar |
| Könnyű / nehéz ütés | bal egérgomb / E | RB / RT |
| Pajzs / hárítás | jobb egérgomb / F | LB / LT |
| Gurulás / sprint | szóköz / Shift | B / bal kar benyomva |
| Célkövetés | Q vagy középső egérgomb | jobb kar benyomva |
| Hely kezelése a hubban ([011](011-hub.md)) | R | A |
| Menü | Esc | Start |

A menü két pontja: Resume és Main Menu. A játék közben nem áll meg, mert két játékosnál sem állhatna. Amíg a menü nyitva van, a karakter nem mozog, nem véd, és nem indít semmit. A már futó művelet végigmegy.

### Az ellenfél: kardos csontváz (Skeleton Swordsman)
- 80 élet, 0 védelem, 2,5 m/s. 12 méteren belül veszi észre a játékost, vagy ha megütik.

| Támadás | Előkészület | Talál | Visszatérés | Sebzés | Ív | Esély |
|---|---|---|---|---|---|---|
| Gyors vágás | 0,50 s | 0,12 s | 0,70 s | 18 | 100 fok | 45% |
| Kettős csapás | 0,45 s, majd 0,40 s | 0,12 s, kétszer | 0,90 s | 14 + 14 | 100 fok | 30% |
| Késleltetett nagy ütés | 1,10 s | 0,15 s | 1,20 s | 35 | 60 fok | 25% |

- A kardja 2,4 méterig ér. A kettős csapás két külön csapásnak számít.

- 2,2 méteren belülről támad, két támadás között 0,6–1,4 másodpercet vár. Ugyanaz a támadás legfeljebb kétszer jön egymás után, ezért a tényleges arányok kicsit eltérnek a táblázattól.
- Két támadás között áll, és lassan, másodpercenként legfeljebb 180 fokkal a játékos felé fordul. Közeledés közben is így fordul. Ha a játékos eltávolodik, várakozás közben is követi.
- Ha 60 foknál jobban elfordulva áll, előbb helyben megfordul, és csak utána indul (`JAVASLAT`).
- Kibillentés és védtelenség után is vár, a tántorgás végétől számítva (`JAVASLAT`).
- Támadás közben egy helyben áll. Előkészület közben másodpercenként legfeljebb 120 fokkal a játékos felé fordul. Amikor a kard elindul, már nem fordul, így ki lehet lépni előle.
- Mindhárom támadásnak jól felismerhető, eltérő mozdulata van. Mindhárom kivédhető, hárítható és kikerülhető.
- **Kibillentés:** ha 3 másodpercen belül legalább 40 sebzést kap, 0,8 másodpercre megtántorodik, és a támadása megszakad. A tántorgás végétől 3 másodpercig nem billenthető ki újra, és az addig kapott sebzés később sem számít bele. Védtelen állapotban sem számít, így a döfés nem billenti ki. A hárítás mindig működik.

### A terem, halál és győzelem
- A harctér Marcell Benőtt romok mintatermére épül (003-as specifikáció), külön jelenetben, hogy az övé ne változzon. Amíg az nincs a mainben, egyszerű próbaterem helyettesíti.
- A New Game és a Continue ebbe a terembe visz. A régi, `main.tscn`-re mutató mentés is érvényes marad, és a Continue azzal is ide tölt. A hub elkészülte után mindkettő a hubba visz, és halál vagy győzelem után is a hub jön ([011](011-hub.md)).
- A kijelzőn a játékos élete és állóképessége, valamint az ellenfél élete látszik. Minden szöveg angol. A sávok kinézete és elhalványulása a [010](010-hud.md)-ben van.
- Halálkor „YOU DIED” felirat, 3 másodperc múlva, a hub elkészültéig, a terem újraindul: teljes élet, teljes állóképesség, új ellenfél.
- Győzelemkor „VICTORY” felirat, és Enterrel, kontrolleren az A gombbal a hub elkészültéig újrakezdhető.
- Egy menet egyszer ér véget. Ha a játékos kilép a menübe, a várakozó újraindítás elmarad.
- Gyógyulás ebben a változatban nincs.

### Felélesztés két játékosnál
Most csak a szabályok készülnek el, jelenet nélkül. A játékban a hálózattal együtt jelenik meg. Marcellokah döntése, a számok **JAVASLAT**.

- 0 életnél a játékos a földre kerül, és a társának 30 másodperce van feléleszteni. Ha nem sikerül, meghal.
- A felélesztés 2 méteren belülről, a gomb nyomva tartásával 3 másodperc. Elölről kezdődik, ha a felélesztőt megütik, ha elengedi a gombot, vagy ha eltávolodik. Felélesztés közben a 30 másodperc nem telik, és ha a kettő egy pillanatra esik, a felélesztés számít.
- A felélesztett játékos legnagyobb élete a következő pihenőszobáig 20%-kal kisebb. Ez minden felélesztésnél halmozódik, legfeljebb 60%-ig. Ennek a csökkentett maximumnak a 40%-ával kel fel.
- A pihenőszobában a maximum visszaáll, a jelenlegi élet nem nő.

## Elfogadási feltételek
A 16., 17., 31., 32. és 33. feltételben a terem újraindulása, illetve a harcterem betöltése a hub elkészültéig érvényes. Utána a hub jön helyette ([011](011-hub.md)).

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
22. Ha 10 állóképességgel blokkolja a kettős csapást, akkor az első ütés nem sebez, de áttöri a védelmét, a második talál: 106 élete marad.
23. Ha 0 állóképességgel tartja nyomva a pajzs gombját, és elölről 18 sebzésű ütés éri, akkor 102 élete marad. Ha pontosan 18 állóképességgel védi ki, akkor nem sebződik, de áttörik a védelme.
24. Ha az ütés 59 fokról jön, balról vagy jobbról, akkor a pajzs és a hárítás is véd. Ha 61 fokról, akkor egyik sem.
25. Ha védekezés nélkül éri a kettős csapás, akkor 106 élete marad, nem 92. A megkezdett művelete megszakad, és 0,4 másodpercig nem indíthat újat.
26. Ha egy csapás a gurulás 0,36. másodpercében ér a játékoshoz, és a 0,45. másodpercben még mindig érinti, akkor nem sebződik.
27. Ha a hárítás után 1,9 másodperccel indít döfést, akkor az 60-at sebez. Ha a döfés után azonnal újabb könnyű ütést indít, akkor az 20-at. Ha a hárítás után 0 állóképessége maradt, akkor a döfés akkor is elindul.
28. Ha az 1. könnyű ütés visszatérésének 0,20. másodpercében újra könnyű ütést nyom, akkor a visszatérés végén elindul a 2. ütés. Ha a 0,05. másodpercben nyomja, akkor nem indul el. Ha a 0,10. másodpercben gurulást nyom, akkor a gurulás a 0,175. másodpercben indul.
29. Ha 50 állóképessége maradt egy művelet végén, akkor 1,6 másodperccel később 90 van, végig felemelt pajzzsal 70.
30. Ha 24 állóképességgel sprintel, akkor 2 másodperc után futásra vált. Nyomva tartott gombbal nem sprintel újra, a gomb újbóli lenyomásával igen, ha már van állóképessége.
31. Ha a játékos és a csontváz ugyanabban a lépésben öli meg egymást, akkor csak a „YOU DIED” felirat jelenik meg, és a terem egyszer indul újra.
32. Ha a csontváz meghal, akkor megjelenik a „VICTORY” felirat, és a gomb után új menet indul. Ha a játékos a halála után 1 másodperccel a Main Menu pontot választja, akkor a főmenü marad, a terem nem töltődik be újra.
33. Ha a mentés a `main.tscn` jelenetre mutat, akkor a Continue a harctermet tölti be, és a mentés nem számít sérültnek.
34. Ha a játékosnak 60 élete és 82 állóképessége, a csontváznak 60 élete van, akkor a három sáv 50%, 82% és 75%.
35. Ha a játékos 11 méterre van, akkor a csontváz elindul felé. 13 méterről nem, de ha ott megütik, akkor igen.
36. Ha könnyű, nehéz, majd könnyű ütést indít, akkor a sebzésük 20, 40 és 20. Ha két könnyű ütés után 0,4 másodpercet vár, akkor a következő 20-at sebez, nem 26-ot.
37. Ha 3 másodpercig fut, akkor 13,5 métert halad, sprintelve 19,5 métert (±0,2). Egy gurulás 4 méter (±0,1). 30 és 144 FPS mellett is.
38. Ha a célkövetés be van kapcsolva, és fal takarja az ellenfelet, akkor 0,5 másodperc után még követi, 1,1 másodperc után már nem.
39. Ha nyitott menünél megnyomja a gurulás gombját, akkor a karakter nem gurul, a csontváz viszont közben tovább mozog.
40. Ha végig nyomva tartja az előre gombot, akkor egy könnyű ütés alatt összesen 0,6, egy nehéz alatt 1,0 métert halad (±0,05), ha nincs előtte semmi. Hárítás és tántorgás alatt 0 métert.
41. Ha célkövetés nélkül könnyű ütést indít, és közben az irányára merőlegesen tartja a mozgás gombját, akkor az ütés 90 fokkal elfordulva talál. Ha csak a találati idő kezdete után nyomja meg, akkor az irány nem változik.
42. Ha a sprint és a pajzs gombját egyszerre tartja nyomva, akkor 2 másodperc alatt 4 métert halad (±0,1), és az állóképessége nem csökken.
43. Ha a játékos 90 fokkal oldalt áll, amikor a csontváz gyors vágást kezd, akkor a csontváz 60 fokot fordul (±3), és a találati idő alatt már nem fordul.
44. Ha 2,4 méterről, a védtelen csontváz felé nézve indít döfést, akkor a döfés eltalálja. 2,6 méterről sima könnyű ütés lesz belőle.
45. Ha hárítás után 2 méterről nehéz ütést indít, akkor döfés lesz belőle, amely 60 életet vesz el. 2,6 méterről sima nehéz ütés.
46. Ha a döfés visszatérésének második felében gurul, akkor a döfés azonnal véget ér, és a csontváz ekkor tér magához.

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
| #35 | műveletek időzítése és állóképesség | 1, 2, 4, 28, 29, 30 | nincs | – |
| #36 | gurulás, pajzs, hárítás és megtántorodás szabályai | 6, 7, 8, 9, 22, 23, 24, 25 | #35 | – |
| #37 | ütések találata, sorozat és döfés | 3, 5, 10, 26, 27, 36, 44, 45, 46 | #36, #38 | – |
| #38 | a csontváz döntései és kibillentése | 9, 13, 14, 35, 43 | #35 | – |
| #39 | a felélesztés szabályai | 20, 21 | nincs | – |
| #40 | kamera és célkövetés | 11, 12, 38 | nincs | `combat_camera.tscn` |
| #41 | a paladin mozgása, irányítása és mozdulatai | 18, 37, 40, 41, 42 | #37, #40 | `paladin.tscn` |
| #42 | a kardos csontváz modellje és viselkedése | 15 | #37, #38 | `skeleton_swordsman.tscn` |
| #43 | harcterem, kijelző, halál és újraindulás | 16, 17, 18, 19, 31, 32, 33, 34, 39, valamint a [010](010-hud.md) 19. | #40, #41, #42, #126 | `duel_hall.tscn`, `combat_hud.tscn`, `main_menu.tscn` |
| #44 | a találatok súlya (megakadás, szikra, hangok) | emberi próba, valamint a [009](009-audio.md) 3, 5, 6, 18 | #43, #118, #119, #120 | `duel_hall.tscn` |

Sorrend, egy soron belül párhuzamosan:
1. #35, #40
2. #36, #38
3. #37
4. #41, #42
5. #43, a HUD sávjai (#126) után: az első játszható változat
6. #44, majd közös hangolás

A felélesztés (#39) bármikor elkészülhet, a játszható változat nem vár rá.
