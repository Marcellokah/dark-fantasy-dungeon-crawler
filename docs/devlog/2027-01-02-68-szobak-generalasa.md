# A szobák generálásának szabályai (#68)
Dátum: 2027-01-02

**Mi készült el:** a [008-as specifikáció](../specs/008-room-generation.md) a szobák generálásáról, a [010-es döntés](../decisions/010-generalt-szobak.md), és 17 feladat (#68–#84). A `CLAUDE.md`, a 002-es specifikáció, a zónák, a nyitott kérdések és a külső eszközök listája követi. Játékkód nem változott.

**Miért így:** a harci szobák szabályokból épülnek, hogy minden futam más legyen, de a szobák száma és a jutalom kötött. Így a már jóváhagyott fejlődés és a parázsárak érvényben maradnak. Ezt szimuláció ellenőrizte: a 216 lehetséges területsorrendből azok buktak el, amelyekben a 2. területen az elit közvetlenül az első pihenő előtt, a 3. harcként jött, ezért ez a sorrend kimaradt. A maradék 125-ben minden pihenőben jut legalább egy fejlesztésre.

**Mit vett észre a QA, és hogyan javítottuk:** mindkét átnézés elsőre PASS lett, hat apró pontatlansággal. A „csapdaszoba” szó két dolgot jelentett, nem derült ki, hogy a záródó ajtó a bejáratot is elzárja, és az egyforma ajtópárok újrasorsolása elrontotta volna a 70%-os arányt. A 002-ben hiányzott a két játékosra számolt létszám és az, hogy az események több parazsat adhatnak. A 004-es döntés nem hivatkozott a 010-esre. Mindet javítottuk.

**Ismert hiányok:** a több ellenfél elleni harcnak még nincs specifikációja, a végigjátszható futam (#79) erre vár. A haldokló vándor története sincs megírva.

## Patch notes
- Internal: Rules for generated rooms, doors and events are decided; they do not appear in the game yet. (#68)
