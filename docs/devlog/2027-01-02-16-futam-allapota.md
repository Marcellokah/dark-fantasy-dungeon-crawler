# Futam: jutalmak, vérmoha, parázs és halál (#16)
Dátum: 2027-01-02

**Mi készült el:** egy futam állapota jelenet nélkül, a `game/src/run/` mappában, a [002-es specifikáció](../specs/002-progression.md) 1., 17., 18., 20., 21., 23., 27., 28. és 29. feltételéhez:
- `RunState`: egy vagy két játékos futama: hol tartanak, mit kapnak egy ellenfél, elit vagy boss halálakor, és mikor van vége.
- `RunPlayer`: egy játékos értékei, élete, parazsa, táskája, erszénye, öve, ételei és italai.
- `Embers`: a parázs és az árlista (+8% élet, +8% állóképesség, +5% sebzés, +8% skillerő).
- `PlantPlan`: melyik szobában milyen növény terem, a vérmohával együtt.
- A sebzésnövelő ételek, italok, tárgyak, fegyverszintek és fejlesztések mostantól valóban növelik a kard sebzését. Eddig nem volt alapérték, amit növelhettek volna. Bónusz nélkül minden ütés ugyanannyit sebez, mint eddig.

**Miért így:**
- A játékos csomópontja minden jelenetben új, az értékei és az élete viszont a futamé. Ezért a `Player.use_stats()` a jelenetbe lépés előtt átveszi a `RunPlayer` értéklapját és életét. Futam nélkül (harcterem) a játékos úgy indul, mint eddig.
- A sebzés és a skillerő alapja 1,0, vagyis szorzó. Így minden fegyver saját ütése marad az alap, és a százalékok ezt növelik.
- A futam vége akkor jön el, amikor senki sem áll. Ez egyedül és ketten is ugyanaz a szabály, a földre kerülést a #39 `Revival` osztálya adja.
- A vérmoha a szoba sorszámához tartozik, nem az ajtóhoz, ezért rossz választással nem veszíthető el.
- A pihenőben előbb a felélesztés büntetése szűnik meg, csak utána az étel. Fordítva a két csökkenés együtt olyan életet is elvenne, ami a rendes maximumba belefér.

Amit a specifikáció nem mond ki, az mind **JAVASLAT**:
- A futam közben szerzett szint életbónusza csak a következő futamtól számít.
- Az elit 2 növénye egymástól függetlenül sorsolódik, tehát lehet két egyforma is, és ajtónként más.
- Két játékosnál minden növényből kettő terem ugyanott, így mindkettőnek jut.
- Az XP-t, a parazsat és a bossanyagot a földön fekvő és a halott társ is megkapja.
- A halott társ tárgyai és növényei a futam végéig nála maradnak, nem esnek a földre.
- Az utolsó boss halála azonnal győzelem. Ha a játékos ugyanabban a pillanatban meghal, az is győzelem. A futam dolgai ekkor is rögtön elvesznek.
- A futam vége után már semmiért nem jár jutalom.
- Új jelenetben az állóképesség teljesen feltöltve indul, az élet marad.
- Az állóképesség töltődése mind a négy karakternél másodpercenként 40, mint eddig a paladiné.

**Mit vett észre a QA, és hogyan javítottuk:**
- Az átnézés nagyobb hibát nem talált. Négy apróság a következő feladatokra maradt.
- A #79 kapja: vérmohás étel mellett a halálos ütésnél a HUD sávján nem látszik a sárga veszteség, és két játékosnál a halott társ az új szobában élőként indulna.
- A #75 kapja: a normál szoba egy (két játékosnál kettő) tárgya még nincs a jutalmak között, és a két játékosnak járó növények számát egy teszt sem őrzi.

**Próbarontások:** 30 szándékos hibából egy sem maradt észrevétlen. Az egyiknél (egy elesett játékos is véget vet a futamnak) a saját tesztem végtelen ciklusba került, ezért a tesztek bejárása korlátos lett, és utána ezt is elkapták.

A #14-ből ideírt hiba is kész: a gyógyulás tesztje most lépésenként is méri, hogy az élet nem megy a maximum fölé.

**Ismert hiányok:**
- A játékban még semmi sem indít futamot, ezt a #79 köti be. A fejlődést ott a `SaveGame.load_progress(true)` hívással kell betölteni (#15), hogy egy képkocka jutalmai egyetlen írásba kerüljenek. A képernyő a #18, a kijelző a #127, a felvétel a #136 része.
- Az elit és a bossok jutalma megmondja, hány rúna és páncél jár, és legalább milyen ritka. A tárgyakat magukat a #75 készíti el.
- Az ivás harc közben nincs bekötve: a `drinking.advance()` és ütéskor az `interrupt()` hívása a harc feladata.
- A skillerő csak akkor számít, ha lesznek skillek.
- Ha a társat felélesztik, a `Player` csomópont még halottnak tudja magát. Ez a két játékos bekötésekor javítandó.

## Patch notes
- Internal: The rules of a whole run are ready: rewards, plants, ember upgrades, losing and winning; they do not appear in the game yet. Damage bonuses now really change the strikes of the sword. (#16)
