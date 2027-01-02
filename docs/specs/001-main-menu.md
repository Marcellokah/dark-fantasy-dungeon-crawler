# 001: Főmenü a tábortűznél
Állapot: jóváhagyva
Jelenetek: nincs

## Mit él át a játékos
Indításkor egy sziklaperemen égő tábortüzet lát. A karaktere a tűznél ül, mellette egy üres farönk és egy földbe szúrt kard jelzi a társ helyét. Mögöttük ködös völgy, a távolban óriási romos katedrális a holdfényben. A kép él: lobog a tűz, mozognak az árnyékok, lassan úszik a köd és a kamera. A menü a kép szélén áll, nem takarja a tájat.

Amikor elindítja a játékot, a kamera a katedrális felé repül, és a kép sötétbe vált.

A hangulat mintája a Borderlands főmenüje: a menü mögött a saját csapatod látszik. A látvány a saját pixelart stílusunk ([004](../decisions/004-pixelart.md)).

## Szabályok

### Menüpontok
| Pont | Működés |
|---|---|
| Continue | Az egyetlen mentést folytatja. Mentés nélkül nem látszik. |
| New Game | Új játékot kezd. Ha van mentés, előbb rákérdez a felülírásra. |
| Join Friend | Szürke, „coming soon” jelzéssel, nem választható. |
| Settings | Fő hangerő, zene, effektek és teljes képernyő. |
| Quit | Kilép a játékból. |

- Induláskor a Continue van kijelölve, mentés nélkül a New Game.
- Egérrel, billentyűzettel és kontrollerrel is végig kezelhető. A kijelölés a lista végén az elejére ugrik, és kihagyja a Join Friend pontot.
- A menüpontok neve angol, ahogy az ötletben szerepelt.
- A felülírás kérdésénél a „Cancel” az alapértelmezett.

### Mentés
- Egy mentés van.
- New Game a megerősítés után azonnal új mentést hoz létre. Amíg nincs megerősítve, a régi mentés nem változik.
- A sérült mentést a játék nem törli. A Continue ilyenkor szürke, „corrupted save” felirattal.
- A mentés itt csak annyit tárol, amennyi az indításhoz kell: a formátum verzióját és a betöltendő pályát. A játékállás mentése külön feladat.

### Indítás
- A kamera New Game esetén 5, Continue esetén 2 másodpercig repül. Mindkettő hangolható.
- Repülés közben bármely gomb vagy kattintás azonnal a sötétítéshez ugrik. A sötétítés 0,5 másodperc.
- Indítás után a menü nem fogad újabb választást.
- Amíg nincs első pálya, a New Game és a Continue a jelenlegi `main.tscn` jelenetet tölti be. A cél beállítható. A harcterem elkészülte után mindkettő oda visz, a régi, `main.tscn`-re mutató mentéssel is ([005](005-combat.md)). A hub elkészülte után mindkettő a hubba visz ([011](011-hub.md)).

### Ülőhelyek
- Két hely van, mert a játék legfeljebb kétszemélyes online co-op lesz ([006](../decisions/006-ketszemelyes-coop.md)).
- Foglalt helyen karakter ül, szabad helyen üres farönk és földbe szúrt kard látszik.
- A menü a játékosok listájából rakja ki a helyeket, így a co-op később a menü átírása nélkül csatlakozhat.
- Amíg nincs végleges játékoskarakter, egy egyszerű, kockás helyettesítő alak ül a tűznél.

### Settings
- Fő hangerő 0–100%, 5%-os lépésekben, és teljes képernyő be/ki.
- A fő hangerő alatt külön Music és Effects csúszka, szintén 0–100% és 5%-os lépések, 100% alapértékkel. A menü hangjai az Effects alá tartoznak ([009](009-audio.md)).
- A változás azonnal érvényes, és újraindítás után is megmarad. Alapérték 80% és teljes képernyő.

### Hang
- Tűzropogás és halk szél szól, a menüpontoknak rövid hangja van.
- Menüzene szól: 2 másodperc alatt úszik be, a vége után 20 másodperc szünetet tart, és a repülés végére elhal. A részletek: [009](009-audio.md).

## Elfogadási feltételek
1. Ha nincs mentés, akkor 4 pont látszik (New Game, Join Friend, Settings, Quit), és a New Game van kijelölve.
2. Ha van érvényes mentés, akkor 5 pont látszik, és a Continue van kijelölve.
3. Ha a mentés sérült, akkor a játék hiba nélkül elindul, a Continue nem választható, és a fájl tartalma nem változik.
4. Ha a játékos 5 látható pontnál a Continue-ról 4-szer lefelé lép, akkor a kijelölés sorrendje: New Game, Settings, Quit, Continue.
5. Ha a Join Friend pontra kattint, akkor nem történik semmi, és a kijelölés sem változik.
6. Ha nincs mentés, és a New Game pontot választja, akkor 1 mentés jön létre, és elindul az 5 másodperces repülés (±0,1 s).
7. Ha van mentés, és a New Game pontot választja, akkor megjelenik a kérdés a „Cancel” kijelölésével. „Cancel” után a mentés bájtra azonos marad, és a repülés nem indul el.
8. Ha a felülírást megerősíti, akkor továbbra is 1 mentés van, az új játék adataival.
9. Ha a Continue pontot választja, akkor a 2 másodperces repülés (±0,1 s) után a mentésben szereplő pálya töltődik be. Kivétel a `main.tscn`: a harcterem elkészülte után az ilyen mentés a harctermet tölti be. A hub elkészülte után a `main.tscn`-re és a harcteremre mutató mentés is a hubot tölti be ([011](011-hub.md)).
10. Ha repülés közben megnyom egy gombot, akkor a sötétítés 0,1 másodpercen belül elkezdődik, és a pálya egyszer töltődik be.
11. Ha indításkor 10-szer gyorsan megnyomja a gombot, akkor is csak 1 indítás történik.
12. Ha 1 játékos van, akkor 1 karakter és 1 üres hely látszik. Ha 2, akkor 2 karakter és 0 üres hely.
13. Ha a hangerőt 80%-ról 3 lépéssel csökkenti, akkor 65% lesz, és újraindítás után is 65%. 0% alá és 100% fölé nem állítható.
14. Ha a teljes képernyőt átkapcsolja, akkor az ablak azonnal vált, és újraindítás után is úgy marad.
15. Ha az ablak 1280×720, 1920×1080 vagy 2560×1080, akkor minden menüpont teljes egészében látszik, és nem takarja a karaktereket.
16. Ha a menü 1920×1080 felbontáson fut a fejlesztői gépen (AMD Radeon 680M), akkor 30 másodperc átlagában legalább 60 FPS.

## Emberi próba
- Gyönyörű és hatalmas-e a táj, és elég dark fantasy-e?
- Élő-e a kép, ha egy percig csak nézed?
- Jól olvasható-e a menü a háttér előtt?
- Jó-e az 5 és a 2 másodperces repülés sokadszorra is?
- Érthető-e az üres farönkből és a kardból, hogy oda egy társ jön?
- Jól szól-e a tűz és a szél?

## Nem része
- Online csatlakozás, meghívás és a társ valódi megjelenése.
- Játékállás mentése, több mentési hely.
- Karakterkészítés, végleges játékoskarakter és felszerelés.
- Az első pálya, grafikai beállítások, gombkiosztás, fordítás.

## Feladatok
#6, kész.
