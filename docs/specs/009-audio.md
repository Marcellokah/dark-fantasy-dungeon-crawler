# 009: Hangok és zene, első kör
Állapot: jóváhagyva
Jelenetek: game/scenes/combat/duel_hall.tscn, game/scenes/combat/paladin.tscn, game/scenes/combat/skeleton_swordsman.tscn, game/scenes/zones/gothic_crypt.tscn, game/scenes/menu/main_menu.tscn

A projektgazda döntései **(döntés)** jelölést kaptak. Minden más, köztük minden szám, **JAVASLAT**.

## Mit él át a játékos
A tábortűznél egy kopott, kazettás szintetizátor szól a tűz ropogása alatt. Elindul lefelé, és a zene elhal. Lent nincs dallam: víz csöpög, messze megmozdul egy lánc, és a saját páncélja csörög minden lépésnél. Aztán valahol a háta mögött csont koppan a kövön.

Nem zene mondja meg, hogy harc van, hanem a kard. Az ütésnek súlya van, a blokk tompán dönget, a hárítás élesen csendül. Ha kifullad, zihál. Ha meghal, csak a csend marad.

## Szabályok

### Zene
- Zene ritkán szól: a főmenüben, a pihenőben, az elit és a boss ellen. Felfedezéskor és sima harcban nincs. **(döntés)**
- A stílus dungeon synth: régi szintetizátor, lo-fi, kazettás hangzás. **(döntés)**
- Ebben a körben csak a menüzene készül el, mert pihenő, elit és boss még nincs.
- A menüzene 2 másodperc alatt úszik be. Ha véget ér, 20 másodpercig csak a tűz és a szél szól, utána újrakezdődik.
- New Game és Continue után a repülés végére elhal. Ha a játékos átugorja a repülést, 0,5 másodperc alatt. Repülés közben a zene nem indul újra. Ha a pálya betöltése nem sikerül, a menüvel együtt a zene is visszaúszik.
- Halálkor és győzelemkor nincs zene.

### Effektek
- Valódi fém, kő és csont hangja, enyhén tompítva és recésítve. **(döntés)** A „koszolás” egy helyen állítható, nem a fájlokba van beleégetve.
- A gyakori hangoknak (lépés, suhintás, találat, blokk) legalább 4 változatuk van. Ugyanaz a változat nem szól kétszer egymás után, a hangmagasság ±5%-ot változik.
- A találat hangja az érintés pillanatában indul, a megakadás nem késlelteti és nem vágja el.

| Ki | Hangok |
|---|---|
| Játékos | lépés (futás, sprint), gurulás, könnyű és nehéz suhintás, találat csonton, találat a saját páncélján, döfés, blokk, hárítás, a védelem áttörése |
| Kardos csontváz | lépés, suhintás, nagy ütés suhintása, kibillenés, összeomlás |

- **Karakterhang:** sérüléskor nyögés, halálkor utolsó lélegzet, kifulladáskor zihálás. Szó és ütés közbeni kiáltás nincs. **(döntés)**
- A zihálás akkor indul, amikor az állóképesség eléri a 0-t, és 30-nál halkul el. Az ütések hangjától független, így áttörésnél is elindul. Halálkor azonnal megszűnik.
- Halálos ütésnél a nyögés helyett az utolsó lélegzet szól. Blokkolt vagy kikerült ütésnél nincs nyögés.

### Az ellenfél hangja
- Az ellenfél támadását külön hangjel nem jelzi előre. **(döntés)** Az előkészület néma, a suhintás a találati idő elején szól. Az időzítést a mozdulatból kell leolvasni.
- Minden ellenfélhang a térben szól, az ellenfél helyéről. A csontváz lépése 12 méterről még hallható, ugyanonnan, ahonnan észrevesz. 20 méteren túl nem szól.
- A lépés így elárulja, hogy valaki közeledik hátulról, de azt nem, hogy mikor üt.

### A Gótikus kripta hangképe
- **Alap:** mély, alig hallható légmozgás és nedves visszhang, varrat nélkül ismétlődik.
- **Távoli hangok:** 8–20 másodpercenként egy, véletlen irányból, 10–25 méterről: csöppenés, lánc, kőpergés, nagyon ritkán tompa harang.
- **Helyhez kötött:** minden fáklyának saját, halk ropogása van, 6 méteren belül hallható.
- A távoli hangok között nincs lépés, csont és fegyver. Ezek mindig valódi ellenfelet jelentenek, a játék nem csapja be a játékost.
- A kripta minden effektnek kőtermes visszhangot ad.
- A hangkép **elnémítható:** jelre 1 másodperc alatt minden része elhallgat, a fáklyák és az éppen szóló távoli hang is. Ez lesz a csapda „hirtelen csend” jele ([008](008-room-generation.md), #83).
- A hangkép a zóna adataihoz tartozik. A többi zónához új adat és hangfájl kell, új kód nem.

### Keverés és beállítások
- A Settings két új csúszkát kap a fő hangerő alá: **Music** és **Effects**, 0–100%, 5%-os lépésekben, 100% alapértékkel. A zóna hangképe és a menü hangjai az Effects alá tartoznak.
- A régi beállításfájl fő hangereje megmarad.
- Egyszerre legfeljebb 32 effekt szól. Ha több kellene, a legtávolabbi marad el, a játékos saját hangja soha.
- Két játékosnál a társ hangjai a térben szólnak, a zihálása is. A zene mindkettőjüknél külön fut.

### Források
- Az effektek szabad hangtárból származnak. **(döntés)** Csak CC0 licencű fájl kerülhet be.
- A menüzene most ingyenes helyettesítő. Az AI-zenéről később döntünk. **(döntés)** Ha nincs megfelelő CC0 zene, a CC-BY licencűről (ehhez fel kell tüntetni a szerzőt) előbb megkérdezünk titeket.
- Letöltés előtt a fájlok listáját (név, forrás, méret) jóvá kell hagyni.
- Minden fájl forrása, szerzője és licence a `game/assets/audio/LICENSES.md` fájlba kerül.
- A menü kóddal készített tűz- és szélhangja marad.

## Elfogadási feltételek
1. Ha a főmenü megnyílik, akkor a zene 2 másodperc (±0,1) alatt éri el a teljes hangerejét. Ha véget ér, 20 másodperc (±0,5) múlva újraindul.
2. Ha a játékos a New Game pontot választja, akkor az 5 másodperces repülés végén a zene már nem szól. Ha a repülést átugorja, 0,5 másodperccel később (±0,1) nem szól. Ha a pálya nem tölthető be, a menü visszatérte után 2 másodperccel (±0,1) újra teljes hangerővel szól.
3. Ha a játékos belép a harcterembe, majd meghal vagy győz, akkor közben egyszer sem szól zene.
4. Ha egy gyakori hang 1000-szer szólal meg, akkor legalább 4 változat fordul elő, egyik sem kétszer egymás után, és a hangmagasság végig 0,95 és 1,05 között van.
5. Ha egy könnyű ütés eltalálja a csontvázat, akkor abban a fizikai lépésben pontosan 1 találathang indul, 30, 60 és 144 FPS mellett is. Ha nem talál el semmit, találathang nem szól, csak a suhintás. A zihálásra a 7. feltétel vonatkozik.
6. Ha a játékost ütés éri, akkor az ütés kimenetelét sebződésnél a páncélt érő találat és 1 nyögés, halálos ütésnél a találat és 1 utolsó lélegzet, blokkolásnál csak a blokk, hárításnál csak a hárítás, áttörésnél csak az áttörés hangja jelzi. Gurulással kikerült ütésnél egyik sem. A zihálásra a 7. feltétel vonatkozik.
7. Ha az állóképesség 0-ra csökken, akkor elindul a zihálás. 29-nél még szól, 30-nál elkezd elhalkulni, és 0,5 másodpercen belül vége. Ha az állóképesség blokkolt ütéstől lesz 0, akkor is elindul. Ha a játékos meghal, abban a lépésben megszűnik.
8. Ha a csontváz késleltetett nagy ütést kezd, akkor az 1,10 másodperces előkészület alatt a támadásnak nincs hangja, és a suhintás a találati idő első lépésében indul. A másik két támadásnál ugyanígy.
9. Ha a csontváz 12 méterre lép, akkor a lépése legfeljebb 24 dB-lel halkabb, mint 1 méterről. 21 méterről nem szól.
10. Ha a kripta hangképe 10 percig fut rögzített véletlenmaggal, akkor két távoli hang között mindig 8–20 másodperc telik el, a távolságuk 10–25 méter, és egyik sem lépés, csont vagy fegyver.
11. Ha a hangkép némító jelet kap, akkor 1 másodperc (±0,1) múlva az alap, a fáklyák és a már szóló távoli hang sem hallható, és új távoli hang nem indul. Feloldás után visszatér.
12. Ha egy zóna adatában nincs hangkép, akkor a terem hiba nélkül betöltődik, és csend van.
13. Ha a játékos a Music csúszkát 0%-ra állítja, akkor a zene néma, az effektek hangereje nem változik. Az Effectsnél fordítva. Újraindítás után mindkét érték megmarad.
14. Ha a beállításfájlban csak a régi fő hangerő van, például 65%, akkor betöltés után a fő hangerő 65%, a Music és az Effects 100%.
15. Ha egyszerre 50 effekt indulna, akkor legfeljebb 32 szól, és a játékos saját hangjai mind köztük vannak.
16. Ha a `game/assets/audio/` mappában van olyan hangfájl, amely nem szerepel a `LICENSES.md` fájlban, vagy a licence nem engedélyezett, akkor a teszt hibát jelez, és megnevezi a fájlt.
17. Ha a teszt végigméri a hangfájlokat, akkor egyik csúcsa sem magasabb −1 dBFS-nél, és együtt legfeljebb 40 MB-osak.
18. Ha a harcterem 1920×1080 felbontáson fut a fejlesztői gépen (AMD Radeon 680M), akkor harc közben hanggal is legalább 60 FPS, 30 másodperc átlagában.

## Emberi próba
Hangot Claude nem hall: azt tudja ellenőrizni, hogy a jó hang a jó pillanatban szól-e, azt nem, hogy jól szól-e. Ezért ez a rész itt különösen fontos. Fejhallgatóval és hangszóróval is érdemes kipróbálni.

- Van-e súlya a kardnak? Más érzés-e a könnyű és a nehéz ütés?
- Behunyt szemmel megkülönböztethető-e a találat, a blokk, a hárítás és az áttörés?
- Igazságos-e a csontváz hangjel nélkül, főleg ha hátulról támad?
- Hallod-e, honnan közeledik?
- Jó feszültség-e a zene hiánya, vagy üresnek hat?
- Nyomasztó-e a kripta 10 perc után is, vagy már idegesít valamelyik hang?
- Segít-e a zihálás, vagy zavaró?
- Illik-e a menüzene a tábortűzhöz, és jó irány-e a dungeon synth?
- Elég koszosak-e az effektek a zenéhez, vagy túl tompák?

A harcterem a Benőtt romokra épül, a kripta pedig mintaterem ellenfél nélkül. Hogy a kettő együtt is kipróbálható legyen, a próbához a harcterem megkaphatja a kripta hangképét.

## Nem része
- A többi kilenc zóna hangképe, a pihenő, az elit és a boss zenéje.
- AI-zene és végleges menüzene.
- A kripta veszélye („a halottak felkelnek, ha zajt csapsz”): játékszabály, külön specifikáció kell hozzá.
- Felületenként eltérő lépéshang (víz, hó, csont).
- Beszéd, feliratozott hangok, hangkimenet választása.
- Az inventory, a pihenő és a hub képernyőinek hangjai.

## Hatása más dokumentumokra
Jóváhagyás után kell átvezetni:
- `docs/decisions/`: új döntés a hangzásról. Miért ritka a zene, miért dungeon synth, miért nincs támadásjelző hang, és mit vetettünk el (harci zene, állandó zónazene, kóddal készített effektek).
- #44: a találat, a blokk, a hárítás és az áttörés hangja ott készül, az itteni szabályok szerint. A harctermet (#43) is érinti.
- [005](005-combat.md): a #44 feltételei és függőségei a táblázatban.
- [001](001-main-menu.md): a Settings két új csúszkája, és hogy a menüben már szól zene.
- `docs/automation/third-party.md`: az `audio-design` skill feltétele teljesült, de a telepített `godot-prompter:audio-system` elég.

## Feladatok
| Issue | Feladat | Feltételek | Ettől függ | Jelenet |
|---|---|---|---|---|
| #113 | a hangzás döntése és a dokumentumok átvezetése | – | nincs | – |
| #114 | hangcsatornák, Music és Effects csúszka | 13, 14 | nincs | `main_menu.tscn` |
| #115 | hanglejátszó változatokkal és felső határral | 4, 15 | #114 | – |
| #116 | hangfájlok beszerzése, licenc- és hangerőteszt | 16, 17 | #113 | – |
| #117 | menüzene | 1, 2 | #114, #116 | `main_menu.tscn` |
| #118 | a játékos hangjai | 6, 7 | #115, #116 | `paladin.tscn` |
| #119 | a csontváz hangjai | 8, 9 | #115, #116, #42 | `skeleton_swordsman.tscn` |
| #120 | a Gótikus kripta hangképe | 10, 11, 12 | #115, #116 | `gothic_crypt.tscn` |
| #44 | a találat, a blokk, a hárítás és az áttörés hangja, közös próba | 3, 5, 6, 18 | #43, #118, #119, #120 | `duel_hall.tscn` |

Sorrend, egy soron belül párhuzamosan:
1. #113, #114
2. #115, #116
3. #117, #118, #120, valamint #119, ha a #42 kész
4. #44, ha a #43 is kész

A #43 is módosítja a `main_menu.tscn` fájlt, ezért a #114 és a #117 nem futhat vele egyszerre.
