# 003: Zónák látványa
Állapot: az irány jóváhagyva, a számok `JAVASLAT`
Jelenetek: game/scenes/zones/overgrown_ruins.tscn, game/scenes/zones/gothic_crypt.tscn, game/scenes/zones/bone_chapel.tscn

## Mit él át a játékos
Belép egy terembe, és a falakról, a fényről és a faragásokról azonnal tudja, melyik zónában jár. Minden felület régi és koszos. A fáklyák közelében meleg a fény, pár méterrel odébb már alig lát.

Az alapstílus: [009](../decisions/009-festett-pixelstilus.md). A zónák: [zones.md](../story/zones.md).

## Szabályok
- Egy zóna látványa egyetlen adatfájl: színek, faragás, növényzet, fény. Új zóna látványához nem kell új kód.
- A fal, a padló és a faragás festett textúrája ezekből az adatokból készül, 16 képpont méterenként. Ugyanabból az adatból mindig ugyanaz a kép lesz.
- A textúra átfut a szomszédos kockákon, a kockák éle nem kap külön keretet.
- A 3D kép durva pixelekből áll, körülbelül 360 sor magas. A feliratok élesek maradnak.
- A mintaterem 14 m széles és 40 m hosszú, oszlopsorral, falakkal és ütközéssel. Két játékos kezdőhelye van benne.
- Az 1. zóna fáklyás és benőtt, a 4. nedves és pókhálós, a 7. koponyás, és gyertyák világítják.

## Elfogadási feltételek
1. Ha a három jelenet betöltődik, akkor hiba nélkül felépül, és mindegyik más zónaadatot használ.
2. Ha ugyanabból a zónaadatból kétszer készül textúra, akkor a két kép képpontra azonos.
3. Ha a padló textúrája elkészül, akkor csak a zóna megadott színei vannak rajta.
4. Ha egy zónaadatból hiányzik egy szín, vagy a faragás nem 8 × 8-as, akkor az ellenőrzés megnevezi a hibát.
5. Ha egy 0,4 m sugarú, 1,8 m magas test a két kezdőhely bármelyikéről a terem túlsó végéig megy a középvonalon, akkor nem akad el, és nem esik ki. Oldalra a falnál megáll.
6. Ha az ablak 1280×720, 1920×1080 vagy 2560×1080, akkor egy képernyőpixel-kocka 2, 3 és 3 képpont széles.
7. Ha a terem 1920×1080 felbontáson fut a leggyengébb fejlesztői gépen (AMD Radeon 680M), akkor 30 másodperc átlagában legalább 60 FPS.

## Emberi próba
- Melyik zónában jártok, ha csak a falat látjátok?
- Zavaró-e mozgás közben a durva pixelek vibrálása?
- Elég sötét-e úgy, hogy az ellenfél még időben látszik?

## Nem része
- A zónák egyedi veszélyei, ellenfelei, bossai és valódi pályái.
- A szereplők és a főmenü átfestése.
- A másik hét zóna.

## Feladatok
#28, kész, a 7. feltétel mérése hiányzik.
