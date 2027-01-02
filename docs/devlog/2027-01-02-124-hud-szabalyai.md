# A HUD sávjainak és elhalványulásának szabályai (#124)
Dátum: 2027-01-02

**Mi készült el:** a kijelző szabályai jelenet nélkül, a `game/src/hud/` mappában: milyen hosszú egy sáv és mennyi van belőle kitöltve, meddig látszik a sárga veszteség, meddig marad egy ellenfél sávja, és mikor melyik elem látszik. Csak számol, nem rajzol, és a játék állapotát nem módosítja. A [010-es specifikáció](../specs/010-hud.md) 2–5., 8–12., 20., 21., 24. és 25. feltételéhez van teszt.

**Miért így:**
- A sáv az életet figyeli, nem külön üzenetet kap a sebzésről. Az élet minden változást külön jelez, ezért a lejáró étel és az ütés biztosan megkülönböztethető.
- Az ellenfél agya sosem felejti el a játékost. Ezért csak az élő ellenfél számít üldözőnek, és külön hívás jelzi, ha az ellenfelek visszamentek a helyükre (`enemies_returned`), és ha a játékos újra belép (`room_entered`).
- **JAVASLAT:** nyitott menünél a HUD nem halványul el, de harc vagy sérülés előhozza, mert a játék a menü alatt sem áll meg. A specifikáció mondata ezzel együtt változott. A menü bezárása után a visszaszámlálás onnan folytatódik, ahol megállt.
- **JAVASLAT:** italváltás, új hatás vagy töltődő állóképesség nyitott menünél nem hozza elő a HUD-ot. Az alacsony élet sávja ekkor is előjön, mert annak mindig látszania kell.
- **JAVASLAT:** az ellenfelek sávjának idejét a menü nem állítja meg.
- **JAVASLAT:** harcon kívül az állóképesség sávja is 4 másodperccel az utolsó változás után kezd elhalványulni. A legnagyobb állóképesség csökkenése nem hozza elő, ahogy az életnél sem.
- **JAVASLAT:** a megjelenés 0,08 másodperc, hogy a 0,1 másodperces határ két képkocka között is teljesüljön.
- **JAVASLAT:** a sárga rész áttetszővé válva tűnik el, nem rövidül. Az 1 képpontos legkisebb kitöltés az állóképességre is érvényes.

**Mit vett észre a QA, és hogyan javítottuk:** a QA és az átnézés elsőre átengedte. Két apróság a #126-ra maradt: nyitott menünél a látható HUD ideje nem indul újra egy új eseménytől, és a specifikáció nem írja le, hogy az alacsony élet sávja menü alatt is előjön. A saját tesztek egy hibát fogtak meg: a láthatóság nem tartotta életben a sávot, amelyre figyelt, így sérüléskor nem jelent meg a HUD. Az 50 próbarontásból egyet nem vettek észre elsőre a tesztek (az állóképesség sávja feltöltődés után kint maradhatott volna), erre készült teszt.

**Ismert hiányok:** a játékban még semmi sem használja. A kirajzolás a #126, a bekötés a harcterembe a #43 része. A gyógyulást a tesztek utánozzák, mert ivás még nincs.

## Patch notes
- Internal: The rules of the HUD are ready: bar lengths, the yellow part after a hit, and when everything fades out; it does not appear in the game yet. (#124)
