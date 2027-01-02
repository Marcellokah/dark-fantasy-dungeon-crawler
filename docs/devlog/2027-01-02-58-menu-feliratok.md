# Menü: angol feliratok, kijelölő láng és kopott cím (#58)
Dátum: 2027-01-02

**Mi készült el:** a menü minden szövege angol, a kijelölt pont előtt apró pixelláng lobog, a cím kopott, faragott kőnek látszik. Elkészült a menü átfestésének specifikációja is: [007](../specs/007-menu-look.md). A táj, a lovag és a kamera útja a #59–#63 része.

**Miért így:**
- Egyetlen láng van, és az követi a kijelölést. Így nem éghet egyszerre kettő.
- A láng a bal margóban ég, ezért a menüpontok helye nem változott.
- A cím a betű képpontrácsán kopik, kép nélkül. Ha a végleges játékcím elkészül, elég átírni a szöveget.
- Az első változatban a cím repedései rontották az olvashatóságot, ezért kevesebb lett belőlük.
- A láng alakja, a cím színei és az angol szövegek `JAVASLAT` jelölésűek.

**Mit vett észre a QA, és hogyan javítottuk:** az 1. kör hiba nélkül átment, csak két apróság volt: a devlog ezen sora kitöltetlen maradt (pótoltuk), és egy teszthiány, lásd lent.

**Ismert hiányok:** a láng mozgását és a cím hangulatát csak játszva lehet megítélni. A háttér még a régi, kék éjszaka. A láng tesztje a helyét és a láthatóságát nézi, a kirajzolását nem: ha a láng átlátszó lenne, a tesztek zöldek maradnának. Ezt a #63 végső ellenőrzése pótolja. A 60 FPS-t Radeon 680M-en nem mértük.

## Patch notes
- New [visual]: A small pixel flame burns in front of the selected menu item.
- Changed [visual]: The title looks like worn, carved stone.
- Changed: The whole menu is in English.
