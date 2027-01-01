# Kripta prototípus (#0)
Dátum: 2027-01-01

**Mi készült el:** egy játszható jelenet a dark fantasy irány kipróbálására (`game/prototypes/crypt/`). Egy csarnok, három csontváz, egy főellenség. Van könnyű és nehéz ütés, gurulás sebezhetetlen pillanattal, célzás, állóképesség és gyógyital.

**Miért így:** minden modell, animáció, fény és hang kódból készül, így külső asset nélkül látszik a hangulat. Az animáció célpózok között simít, ezért a mozdulatok átmenet nélkül nem ugranak. A kód eldobható, a végleges játék nem erre épül.

**Mit vett észre a QA, és hogyan javítottuk:** súlyos hiba nem volt. Javítva többek között a kombó gyors kattintásnál, a futás kimerüléskor, az oszlopon átmenő ütés, a győzelem utáni harc és a 60 Hz feletti kijelzőn várható remegés. Nyolc új teszt készült.

**Ismert hiányok:** nincs útkeresés, az ellenfelek elakadhatnak az oszlopokban. A sebzés és az időzítés első becslés. Az animáció kódból van, nem animátori munka.
