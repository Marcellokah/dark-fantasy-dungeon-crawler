# A terem látványa (#77)
Dátum: 2027-01-02

**Mi készült el:** a kiszámolt szobából járható terem épül, bármelyik zóna festett felületeivel, fényeivel és saját elemeivel (`game/src/rooms/room_view.gd`, `game/scenes/rooms/room.tscn`). A jelenet magában is megnyitható: a `preview_seed`, a `preview_area` és a `preview_room` választja ki a szobát, a `look` a zónát. A [008-as specifikáció](../specs/008-room-generation.md) 12. feltétele kész.

**Miért így:**
- A mintaterem közös részei (falépítő, fáklya, láng, köd, ütközés) a `ZoneBuilder` osztályba kerültek. A tíz mintaterem jelenete nem változott, és egy összehasonlítás szerint ugyanazokból a darabokból áll, mint előtte.
- Az alaprajz négyzeteit a `RoomShape` néhány nagy darabba vonja össze, ezért egy terem kb. 20–70 rajzolási hívás.
- A lépcső csak látvány, a láb alatt sima lejtő van. Így nem akad el rajta senki.
- A zóna saját elemei (kemence, kristály, jég, gyökér) a falakba vájt fülkékben állnak, így nem vesznek el helyet a harctól. A fülkékbe nem lehet bemenni.
- A köd a legmélyebb padlóhoz igazodik. Enélkül a vermek színültig teltek vele, és a lent álló ellenfelek nem látszottak volna.
- **JAVASLAT:** a tereptárgy minden zónában egy faragott oszlop, tűzzel a tetején.
- **JAVASLAT:** fáklya nélküli zónákban minden második falioszlopnál gyertyák égnek. Nélkülük a vak bánya, a csontkápolna és a könyvtár túl sötét volt a harchoz.
- **JAVASLAT:** a kijáratok mellett két láng ég, hogy messziről látszódjanak. Az utolsó ellenfél halála után a kijárat fénye a háromszorosára erősödik.

**Mit vett észre a QA, és hogyan javítottuk:** az 1. kör FAIL lett. A fal lábazata fél méter magasan átfutott az ajtónyílások és a fülkék előtt, és néhol pókháló lógott az ajtó elé. A galéria feljárója mellett volt egy perem, ahol a játékos és később az ellenfél is elakadt volna. Most az alaprajz is csak ott mond járhatót, ahol a padlók tényleg összeérnek, és egy teszt nyolc lépcsős teremben a faltól távolabb minden ilyen lépést végigpróbál. A lejtőre kerülő dolgok a padlóba süllyedtek volna, a falioszlopokba bele lehetett lépni, és ugyanaz a terem kétszer is felépülhetett volna. Mind javítva. A 2. körben a reviewer vette észre, hogy a 4 méteres átjáró ellenőrzése még a régi szabállyal számol, ezért minden huszadik galériában szűkebb volt egy út. Most ez is az új szabályt használja, és tárgy nem kerül lejtő mellé. A generátor 482 galériához 78 próbát dobott el. Az első változatnál ez 50, az 1. javítás után 412 volt. Tartalék terem egyszer sem készült. Egy szoba kiszámolása kb. kétszer annyi ideig tart, mint korábban: átlagosan 16–23 ms, a leglassabb 0,28 s volt egy terhelt gépen. Új teszt nézi a kész termen, hogy semmi nem takarja az ajtókat. A 3. átnézés mindkét oldalról PASS. A fejlesztés közben egy mérés találta meg, hogy a konyhában üres felület készült, ha egyik horgon sem lógott hús. Ezt most teszt figyeli mind a tíz zónában. A #74-ből áthozott két hiány kész: az ellenőrző megnevezi a lejtőn álló tárgyat, és a fedezék rálátás-szűrőjének mindkét átlóját teszt fogja.

**Ismert hiányok:** a játékban még semmi sem használja. Az ajtók maguk a #78, az ellenfelek a #79, a csapdák és a titkos fülkék a #83 részei. A falioszlopok mellett az ellenfelek útkeresésének helyet kell hagynia, ez a #79-be került. Aki együtt játszik, annak ugyanazzal a magszámmal kell felépítenie a termet. A harmadik, eseményekhez tartozó ajtó helye még sima fal.

## Patch notes
- Internal: Generated rooms can be built and walked through in the look of all ten zones; they do not appear in the game yet. (#77)
