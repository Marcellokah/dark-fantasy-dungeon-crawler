# 007: A főmenü átfestése
Állapot: jóváhagyva
Jelenetek: game/scenes/menu/main_menu.tscn, game/scenes/menu/menu_world.tscn

## Mit él át a játékos
Ugyanaz a hely fogadja, mint eddig: sziklaperem, tábortűz, ülő lovag, a távolban a romos katedrális. De már nem tiszta kék éjszaka van, hanem kormos, zöldesszürke, párás sötét. A kövek repedezettek és koszosak, a hold épp csak átüt a felhőfoszlányokon. Az egyetlen erős szín a tűz, és pár méterrel odébb már alig látni.

Indításkor a kamera elhagyja a tüzet, a köd fölött a katedrálisig siklik, és a nyitott, fekete kapun át elnyeli a sötét. Ott kezdődik a lefelé vezető út.

A menü így ugyanannak a játéknak látszik, mint a zónák ([003](003-zone-look.md), [009](../decisions/009-festett-pixelstilus.md)).

## Szabályok
A menüpontok, a mentés, a beállítások, az ülőhelyek és az indítás működése nem változik: [001](001-main-menu.md). Ez a specifikáció csak a látványt, a kamera útját és a feliratok nyelvét módosítja.

### Táj
- A menü egyetlen, állandó kép. Nem váltogatja a zónákat.
- A szikla, a fa, a hegyek, a viadukt és a katedrális festett, koszos felületet kap: szabálytalan kövek, repedések, foltok, kevés szín. A táj formái maradnak.
- A 3D kép ugyanolyan durva pixelekből áll, mint a zónákban, körülbelül 360 sor magas. A feliratok élesek maradnak.
- Színek: korom, zöldesszürke, fakó kő. Meleg szín csak a tűz és amit megvilágít, valamint a lovag fakó vörös anyaga.
- A hold nagy, foltos és fakó, felhőfoszlányok úsznak előtte. A katedrális körvonala kirajzolódik mögötte.
- **JAVASLAT:** a Fekete napra semmi nem utal a menüben, hogy a játék végén meglepetés maradjon.

### Levegő
- A perem talaján szakadozott köd kúszik, amelyet a tűz megfest. A tűz szikrázik és füstöl, a levegőben pernye száll, ahogy a zónákban ([006](006-living-air.md)).

### Lovag és társ helye
- A lovag, a kard, a farönk és a tábor tárgyai is festett, koszos felületet kapnak. Az alakjuk és a helyük nem változik.
- Szereplőkön 32 képpont jut egy méterre, a tájon 16.

### Cím és menüpontok
- A cím kopott, faragott kőnek hat: fakó, csorba, repedezett, de olvasható. A szövege továbbra is a „Dungeon Crawler” munkacím.
- **JAVASLAT:** a kijelölt pont előtt apró, lobogó pixelláng ég, és a pont a mostani meleg színnel világít. A többi pont fakó.
- A kijelölés a láng nélkül, csak a színéből is felismerhető.
- A betűk és a méretük szabálya marad ([005](../decisions/005-betutipusok.md)).
- A menüben minden szöveg angol lesz, mert a [007](../decisions/007-angol-jatekszoveg.md) döntés ezt kéri, és most keveredik a két nyelv. A szövegek **JAVASLAT**:

| Most | Ezután |
|---|---|
| (hamarosan) | (coming soon) |
| (sérült mentés) | (corrupted save) |
| Új játékot kezdesz? … | Start a new game? Your current save will be lost. |
| Mégse / Új játék | Cancel / New Game |
| Hangerő / Teljes képernyő: be, ki | Volume / Fullscreen: On, Off |
| Vissza | Back |
| A mentés nem tölthető be. | The save could not be loaded. |
| A mentés nem sikerült. | Saving failed. |
| A pálya nem tölthető be. | The level could not be loaded. |
| A beállítások mentése nem sikerült. | The settings could not be saved. |

### Indítás
- A kamera a tűztől a katedrális nyitott kapuján át repül be, közben semmin nem megy keresztül. A kapu mögött teljes a sötét.
- New Game esetén 5, Continue esetén 2 másodperc, utána 0,5 másodperc sötétítés, és bármely gomb átugorja, ahogy most.

## Elfogadási feltételek
A számok `JAVASLAT` jelölésűek, kivéve ami a 001-ből származik.

1. Ha a menü betöltődik, akkor hiba nélkül felépül, és a [001](001-main-menu.md) mind a 16 feltétele továbbra is teljesül. A magyar feliratok helyett a fenti angolok állnak.
2. Ha az ablak 1280×720, 1920×1080 vagy 2560×1080, akkor a 3D kép egy pixelkockája 2, 3 és 3 képpont széles, a feliratok pedig a pixelesítés fölött rajzolódnak ki.
3. Ha ugyanabból a menüadatból kétszer készül textúra, akkor a két kép képpontra azonos. A perem padlóján csak a megadott színek vannak.
4. Ha a menüről 1280×720-as kép készül a tűznél, akkor a felső harmadának átlagszínében a kék legfeljebb 10%-kal nagyobb a zöldnél.
5. Ha ugyanezen a képen a tűz körüli 200×200 képpontos rész és a bal alsó 200×200-as rész átlagos fényességét mérjük, akkor a tűznél legalább 4-szer akkora.
6. Ha a menü felépül, akkor pontosan egy padlóköd van benne, a tűztől 2,2 m-en belül van szikra és füst, és nincs benne fekete nap.
7. Ha a játékos végiglép a pontokon, akkor mindig pontosan 1 láng látszik, a kijelölt pont előtt. Beállításoknál és a felülírás kérdésénél is.
8. Ha a menü bármelyik oldala látszik, akkor egyik feliratban sincs magyar szöveg.
9. Ha a New Game repülése véget ér, akkor a kamera a katedrális homlokfala mögött van, a kapunyíláson belül. A teljes út 100 egyenletes pontján legalább 0,5 m-re van minden tömör elemtől.
10. Ha a repülés utolsó, sötétítés előtti képkockájából kép készül, akkor az átlagos fényessége legfeljebb 5%.
11. Ha a menü 1920×1080 felbontáson fut a leggyengébb fejlesztői gépen (AMD Radeon 680M), akkor 30 másodperc átlagában legalább 60 FPS.
12. Ha a katedrális felépül, akkor a kapunyílás legalább 6 m széles és 10 m magas, és nincs benne tömör elem.
13. Ha 1 vagy 2 játékos ül a tűznél, akkor az alakok helye és befoglaló mérete legfeljebb 1 cm-rel tér el a mostanitól.

## Emberi próba
- Ugyanannak a játéknak látszik-e a menü és az első terem?
- Elég sötét-e úgy, hogy a katedrális még lenyűgöző?
- Élő-e a kép, ha egy percig csak nézed?
- Olvasható-e a kopott cím első pillantásra?
- Zavaró-e a durva pixelek vibrálása a lassú kameramozgásnál és a repülés közben?
- Continue után nem túl gyors-e 2 másodperc alatt a kapuig érni?

## Nem része
- Zónák váltogatása a háttérben, a mentéshez igazodó háttér.
- Zónánkénti hang és zene. A tűz és a szél hangja marad.
- Végleges játékcím, végleges játékoskarakter, új menüpontok és beállítások.
- Annak eldöntése, hogy a zónák egy lefelé épült várost alkotnak-e. A katedrális kapuja illik hozzá, de nem dönti el.

## Ütközés
A harcterem feladata (#43) is módosítja a `main_menu.tscn` fájlt. A kettő nem futhat egyszerre.

## Feladatok
| Issue | Feladat | Feltételek | Ettől függ | Jelenet |
|---|---|---|---|---|
| #58 | angol feliratok, kijelölő láng és kopott cím | 7, 8 | – | `main_menu.tscn` |
| #59 | festett felület ferde elemekre és a menü színei | 3 | – | – |
| #60 | átfestett sziklaperem, égbolt és levegő | 2, 4, 6 | #59 | `menu_world.tscn` |
| #61 | átfestett hegyek, viadukt és katedrális | 12 | #60 | – |
| #62 | átfestett lovag, kard, farönk és tábortűz | 13 | #59 | – |
| #63 | repülés a katedrális kapuján át és végső ellenőrzés | 1, 5, 9, 10, 11 | #58, #60, #61, #62 | `menu_world.tscn` |

#58 és #59 egyszerre indulhat. #59 után #60 és #62 párhuzamosan mehet.
