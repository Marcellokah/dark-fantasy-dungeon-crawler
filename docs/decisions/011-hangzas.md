# 011: Ritka zene, dungeon synth, nincs támadásjelző hang
Dátum: 2027-01-02 · Döntötte: a projektgazda

**Helyzet:** a játékban eddig csak a menü szólt, kóddal készített tűzzel, széllel és gombhangokkal. A harc és a zónák előtt el kellett dönteni, milyen legyen a hangzás, és honnan jöjjenek a hangok.

**Döntés:**
- **Zene ritkán szól:** a menüben, a pihenőben, az elit és a boss ellen. A csend feszültséget ad, és hallani benne az ellenfelet.
- **A stílus dungeon synth:** régi, kazettás szintetizátor. Egyedi, és illik a durva képpontokhoz. Az effektek valódi fém-, kő- és csonthangok, enyhén koszolva, hogy az ütés ereje megmaradjon.
- **Az ellenfél támadását nem jelzi külön hang.** Az időzítést a mozdulatból kell leolvasni. A lépése viszont hallható, így a közeledése nem marad titokban.
- A karakter csak nyög és zihál, nem beszél.
- Az effektek szabad hangtárból (CC0) származnak. A menüzene egyelőre ingyenes helyettesítő.

A részletek: [009](../specs/009-audio.md).

**Elvetett lehetőségek és okuk:**
- Zene minden harcban: elárulná, mikor van biztonságban a játékos, és sok harcnál ismétlődne.
- Állandó zónazene: a legtöbb munka, és elfedné a hangokat, amelyekre figyelni kell.
- Kóddal készített effektek: az ütéshez, a lépéshez és a zenéhez gyengén szólnak. A menü tűz- és szélhangja marad.
- Hangjel minden támadás vagy csak a nagy ütés előtt: a projektgazda a kíméletlenebb harcot választotta.
- Kamarazene, nagyzenekar, sötét ambient, valamint erősen lo-fi vagy teljesen tiszta effektek: nem ezeket választottuk.

**Következmény:** minden külső hangfájl forrását és licencét nyilván kell tartani. Az AI-zenéről később kell dönteni: kiadható játékhoz általában fizetős csomag kell, és kiadáskor fel kell tüntetni. Több ellenfélnél újra meg kell nézni, igazságos-e a harc hangjel nélkül.
