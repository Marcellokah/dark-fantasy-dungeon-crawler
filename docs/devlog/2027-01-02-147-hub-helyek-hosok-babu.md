# A hub szabályai: helyek, hősök, próbabábu (#147)
Dátum: 2027-01-02

**Mi készült el:** a [011-es specifikáció](../specs/011-hub.md) 5., 6. és 10. feltételének szabályai, jelenet nélkül, a `game/src/hub/` mappában.
- `HubPlaces`: melyik helyé a gomb. 2 méteren belül, több közül a közelebbié. A `HubPlace` adja a feliratot és a „coming soon” jelzést.
- `HubHeroes`: ki melyik hőst irányítja, ki térdel, kinek üres a helye. Két játékos ugyanazt a hőst is választhatja.
- `TrainingDummy`: 80 élet, 0-nál azonnal, különben az utolsó találat után 3 másodperccel újra teljes.
- Új gomb: `interact`, R, kontrolleren A. Bekerült a [005](../specs/005-combat.md) irányítástáblázatába is.

**Miért így:**
- A bábu egy `EnemyBrain`, amely sosem cselekszik. Így a játékos valódi ütései, a célkövetés és az ellenfélsáv külön kód nélkül működnek rajta. Ezt teszt is nézi a valódi játékossal, kamerával és HUD-dal.
- A bábu a találat után 0,1 másodpercig számít üldözőnek. Ettől jön elő a HUD, és a saját 4 másodperces nyugalma után halványul el.
- Hogy egy hős elkészült-e, az adataiban van: `CharacterData.ready_to_play`. Most csak a paladiné igaz.
- **JAVASLAT:** a távolság vízszintes, a magasság nem számít, mint a harcban. A pontosan 2 méter még jó.
- **JAVASLAT:** a saját, üres helyén a játékos nem kap feliratot, és az nem veszi el a gombot egy közeli másik helytől. Ott nem lenne mit tennie.
- **JAVASLAT:** a próbabábuhoz nem tartozik gomb, mert ütni kell. Ha a neve is látszódjon, azt a #151 írja ki.
- **JAVASLAT:** a találatkor beálló rövid megállás nem késlelteti a bábu visszatöltődését.

**Mit vett észre a QA, és hogyan javítottuk:**
- Az átnézés egy apróságot talált, ezt a #151 kapta meg: ha egy ütés lenullázza a bábut, a sávja 5 helyett 1 másodperc múlva eltűnik, pedig a bábu közben feltöltődött. Célkövetésnél nem jön elő.

**Ismert hiányok:**
- A játékban még semmi sem látszik belőle, a hubba a #151 köti be.
- XP és bossanyag ellenfélért még sehol nem jár a játékban, ezért erre nincs külön teszt. Aki a jutalmat beköti, a bábut ne vegye fel. A bábu élete a 0-t egy pillanatra jelzi (`health.changed`), mielőtt visszatöltődik.
- A félmásodperces sötétítés, a hős szintjének és fegyverének kiírása a #151 feladata.

## Patch notes
- Internal: The rules of the Hub are ready: which place the button uses, which hero kneels or can be chosen, and a training dummy that refills its health; they do not appear in the game yet. (#147)
