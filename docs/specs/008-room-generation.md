# 008: Szobák generálása
Állapot: jóváhagyva
Jelenetek: game/scenes/rooms/room.tscn, game/scenes/rooms/room_door.tscn, game/scenes/rooms/blood_altar.tscn, game/scenes/rooms/cursed_chest.tscn, game/scenes/rooms/gauntlet.tscn, game/scenes/rooms/dying_wanderer.tscn, game/scenes/run/run.tscn, game/scenes/hub/chain_lift.tscn

A projektgazda döntései **(döntés)** jelölést kaptak. Minden más, köztük minden szám, **JAVASLAT**: a specifikációval együtt jóvá lett hagyva, de kiinduló érték, és hangolható.

## Mit él át a játékos
Kinyílik két ajtó. Az egyiken sisakot faragtak a kőbe, a másikon rúnát, és a rúna alatt koponya van: ott nehezebb lesz. Választ, belép, és a küszöbről felméri a termet. Hárman őrködnek a fénynél, de az oszlop mögött is mozog valami. Eldönti, kit csal ki először.

Nem tudja fejből, mi jön, mert minden futam más. Mégis tanulható: ismeri a jeleket, és tudja, hogy a túl sok csont a padlón rosszat jelent. Lejjebb bonyolultabbak a terek és veszélyesebbek az ellenfelek. Nehéz szoba után fellélegzik, a pihenő előtt viszont mindig megizzad.

## Szabályok

### Alapelvek
- A harci szobát a játék építi fel szabályokból és kész elemekből. A bossterem és a pihenőszoba kézzel tervezett. **(döntés)**
- Minden futamnak van egy magszáma. Ugyanaz a magszám és ugyanazok a választások ugyanazt a futamot adják.
- Egy ajtó mögötti szoba tartalma nem függ attól, hogy a játékos korábban melyik ajtókat választotta. A nehézség nem igazodik a teljesítményéhez. **(döntés)**
- Ha egy szoba megsért egy szabályt, a játék újat készít. 20 sikertelen próba után egy egyszerű, biztosan jó termet ad.

### A terület felépítése
- Egy területen mindig 4 normál szoba, 1 elit szoba, 2 pihenő és 1 boss van. A sorrend változik. **(döntés)**
- Az első pihenő a 2. vagy a 3. harc után jön, a második az 5. után, közvetlenül a boss előtt.
- Az elit a 3., a 4. vagy az 5. harc, de ha a 3., akkor az első pihenő közvetlenül előtte van.

Így öt sorrend lehetséges (N: normál, E: elit, P: pihenő, B: boss):

| | Sorrend |
|---|---|
| A | N N P E N N P B |
| B | N N P N E N P B |
| C | N N P N N E P B |
| D | N N N P E N P B |
| E | N N N P N E P B (a 002-es specifikáció eredeti sorrendje) |

A hatodik lehetőség (N N E P N N P B) azért esett ki, mert a 2. területen nem jutna minden pihenőben parázsfejlesztésre.

- Egy futam három zónán vezet át: egy felső, egy középső és egy alsó zónán. Az elsőt a játék sorsolja. Az 1. és a 2. boss után két ajtó nyílik két különböző zónába a következő mélységből. A Fekete nap ebben nem szerepel.

### Ajtók
- Normál szoba előtt két ajtó közül lehet választani **(döntés)**. Kivétel a terület első szobája: oda a futam kezdete vagy a zónaajtó vezet. Pihenőbe és bosshoz egy ajtó visz.
- Az ajtó jele mutatja a tárgy fajtáját (páncél vagy rúna), a növény fajtáját és a veszélyt. **(döntés)** Az ellenfeleket, az alaprajzot és a csapdát nem árulja el.
- A két ajtó tárgyban vagy növényben mindig különbözik. Ha egyformák lennének, az egyik növénye változik, a tárgya nem. Páncél 70, rúna 30% eséllyel van rajta, a négy növény egyformán gyakori.
- A vérmoha nem az ajtóhoz, hanem a szoba sorszámához tartozik, és nem jelzi semmi. Így rossz választással nem lehet elveszíteni.
- **Nehéz ajtó:** a tárgy legalább szokatlan. **(döntés)** Az XP, a parázs és a növény ugyanannyi.
  - Területenként 1 vagy 2 választásnál van, a D sorrendnél mindig 1-nél. Mindig csak az egyik ajtó nehéz.
  - Nem jöhet közvetlenül elit vagy másik nehéz ajtó után, hacsak nincs köztük pihenő.
- **Elit szoba:** két ajtó, két különböző elit faragott alakjával. A jutalom ugyanaz. Ha a zónában csak egy elit van, egy ajtó nyílik.
- **Két játékos:** az ajtó csak akkor nyílik, ha mindketten legfeljebb 2 méterre állnak tőle. Együtt lépnek át. **(döntés)** Ha az egyikük a földön van, előbb fel kell éleszteni. Ha meghalt, a másik egyedül nyitja.
- Választás után a másik ajtó végleg bezárul. A közvetlenül előző szobába a következő választásig vissza lehet menni.

### A nehézség
Minden szoba pontokat kap, ebből vásárol ellenfelet. Egy egyszerű ellenfél 1, egy erősebb 2, egy veszélyes 3 pont.

| Terület | Nyitó | Közép | Csúcs | Nehéz közép | Nehéz csúcs | Elit mellett |
|---|---|---|---|---|---|---|
| 1. | 3 | 4 | 5 | 6 | 8 | 3 |
| 2. | 5 | 7 | 9 | 11 | 13 | 5 |
| 3. | 8 | 10 | 13 | 15 | 18 | 8 |

- Nyitó a terület első harca, csúcs a közvetlenül pihenő előtti, közép a többi. Elit szobában mindig az utolsó oszlop számít.
- Egy szobában 3–6 ellenfél van, az elit mellett pontosan 3. 3 pontos ellenfél csak a 2. területtől jöhet.
- A nyitó szobában csak egyféle ellenfél van, és az első csoport egyetlen ellenfél. Itt tanulható meg az új zóna ellenfele.
- **Két játékosnál** a pontszám 1,5-szeres, felfelé kerekítve, legfeljebb 24. Az ellenfelek száma 4–8, az elit mellett 4. A nyitó szobában legfeljebb 7, mert az első egyedül áll, a többi pedig két csoportban (`JAVASLAT`).
- Normál szobáért mindig összesen 50 XP és 50 parázs jár, az elit szobáért 80 és 80. Ebből az elit 50-et ad. A többit az ellenfelek egyenlően osztják el, a maradék egyesével az elsőkhöz kerül. Így a jutalom nem függ az ellenfelek számától.

### Az alaprajz
| Alaprajz | Mitől más | Hol |
|---|---|---|
| Hosszú csarnok | oszlopsor, messzire ellátni | minden terület |
| Törött terem | leomlott fal osztja ketté, két átjáróval | minden terület |
| Sarokterem | L alak, a második fele nem látszik a bejárattól | minden terület |
| Keresztterem | négy szárny, középen nyílt tér | a 2. területtől |
| Galéria | emelt járda körben, két feljáróval | a 2. területtől |
| Verem | mély közép, lépcsőzetes szélek | a 3. területen |

- Ugyanaz az alaprajz nem jöhet kétszer egymás után, és egy területen legfeljebb kétszer szerepelhet.
- A szoba 24–40 méter hosszú és 14–28 méter széles. Az átjárók legalább 4 méter szélesek.
- **Harcolható tér:** minden ellenfélcsoportnál van egy legalább 4 méter sugarú, akadálytalan kör. Ekkora hely kell a guruláshoz és a kamerának.
- **Biztonságos küszöb:** a bejárattól 14 méteren belül nincs látható ellenfél. A csontváz 12 méterről vesz észre.
- **Csoportok:** az ellenfelek 1–3 fős csoportokban állnak. Két csoport között legalább 10 méter vagy fal van, hogy egyenként is kicsalhatók legyenek.
- **Bejárható:** a bejárattól minden ellenfélhez, tárgyhoz, növényhez és kijárathoz el lehet jutni. Nincs olyan hely, ahonnan nem lehet kijönni.
- **Tájékozódás:** minden szobában van egy messziről látszó tereptárgy. A kijáratoknak saját fényük van, és a harc végén fellobban.
- Minden szobában legalább egy elem a zóna saját elemei közül való ([004](004-remaining-zones.md)).

### A harc menete
- Az ellenfelek többnyire már bent vannak, amikor a játékos belép: őrködnek, esznek vagy fekszenek. Területenként legfeljebb egy szoba csapda. **(döntés)**
- A továbbvezető ajtók akkor nyílnak, ha minden ellenfél meghalt. A tárgy ekkor jelenik meg a terem közepén. A növény kezdettől látszik.
- A bejárat nyitva marad (kivétel a záródó ajtós csapda), de az ellenfelek nem lépik át. Ha 5 másodpercig senki nincs a szobában, az élők visszamennek a helyükre, és teljes életük lesz. A halottak halottak maradnak.

**Csapda:**
- Egy területen 60% eséllyel van. Nem lehet nyitó, elit vagy olyan szoba, amely előtt nehéz ajtó volt.
- Két fajtája van. **Záródó ajtó:** amikor a játékos a terem közepére ér, a bejárat is bezárul mögötte a harc végéig, és új ellenfelek jönnek. **Felkelő holtak:** a padlón fekvők egy része felkel.
- A szoba pontszáma nem nő. Legfeljebb az ellenfelek fele rejtőzik el.
- Mindig van legalább két apró jel, amely az indulás előtt látható vagy hallható: friss vér, túl sok csont, karcolás a rács alatt, hirtelen csend. **(döntés)**
- Az indulás és az első ütés között legalább 1,5 másodperc telik el.
- Két játékosnál a záródó ajtó csak akkor indul, ha mindketten bent vannak.

### Eseményszobák
- Területenként egyszer, egy normál szoba után egy harmadik, kisebb ajtó is nyílik. Kihagyható. **(döntés)** A jele megmutatja, melyik esemény van mögötte.
- Nem a terület első harca után jön, és mindig harc következik utána, nem pihenő. Így az átoknak van súlya.
- Az esemény után a játékos visszatér, és ugyanaz a két ajtó várja.
- Egy futamban minden esemény legfeljebb egyszer szerepel. Négyféle van **(döntés)**:

| Esemény | Mi történik |
|---|---|
| **Véroltár** | Feláldozza a legnagyobb élete 30%-át, és kap egy fejlesztést a futam végéig: +8% állóképesség, +5% sebzés vagy +8% skillerő, ő választ. Ez a parázsfejlesztések 5-ös határába beleszámít, de az árukat nem emeli. Ha legfeljebb 30% élete van, az oltár nem fogadja el. |
| **Csapdaszoba** | Ellenfél nincs. Három akadály jön egymás után, a zóna veszélyeiből. Egy hiba a legnagyobb élet 15%-a. A végén legalább szokatlan tárgy vár, és a csapdák leállnak. Bármikor vissza lehet fordulni. |
| **Elátkozott láda** | Legalább ritka tárgyat ad. Cserébe a következő pihenőig tart egy átok: +20% kapott sebzés, feleannyi állóképesség-töltődés vagy feleannyi gyógyulás. Az átok a nyitás előtt látszik. |
| **Haldokló vándor** | Ha 1 növénnyel segít, egy rúnát kap, és egy darabot a történetből. Ha kifosztja, 60 parazsat. El is mehet. A szövege és a szereplő `/story` után készül, addig ez az esemény nem jelenik meg. |

- **Két játékosnál** az oltárnál ki-ki magának áldoz és kap. A láda és a csapdaszoba két tárgyat ad, az átok mindkettőjükre hat. A vándornál egyszer lehet dönteni, a segítség két rúnát ér.

### Titkos fülke
- Egy normál szobában 20% eséllyel van, területenként legfeljebb egy. **(döntés: ritka legyen)**
- Repedt fal vagy félreeső zug rejti. A repedt falat egy ütés kinyitja.
- 15 parázs vagy egy történetdarab van benne, fele-fele eséllyel. Amíg nincs megírt történet, mindig parázs.
- Egy futamban így legfeljebb 45 parázs jön, kevesebb, mint a legolcsóbb fejlesztés ára.

### Mi kell egy új zónához
Generálni csak olyan zónában lehet, amelyben megvan:
- látvány ([003](003-zone-look.md)) és legalább 3 saját elem;
- legalább egy 1 és egy 2 pontos ellenfél, a 2. és 3. területen egy 3 pontos is;
- legalább egy elit, a teljes választáshoz kettő;
- egy bossterem és egy pihenőszoba.

Ha ezek készen vannak, az új zóna adatfájl, nem új kód.

### Angol nevek
| Magyarul | A játékban | Magyarul | A játékban |
|---|---|---|---|
| véroltár | Blood Altar | elátkozott láda | Cursed Chest |
| csapdaszoba | The Gauntlet | haldokló vándor | Dying Wanderer |

## Elfogadási feltételek
1. Ha ugyanazzal a magszámmal és ugyanazokkal a választásokkal két futam készül, akkor minden szoba, ajtó, ellenfél és jutalom azonos. 100 különböző magszámból legalább 99 különböző futam lesz.
2. Ha 10 000 terület készül rögzített véletlenmaggal, akkor mindegyikben 4 normál, 1 elit, 2 pihenő és 1 boss van, és csak az A–E sorrend fordul elő, mindegyik legalább 1500-szor.
3. Ha egy szimuláció mind a 125 területsorrenden végigmegy a 002-es jutalmakkal, és mindig vásárol, amikor tud, akkor mindegyikben 10 fejlesztést vesz, és mind a 6 pihenőben legalább egyet.
4. Ha 10 000 ajtópár készül normál szoba elé, akkor egyik pár sem teljesen egyforma. A páncél aránya 70%, legfeljebb ±1,5 százalékpont eltéréssel.
5. Ha 10 000 terület készül, akkor mindegyikben 1 vagy 2 nehéz ajtó van, a D sorrendnél pontosan 1. Sehol nem nehéz mindkét ajtó, és nehéz ajtó sosem jön pihenő nélkül elit vagy másik nehéz ajtó után.
6. Ha a játékos nehéz ajtót választ, akkor a szoba tárgya szokatlan, ritka vagy legendás, és a szoba 50 XP-t és 50 parazsat ad.
7. Ha a 2. területen egy pihenő előtti normál szoba készül egy játékosnak, akkor az ellenfelek összege 9 pont, nehéz ajtó mögött 13. Két játékosnál 14 és 20.
8. Ha egy normál szobában 3 ellenfél van, akkor 17, 17 és 16 XP-t adnak. Ha 6, akkor 9, 9, 8, 8, 8 és 8-at.
9. Ha 10 000 szoba készül, minden alaprajzból és mindhárom területre, akkor mindegyikben teljesül az összes alaprajzi szabály: méret, 4 méteres átjáró, 4 méteres szabad kör, 14 méteres küszöb, 10 méteres távolság vagy fal a csoportok között, bejárhatóság.
10. Ha ugyanez a 10 000 szoba elkészül, akkor legfeljebb 1%-uk a tartalék terem.
11. Ha 1000 futam készül, akkor egyikben sincs kétszer egymás után ugyanaz az alaprajz, és egy területen egyik sem szerepel kettőnél többször. Keresztterem és galéria az 1. területen, verem az 1. és 2. területen nincs.
12. Ha egy 0,4 m sugarú, 1,8 m magas test 100 kész szobában elindul a bejárattól, akkor minden kijárathoz odaér elakadás nélkül.
13. Ha a szobában egy ellenfél él, akkor a továbbvezető ajtók zárva vannak. Ha meghal, 1 másodpercen belül kinyílnak, és a tárgy megjelenik.
14. Ha a játékos 3 ellenfélből egyet megöl, majd 5 másodpercre kimegy, akkor visszatérve 2 teljes életű ellenfél van a helyén. 4 másodperc után a sérülésük megmarad.
15. Ha 10 000 terület készül, akkor 60%-ukban van csapda (±1,5 százalékpont), egyikben sem több egynél. Nyitó, elit és nehéz ajtós szobában soha.
16. Ha egy csapdás harci szobában 6 ellenfél van, akkor legfeljebb 3 rejtőzik, legalább 2 jel van a teremben, és az indulás után 1,5 másodpercig egyik ütés sem talál.
17. Ha két játékosból csak az egyik áll az ajtónál, akkor az ajtó zárva marad. Ha mindkettő 2 méteren belül van, akkor kinyílik, és mindketten a következő szobába kerülnek.
18. Ha 1000 futam készül, akkor mindegyik területén pontosan egy eseményajtó van, sosem az első harc után, utána mindig harc jön, és egy futamban nincs két azonos esemény.
19. Ha 100/100 életű játékos az oltárnál +5% sebzést választ, akkor 70/100 élete lesz, és a következő parázsfejlesztés ára nem változik. 30/100 élettel az oltár nem működik.
20. Ha a játékos +20% kapott sebzés átkot visel, és 0 védelemnél 20-as ütés éri, akkor 24 életet veszít. A következő pihenőbe lépve az átok megszűnik.
21. Ha 10 000 „láda” tárgy készül, akkor 80% ritka és 20% legendás (±1,5 százalékpont).
22. Ha 1000 futam készül, akkor egyikben sincs 3-nál több titkos fülke, és a fülkékből legfeljebb 45 parázs jön.
23. Ha a játékos kinyit egy ajtót a fejlesztői gépen (AMD Radeon 680M), akkor a következő szoba legfeljebb 2 másodperc múlva játszható. Harc közben 1920×1080 felbontáson, 30 másodperc átlagában legalább 60 FPS.
24. Ha a boss meghal az 1. területen, akkor két ajtó nyílik két különböző középső zónába. A Fekete nap 1000 futamból egyben sem jelenik meg.

## Emberi próba
- Tíz szoba után is kíváncsi vagy-e a következőre, vagy már mind egyforma?
- Kézzel tervezettnek hatnak-e a termek, vagy látszik rajtuk a gép?
- Nehéz döntés-e az ajtó, vagy mindig ugyanazt választod?
- Megéri-e a nehéz ajtó a kockázatot?
- Érzed-e a hullámzást: fellélegzést, majd feszültséget?
- Igazságos-e a csapda? Utólag észrevetted-e a jeleket?
- Bosszantó-e két játékosnál megegyezni az ajtóról?
- Elég-e 3 ellenfél az első szobában, vagy egyetlen életsávval már az is sok?
- Áldoznál-e életet az oltárnál, amikor ilyen kevés a gyógyulás?
- 35–45 perc marad-e egy futam az eseményekkel együtt?

## Nem része
- Új ellenfelek, elitek és bossok. Most csak a kardos csontváz van meg, ezért a szabályok először próbabábukkal készülnek el.
- Több ellenfél egyszerre: célváltás, és hogy hányan támadhatnak egyszerre. Külön specifikáció kell hozzá, és a játszható szobák erre várnak.
- A zónák veszélyeinek működése. A csapdaszoba első változata minden zónában ugyanazt a három akadályt használja.
- A bosstermek és a pihenőszobák terve, a Fekete nap megnyitása, a vándor története.
- Több növény az Éhező konyhákban: nyitott kérdés marad.
- Hálózat, futam közbeni mentés, napi futam közös magszámmal.

## Hatása más dokumentumokra
Átvezetve a #68-as feladatban:
- `CLAUDE.md`: a „kézzel tervezett pályák” helyett szabályokból épített harci szobák, kézzel tervezett boss- és pihenőterem. A világ továbbra sem bontható.
- `docs/decisions/010`: miért generált, és mit vetettünk el (kézi szoba változó tartalommal, teljesen generált futam, bejárható labirintus, a játékoshoz igazodó nehézség).
- [002](002-progression.md): a futam sorrendje az öt változat egyike lesz. A teljes futam 1290 XP-je és 1040 parazsa nem változik. Az „átlagos futam” 580 XP-je a 2. területen az első pihenő helyétől függően 530 vagy 580 lesz.
- [Nyitott kérdések](../story/open-questions.md): a két játékos útvonalválasztása eldőlt. A [zones.md](../story/zones.md) három zónás útja elfogadott.
- `docs/automation/third-party.md`: a generált pályák skilljei aktuálissá váltak.

## Feladatok
| Issue | Feladat | Feltételek | Ettől függ | Jelenet |
|---|---|---|---|---|
| #68 | a generálás döntése és a dokumentumok átvezetése | – | nincs | – |
| #69 | a futam terve (magszám, sorrend, zónák) | 2, 24 | nincs | – |
| #70 | az ajtók ajánlata és a nehéz ajtó | 4, 5 | #69 | – |
| #71 | nehézségi pontok és az ellenfelek összeállítása | 7, 8 | #69 | – |
| #72 | csapda, eseményajtó és titkos fülke elosztása | 15, 18, 22 | #70 | – |
| #73 | a hat alaprajz | 11 | #69 | – |
| #74 | elhelyezés, ellenőrzés és tartalék terem | 9, 10 | #73, #71 | – |
| #75 | jutalom és a teljes futam ismételhetősége | 1, 3, 6, 21 | #72, #74, #12, #16 | – |
| #76 | a harc menete, visszatérés és csapda szabályai | 13, 14, 16 | #71, #72 | – |
| #77 | a terem felépítése 3D-ben a zóna látványával | 12 | #74 | `room.tscn` |
| #78 | faragott ajtó, jelek és a két játékos szabálya | 17 | #70, #72 | `room_door.tscn` |
| #79 | végigjátszható futam szobáról szobára | 23, 24 | #75, #76, #77, #78, #41, #42, #43, #151, több ellenfél elleni harc | `run.tscn`, `chain_lift.tscn` |
| #80 | a véroltár és az átkok szabályai | 19, 20 | #14, #16 | – |
| #81 | a véroltár és az elátkozott láda terme | – | #80, #78, #77, #75, #41 | `blood_altar.tscn`, `cursed_chest.tscn` |
| #82 | a csapdaszoba | – | #78, #77, #75, #41 | `gauntlet.tscn` |
| #83 | csapdajelek és titkos fülke a teremben | – | #76, #77, #75, #41 | `room.tscn` |
| #84 | a haldokló vándor | – | #78, #77, #75, #41, `/story`: a vándor szereplője és szövege | `dying_wanderer.tscn` |

Sorrend, egy soron belül párhuzamosan:
1. #68, #69
2. #70, #71, #73
3. #72, #74
4. #76, #77, #78, valamint #75, ha a #12 és a #16 kész
5. #80, ha a #14 és a #16 kész
6. #81, #82, #83, ha a #41 kész
7. #79: az első végigjátszható futam, ha a harc (#41, #42, #43) és a hub (#151) kész, és megvan a több ellenfél elleni harc specifikációja

A #84 a vándor történetére vár, a többi nem függ tőle.
