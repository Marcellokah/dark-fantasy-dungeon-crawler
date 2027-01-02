# Menü: festett hegyek, viadukt és katedrális (#61)
Dátum: 2027-01-02

**Mi készült el:** a menü távoli tája is festett, koszos kőfelületet kapott: a hegyek, a völgy, a törött viadukt és a katedrális. A katedrális kapuja mögött zárt, teljesen fekete csarnok van, így a kapu minden irányból sötét.

**Miért így:**
- A távoli kövek képe nagyobb (256 képpont), és nagyobb kövekből áll. 100 méterről a kis kövek csak zajnak látszanának, és a minta ismétlődne.
- A csarnok bélése nem kap fényt és ködöt. Enélkül a köd világosra festené a kaput, és repülés közben világos folt maradna.
- A kapu nyílása legalább 6 méter széles és 10 méter magas, tömör elem nélkül. Itt repül majd át a kamera (#63).
- A hegyek és a katedrális formája nem változott, csak a csarnok új. A keskeny ablakok maradtak festetlenek, mert sötét résnek kell látszaniuk.
- A kövek mérete és a felületek fényereje `JAVASLAT` jelölésű.

**Mit vett észre a QA, és hogyan javítottuk:** a QA-kör eredménye a review után kerül ide.

Fejlesztés közben a saját teszt fogta meg, hogy a domb teteje a csarnok padlója fölé ért, ezért a kapu alsó felében kő látszott. A padló feljebb került.

**Ismert hiányok:**
- A kamera még nem repül át a kapun (#63).
- A lovag, a kard, a farönk és a tűz kövei még a régi felületet viselik (#62).
- Radeon 680M-en nincs sebességmérés (#63).

## Patch notes
- Changed [visual]: The mountains, the broken viaduct and the cathedral in the menu are now painted in the same grimy stone as the zones.
- New [visual]: The gate of the cathedral is pitch black.
