# A Gótikus kripta hangképe (#120)
Dátum: 2027-01-02

**Mi készült el:** a kriptának saját hangja van: mély, halk légmozgás, minden fáklyánál ropogás, és 8–20 másodpercenként egy távoli hang véletlen irányból. Ez csöppenés, lánc, kőpergés, nagyon ritkán harang. Minden effekt kőtermes visszhangot kap. Jelre 1 másodperc alatt az egész elnémul, később ez lesz a csapda „hirtelen csend” jele.

**Miért így:** a hangkép a zóna adataihoz tartozik, így más zónához csak adat és hangfájl kell, és a generált szobák is megkapják. A visszhang is a zóna adata: belépéskor kerül a World hangcsatornára, kilépéskor lekerül. A légmozgás és a fáklyák nem a közös lejátszóból szólnak, mert az a távoli hangokat elhagyhatja, egy fáklya viszont nem hallgathat el végleg. Ezért a 32-es határba sem számítanak bele.

**Mit vett észre a QA, és hogyan javítottuk:** még nem futott.

**Ismert hiányok:** a hangerők és a visszhang erőssége kiinduló érték, hallani Claude nem tudja őket. A légmozgás 17 másodpercenként ismétlődik: ki kell próbálni, feltűnő-e. A többi kilenc zóna néma.

## Patch notes
- New: The Gothic Crypt has its own soundscape: moving air, crackling torches, and far drips, chains and falling stones.
