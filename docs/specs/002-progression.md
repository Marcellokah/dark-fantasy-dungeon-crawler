# 002: Progresszió, felszerelés és buffok
Állapot: jóváhagyva
Jelenetek: nincs

Amelyik rész `JAVASLAT` jelölésű, azt Claude találta ki, és a specifikációval együtt jóvá lett hagyva. Minden szám kiinduló érték, és hangolható.

## Mit él át a játékos
A Hubban karaktert és fegyvert választ, majd lemegy. Szobáról szobára harcol, növényt szed, és tárgyakat húz magára. A pihenőszobában fellélegzik, és dönt: gyógyitalt főz, buffot készít, vagy a következő bossra tartalékol. Futam közben érezhetően erősödik.

Ha meghal, a futam építése elvész, de sosem tér haza üres kézzel. A Hubban főleg új lehetőségeket nyit: másik fegyvert, új skillt. A győzelmet az ügyessége hozza, nem a szintje.

## Szabályok

### Mi marad meg
| Megmarad | Halálkor vagy a futam végén elvész |
|---|---|
| karakterenkénti XP, szint, skillpont, skillek | páncél, rúnák |
| feloldott fegyverek és szintjük | növények, italok, ételhatások |
| bossanyag | parázs (a futam valutája) és a belőle vett erősítések |

Az XP és a bossanyag a megszerzésekor azonnal mentődik.

### Futam
- Szabályokból generált harci szobák, kézzel tervezett bosstermek és pihenők, 35–45 perc. A részletek: [008](008-room-generation.md).
- **JAVASLAT:** 3 terület, mindegyikben 4 normál szoba, 1 elit szoba, 2 pihenő és 1 boss. A sorrend a 008-as specifikáció öt változatának egyike, például: 3 normál szoba → pihenő → 1 normál és 1 elit szoba → pihenő → boss. Ez 15 harci szoba, 6 pihenő és 3 boss, becsülve 40 perc.

### Jutalom (JAVASLAT)
| Forrás | XP | Parázs | Bossanyag | Növény | Tárgy |
|---|---|---|---|---|---|
| Egy normál szoba ellenfelei összesen | 50 | 50 | – | – | – |
| Normál szoba | – | – | – | 1 (nem vérmoha) | 1: 70% páncél, 30% rúna |
| Elit (a szobájában még 3, két játékosnál 4 normál, összesen 30 XP és 30 parázs) | 50 | 50 | 1 | 2 (nem vérmoha) | 1 rúna és 1 legalább szokatlan páncél |
| Boss az 1. és 2. területen | 150 | 100 | 3 | – | 1 rúna és 1 legalább ritka páncél |
| Az utolsó boss | 150 | – | 5 | – | – |

Az utolsó boss azért ad több bossanyagot, mert a tárgy és a parázs a futam végén úgyis elveszne.

A vérmoha ezen felül, külön szabály szerint terem (lásd: Növények és buffok).

Egy teljes futam 1290 XP és 14 bossanyag. Az „átlagos futam” a számításokban a 2. terület első pihenőjéig tart: 580 XP és 4 bossanyag, ha előtte 3 normál szoba van. Ha csak 2, akkor 530 XP.

### Karakterek
Négy karakter, mind elérhető az elejétől (**JAVASLAT**). Mindegyiknek 3 fegyvere és 4 skillje van. A nevek, a skillek és az alapértékek mind **JAVASLAT**.

| | Assassin | Paladin | Mage | Ranger |
|---|---|---|---|---|
| Szerep | gyors, közeli, kockázatos | szívós, véd és támogat | távoli, területi sebzés | távoli, mozgékony |
| Élet / állóképesség | 80 / 120 | 120 / 100 | 70 / 90 | 90 / 110 |
| 1. fegyver (kezdő) | ikertőr: gyors, hátba szúr | kard és pajzs: hárít | bot: célzott lövedék | hosszú íj: erős, felhúzott lövés |
| 2. fegyver | kampós lánc: magához ránt | buzogány: kibillent | varázskönyv: területet éget | számszeríj: gyors, közelebbi |
| 3. fegyver | ívelt penge: vérzést okoz | kétkezes kalapács: a lassú heavy stílus | pengés bot: közelharci mágus | lándzsa: távolságot tart |
| 1. skill (kezdő) | Árnyéklépés: az ellenfél mögé lép | Pajzsroham: előretör, kibillent | Lángcsapás: robbanó lövedék | Hátraugrás: lő és eltávolodik |
| 2. skill | Méregpenge: a következő ütések mérgeznek | Szent föld: a körben állók kevesebbet sebződnek | Fagygyűrű: lelassít maga körül | Csapda: megfogja, aki belelép |
| 3. skill | Füst: az ellenfelek szem elől vesztik | Eskü: átvállalja a társ sebzésének egy részét, egyedül saját pajzs | Villanás: rövid teleport | Jelölés: a célpont többet sebződik |
| 4. skill | Kivégzés: gyenge ellenfélen hatalmas ütés | Ítélet: nagy lecsapás fényrobbanással | Meteor: lassú, óriási terület | Nyílzápor: területet borít |

- A skillek sorban oldhatók fel, és futamban mind a 4 használható.
- **JAVASLAT:** a skilleknek visszatöltési ideje van, nincs mana. Az állóképesség az ütésé és a gurulásé marad.

### Tartós fejlődés a Hubban
A tartós erő alig számít: maximumon +9,5% élet és +8% fegyversebzés.

**Szint (JAVASLAT):**
- Karakterenként 1–20. A következő szint ára `200 + 50 × (szint − 1)` XP, összesen 12 350 XP, kb. 21 átlagos futam.
- Minden szint +0,5% élet (az alapérték százaléka) és 1 skillpont, a 20. szintig összesen 19.

**Skillek (JAVASLAT az ár és a változat):**
- Az 1. skill kezdettől megvan. A 2., 3. és 4. ára 2, 3 és 4 pont. A 4. skill kb. a 7. átlagos futamban érhető el.
- Minden skillnek van egy másik változata, amely máshogy működik, nem egyszerűen erősebb. Ára az 1. és 2. skillnél 2, a 3. és 4. skillnél 3 pont. A Hubban szabadon váltható.
- A 19 pont pontosan mindenre elég.

**Fegyverek:**
- A futamra egy fegyvert választ, közben nem cserélhető. Fegyver nem esik.
- Bossanyagból old fel és fejleszt. **JAVASLAT:** az anyag közös a karakterek között.
- **JAVASLAT:** a 2. fegyver 6, a 3. fegyver 10 anyag, a sorrend szabad. A fegyver 1–5. szintű, a 2–5. szint ára 3, 5, 7 és 9 anyag. Egy karakter minden fegyvere 88 anyag, kb. 22 átlagos futam.
- **JAVASLAT:** szintenként +2% sebzés. A 3. szint új támadást ad, az 5. szint egyedi tulajdonságot.

### Inventory
- Egy gomb nyitja: **bal oldalon a karakter**, körülötte a helyek, **jobb oldalon a rács**.
- Helyek: sisak, mellvért, nadrág, cipő, fegyver. A fegyveren 3 rúnahely van (**JAVASLAT**). A fegyver nem húzható le.
- A tárgy a helyére húzással kerül fel. Húzás közben a jó hely kiemelve látszik (**JAVASLAT**). Rossz helyre ejtve a tárgy visszakerül oda, ahonnan elindult.
- Foglalt helyre húzva a régi tárgy a rácsba kerül. Ha nem fér el, a csere nem történik meg, és erről jelzés látszik.
- Ha egy tárgy nem fér el a rácsban, nem vehető fel: a földön marad, és erről jelzés látszik.
- Az ablakból kihúzott tárgy a földre esik, a társ felveheti.
- A játék nyitott inventory mellett sem áll meg. **JAVASLAT:** közben lassan lehet sétálni, a gurulás bezárja az ablakot, támadni nem lehet.
- **JAVASLAT:** a rács 10×4 mező. Mellvért és nadrág 2×3, sisak és cipő 2×2, rúna 1×1. A növények külön erszényben vannak, korlát nélkül.
- **JAVASLAT:** rámutatáskor a tárgy a viselt darabbal összehasonlítva látszik. Kontrollerrel: felvesz, mozgat, letesz. Jobb kattintás azonnal felveszi a tárgyat.

### Tárgyak (JAVASLAT)
| Ritkaság | Esély | Tulajdonságok száma |
|---|---|---|
| Közönséges | 60% | 0 |
| Szokatlan | 25% | 1 |
| Ritka | 12% | 2 |
| Legendás | 3% | 2 és egy egyedi hatás |

- A „legalább szokatlan” és a „legalább ritka” tárgynál a megengedett ritkaságok eredeti arányai maradnak. Legalább szokatlan: 62,5% szokatlan, 30% ritka, 7,5% legendás. Legalább ritka: 80% ritka, 20% legendás.
- Alap védelem: sisak 6, mellvért 12, nadrág 8, cipő 4. Területenként ×1, ×1,5 és ×2.
- Kapott sebzés: `sebzés × 100 / (100 + védelem)`. Teljes közönséges készlettel az 1. területen 23%, a 3. területen 37,5% a csökkentés.
- Kevés, nagy tulajdonság: például +8% sebzés, +10% élet, −10% visszatöltési idő. Nincs +1%.
- A rúna a fegyver működését módosítja: például a harmadik ütés gyújt, vagy a hárítás után erősebb a következő ütés.
- Az azonos értékre ható százalékok összeadódnak.
- A skillek visszatöltési ideje étellel és páncéllal együtt legfeljebb 40%-kal csökkenhet.
- Ha páncél változtatja a legnagyobb életet, a jelenlegi élet száma nem nő, legfeljebb az új maximumra csökken. Így páncélcserével nem lehet gyógyulni.
- Ha étel vagy parázsból vett fejlesztés növeli a legnagyobb életet, a jelenlegi élet is ugyanannyival nő. Amikor az étel hatása lejár, a jelenlegi élet legfeljebb az új maximumra csökken.

### Növények és buffok
- Igazán gyógyulni csak főzött itallal lehet, a pihenőszoba magától nem gyógyít. Az életet adó étel és fejlesztés csak annyit gyógyít, amennyivel a maximumot növeli.
- A vérmoha ritka, nem terem minden szobában, mert attól túl könnyű lenne a játék. Gyógyital csak ebből készül.
- **JAVASLAT:** területenként az 5 harci szobából 2 véletlen szobában van 1–1 vérmoha. Ez területenként 1, egy teljes futamban összesen 3 gyógyital. Ha vérmohából ételt készít, ennél kevesebb.
- **JAVASLAT:** a hiányzó vérmoha helyett nem terem más növény, így a buffokból sem lesz több.

| Növény (JAVASLAT) | Étel: 1 növény | Ital: 2 növény |
|---|---|---|
| Vérmoha | +15% élet | 40% élet gyógyítása 1,5 másodperc alatt |
| Hamugyökér | +10% sebzés | +25% sebzés 20 másodpercig |
| Csontvirág | +15 védelem | +50 védelem 20 másodpercig |
| Ködfű | +15% állóképesség | kétszeres állóképesség-töltődés 20 másodpercig |
| Holdbogyó | −10% visszatöltési idő | azonnal feltölti a skilleket |

- **Étel:** a pihenőszobában fogyasztható, a hatása a következő pihenőszobáig tart. Egyszerre legfeljebb 3 lehet. **JAVASLAT:** mindhárom különböző.
- A futam üres övvel indul, kezdő gyógyital nincs. Az első gyógyital legkorábban az 1. pihenőben főzhető.
- **Ital:** harc közben iható. **JAVASLAT:** 4 hely van az övön, és a gyógyital is ezt foglalja. Ugyanaz a hatás nem halmozódik, hanem újraindul.
- **JAVASLAT:** az ivás 1 másodperc, és megszakítható: ha közben megütik, az ital megmarad, de nem hat.

### Pihenőszoba
- Nincs ellenfél. Itt lehet főzni, enni és parázsból fejleszteni.
- **JAVASLAT:** a parázs négy dologra költhető: +8% élet, +8% állóképesség, +5% sebzés vagy +8% skillerő. Mindegyik legfeljebb 5-ször vehető meg.
- **JAVASLAT:** az első fejlesztés 50 parázs, és minden vásárlás 10-zel drágítja a következőt, bármelyiket is választja. Események és titkos fülkék nélkül egy teljes futamban 10 vásárlásra elég, és minden pihenőben jut legalább egyre.

### Két játékos
- A hálózat külön feladat, de a szabályok már erre készülnek.
- A páncél, a rúna és a növény közös: azé, aki felveszi. Mindegyik átadható a földre dobással.
- **JAVASLAT:** két játékosnál kétszer annyi növény és tárgy esik, hogy a gyógyítás mindkettőnek elég legyen.
- Ami a fejlődést adja (parázs, XP, bossanyag), azt mindkét játékos teljes értékben megkapja, bárki veszi fel. Ezekből nem esik dupla mennyiség.
- A futam akkor ér véget, ha mindkét játékos a földön van vagy meghalt. Egyedül játszva a halál azonnal a futam vége.
- A társ életbüntetéssel feléleszthető. A részletei a harc specifikációjába kerülnek.

### Angol nevek
A játékban minden szöveg angol ([007](../decisions/007-angol-jatekszoveg.md)). A specifikáció magyarul írja le a szabályokat, a játékban ezek a nevek jelennek meg. A nevek mind **JAVASLAT**.

| Karakter | Fegyverek (1–3.) | Skillek (1–4.) |
|---|---|---|
| Assassin | Twin Daggers, Hooked Chain, Curved Blade | Shadow Step, Venom Blade, Smoke Veil, Execute |
| Paladin | Sword and Shield, Mace, Greathammer | Shield Charge, Hallowed Ground, Oath, Judgement |
| Mage | Staff, Spellbook, Bladed Staff | Flame Burst, Frost Ring, Blink, Meteor |
| Ranger | Longbow, Crossbow, Spear | Backstep Shot, Snare Trap, Hunter's Mark, Arrow Rain |

| Magyarul | A játékban | Magyarul | A játékban |
|---|---|---|---|
| vérmoha | Bloodmoss | sisak | Helmet |
| hamugyökér | Ashroot | mellvért | Chestplate |
| csontvirág | Bonebloom | nadrág | Leggings |
| ködfű | Mistgrass | cipő | Boots |
| holdbogyó | Moonberry | fegyver | Weapon |
| gyógyital | Healing Potion | rúna | Rune |
| étel / ital | Food / Potion | közönséges | Common |
| parázs | Embers | szokatlan | Uncommon |
| bossanyag | Boss Essence | ritka | Rare |
| pihenőszoba | Rest Room | legendás | Legendary |

## Elfogadási feltételek
1. Ha a játékosnál 2 páncél, 1 rúna, 3 növény és 120 parázs van, és meghal, akkor a Hubban mindegyikből 0 van. Az addig szerzett XP és bossanyag változatlan.
2. Ha egy 1. szintű karakter 450 XP-t szerez, akkor 3. szintű, 2 skillpontja van, és 0 XP-nél tart a következő szint felé.
3. Ha 12 350 XP fölött szerez XP-t, akkor 20. szintű marad, összesen 19 kapott skillponttal.
4. Ha 5 pontja van, és a 2. skill nincs feloldva, akkor a 3. nem vehető meg. A 2. megvétele után 3 pontja marad, és a 3. megvehető.
5. Ha egy 120 alapéletű paladin 20. szintű, akkor felszerelés nélkül 131 élete van (131,4 lefelé kerekítve).
6. Ha 7 bossanyaga van, és feloldja a 2. fegyvert, akkor 1 anyag marad, és a fegyver 1. szintű. 5 anyaggal a feloldás nem történik meg, és az 5 anyag megmarad.
7. Ha egy fegyver 5. szintű, akkor a sebzése az 1. szintű 108%-a.
8. Ha a sisakot a sisakhelyre húzza, akkor felkerül, és a védelem 6-tal nő. Ha a cipőhelyre húzza, akkor visszakerül az eredeti mezőire, és a védelem nem változik.
9. Ha a rács tele van, és egy 2×2-es sisakot cserél egy másik 2×2-esre a rácsból, akkor a csere sikerül, és egy tárgy sem vész el.
10. Ha minden tárgyat egyszer felvesz és levesz, akkor minden érték pontosan az eredeti.
11. Ha 50/100 élete van, és +10% életet adó páncélt vesz fel, akkor 50/110 lesz. Levétel után 50/100.
12. Ha 30 védelemnél 100 sebzés éri, akkor 77 életet veszít (100 × 100 / 130, kerekítve).
13. Ha az inventory 5 másodpercig nyitva van, akkor a játékidő is 5 másodpercet halad, és a játékos közben sebezhető.
14. Ha 3 ételhatás aktív, akkor a 4. étel nem fogyasztható el, és a növény megmarad. A következő pihenőszobába lépve az aktív hatások száma 0.
15. Ha 2 vérmohából gyógyitalt főz, akkor 0 vérmoha marad, és 1 itallal több van. Ha mind a 4 övhely tele van, a főzés nem indul el, és a növény megmarad.
16. Ha 100 a legnagyobb élete, és 30 életnél gyógyitalt iszik, akkor 1,5 másodperccel a megivása után 70 élete van (±1). 80 életnél 100-ig gyógyul.
17. Ha 150 parázzsal lép az első pihenőszobába, akkor két fejlesztést vehet (50 és 60), és 40 marad. A harmadik (70) nem vehető meg.
18. Ha egy szimuláció a jutalomtáblázat szerint végigmegy egy teljes futamon, és mindig vásárol, amikor tud, akkor összesen 10 fejlesztést vesz, és mind a 6 pihenőben legalább egyet.
19. Ha 10 000 véletlen tárgy készül rögzített véletlenmaggal, akkor a ritkaságok aránya 60, 25, 12 és 3%, legfeljebb ±1,5 százalékpont eltéréssel.
20. Ha 15 harci szoba növényei generálódnak egy játékosnak, akkor pontosan 6 vérmoha van, területenként 2 különböző szobában, és 18 más növény. Két játékosnál 12 és 36, a vérmoha ugyanúgy területenként 2 szobában.
21. Ha új futam indul, akkor az övön 0 ital, az erszényben 0 növény van.
22. Ha egy karakter, fegyver, skill, tárgy, növény vagy valuta neve megjelenik, akkor az „Angol nevek” táblázat angol neve látszik. Magyar szöveg egyik képernyőn sincs.
23. Ha 50/100 élete van, és vérmohából készült ételt eszik, akkor 65/115 lesz. Ha helyette parázsból vesz +8% életet, akkor 58/108. Ha az étel hatása 110/115 életnél jár le, akkor 100/100 lesz.
24. Ha egy skill visszatöltési ideje 10 másodperc, és 4 páncél meg 1 étel egyenként −10%-ot ad, akkor 6 másodperc lesz, nem 5.
25. Ha a rács tele van, és a játékos felvenne egy tárgyat, akkor a tárgy a földön marad, a rács nem változik, és megjelenik a jelzés.
26. Ha 10 000 „legalább ritka” tárgy készül rögzített véletlenmaggal, akkor 80% ritka és 20% legendás. 10 000 „legalább szokatlan” tárgynál 62,5% szokatlan, 30% ritka és 7,5% legendás. Az eltérés legfeljebb ±1,5 százalékpont.
27. Ha az utolsó boss meghal, akkor 150 XP és 5 bossanyag jár érte, parázs és tárgy nem. Egy teljes futam összesen 1290 XP és 14 bossanyag.
28. Ha két játékosnál egy 100 parázst adó boss meghal, akkor mindkét játékos parazsa 100-zal nő.
29. Ha két játékosból az egyik meghalt vagy a földön van, akkor a futam folytatódik. Ha mindkettő, akkor véget ér.

## Emberi próba
- Nehéz döntés-e, hogy mit főzz, vagy mindig ugyanazt választod?
- Elég-e a gyógyulás? Főleg az első futamokban, amikor még sokat sebződsz.
- Erősebbnek érzed-e magad a futam végére?
- Van-e kedved újraindítani halál után, pedig a tartós erő alig nő?
- Izgalmas vagy bosszantó, hogy az inventory nem állítja meg a játékot?
- Jó érzés-e húzni a tárgyakat, vagy a rács rendezgetése feltart?
- Más játék-e ugyanaz a karakter egy másik fegyverrel?
- Két játékosnál jó hangulatú-e az osztozkodás?

## Nem része
- Pályagenerálás és szobák ([008](008-room-generation.md)), ellenfelek és bossok tervezése.
- A harc alapjai: mozgás, ütés, gurulás, célkövetés. Ezek kellenek a skillek és rúnák előtt.
- A skillek és rúnák végleges listája és animációi.
- Hálózat.
- A társ felélesztésének részletei: idő, életbüntetés, megszakítás. A harc specifikációjába kerülnek. Kiinduló javaslat a [20-as PR megjegyzésében](https://github.com/Marcellokah/dark-fantasy-dungeon-crawler/pull/20#issuecomment-8305588968).
- Futam közbeni kilépés és folytatás.
- A Hub helyszíne és működése ([011](011-hub.md)).
- A Hub története, valamint a nevek kánonná tétele. Ehhez `/story` kell.
- Kereskedő, küldetés, tárgykészítés a főzésen kívül.

## Feladatok
| Issue | Feladat | Feltételek | Ettől függ | Jelenet |
|---|---|---|---|---|
| #9 | Értékek, módosítók és sebzésképlet | 11, 12, 24 | nincs | – |
| #10 | Karakterek adatai, XP, szint és skillpontok | 2, 3, 4, 5, 22 | #9 | – |
| #11 | Bossanyag, fegyverek feloldása és szintje | 6, 7 | #9 | – |
| #12 | Tárgyak, ritkaság és véletlen generálás | 19, 22, 26 | #9 | – |
| #13 | Inventory-rács és felszerelés logikája | 8, 9, 10, 25 | #12 | – |
| #14 | Növények, főzés, ételek és italok | 14, 15, 16, 22, 23 | #9 | – |
| #15 | Tartós fejlődés mentése | 1 | #10, #11 | – |
| #16 | Futam: jutalmak, vérmoha, parázs és halál | 1, 17, 18, 20, 21, 23, 27, 28, 29 | #13, #14, #15 | – |
| #17 | Inventory-képernyő | 8, 13, 22, 25 | #13 | `inventory_screen.tscn` |
| #18 | Pihenőszoba képernyője | 14, 15, 17, 22 | #16 | `rest_screen.tscn` |
| #19 | Hub: a kovácsműhely képernyője ([011](011-hub.md)) | 6, 22 | #145 | `forge_screen.tscn` |
| #150 | Hub: az oltár képernyője ([011](011-hub.md)) | 4, 22 | #145 | `altar_screen.tscn` |

Sorrend, egy soron belül párhuzamosan:
1. #9
2. #10, #11, #12, #14
3. #13, #15
4. #16, #17, #145
5. #18, #19, #150

Előbb a harc alapjai kellenek, ezért még nincs feladata: a skillek és rúnák működése, a 3. és 5. fegyverszint újdonsága, az ivás harc közben, a földre dobott tárgyak, valamint a séta és a sebződés nyitott inventory mellett.
