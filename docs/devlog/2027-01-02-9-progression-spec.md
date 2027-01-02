# Progresszió specifikációja (#9)
Dátum: 2027-01-02

**Mi készült el:** a [002-es specifikáció](../specs/002-progression.md) a progresszióról, a felszerelésről és a buffokról, valamint 11 feladat (#9–#19). Kód még nincs.

**Miért így:**
- A játékban minden szöveg angol, a dokumentáció magyar: [007-es döntés](../decisions/007-angol-jatekszoveg.md).
- Halálkor a futam építése elvész, a tartós fejlődés viszont alig ad erőt. A győzelmet az ügyesség hozza.
- A heavy a paladin kétkezes kalapácsa lett, hogy öt karakter helyett négyet kelljen elkészíteni.
- Marcellokah átnézése után: a parázs mindkét játékosnak jár, az életet adó étel és fejlesztés a jelenlegi életet is növeli, az utolsó boss több bossanyagot ad, és a visszatöltés legfeljebb 40%-kal csökkenhet. A felélesztés a harc specifikációjába kerül.
- Gyógyulni csak ritka növényből főzött itallal lehet, kezdő gyógyital nincs, mert különben túl könnyű lenne a játék.

**Mit vett észre a QA, és hogyan javítottuk:** nem futott QA, mert nincs játékkód. A jutalmak és az árak összhangját egy egyszerű számítás ellenőrizte.

**Ismert hiányok:** a számokat még senki sem próbálta ki játszva. A skillek, a rúnák és az ivás a harc alapjaira várnak, azokhoz külön specifikáció kell.
