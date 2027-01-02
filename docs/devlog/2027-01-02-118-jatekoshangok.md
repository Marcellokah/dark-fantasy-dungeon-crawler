# A játékos hangjai (#118)
Dátum: 2027-01-02

**Mi készült el:** a paladinnak hangja van. Lép futáskor és sprintkor, csörög gurulás közben, és suhint a kardja abban a pillanatban, amikor a vágás elkezdődik. Sérüléskor nyög, halálkor egyszer lélegzik utoljára. Üres állóképességnél zihál, 30-tól 0,4 másodperc alatt elhalkul. Elkészültek annak szabályai is, hogy egy ütés kimeneteléhez melyik hang tartozik.

**Miért így:** a lépés hangját a modell adja, amikor a láb leér, így a hang és a mozgás nem csúszhat szét. A fix ütemű lépéshangot elvetettük, mert lassításkor elvált volna a lábtól. A harc mostantól jelzi, ki kit talált el és milyen eredménnyel: erre épül a #44 találathangja, megakadása és szikrája.

**Mit vett észre a QA, és hogyan javítottuk:** még nem futott.

**Ismert hiányok:** a találat, a blokk, a hárítás és az áttörés hangja még nem szól, az a #44 dolga. A hangerők kiinduló értékek, hallani Claude nem tudja őket. Két játékosnál a társ hangja még nem a térben szól. A harcterem hiánya miatt a játékban egyelőre sehol nem hallható.

## Patch notes
- New: The paladin's steps, rolls, sword swings, grunts and panting have sounds. Panting tells you when your stamina is empty.
