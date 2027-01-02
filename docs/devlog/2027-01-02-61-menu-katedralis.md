# Menü: festett hegyek, viadukt és katedrális (#61)
Dátum: 2027-01-02

**Mi készült el:** a menü távoli tája is festett, koszos kőfelületet kapott: a hegyek, a völgy, a törött viadukt és a katedrális. A katedrális kapuja mögött zárt, fekete csarnok van: a tűztől nézve a kapu beleolvad a ködbe, közelről teljesen sötét.

**Miért így:**
- A távoli kövek képe nagyobb (256 képpont), és nagyobb kövekből áll. 100 méterről a kis kövek csak zajnak látszanának, és a minta ismétlődne.
- A csarnok bélése nem kap fényt. Messziről ugyanúgy belevész a ködbe, mint a körülötte lévő falak, különben éles fekete téglalap lebegne a lovag keze mellett. 170 méteren belül a köd fokozatosan eltűnik róla, 90 méterről már teljesen fekete, így repülés közben nem marad világos folt. A két távolság `JAVASLAT`.
- A kapu nyílása legalább 6 méter széles és 10 méter magas, tömör elem nélkül. Itt repül majd át a kamera (#63).
- A hegyek és a katedrális formája nem változott, csak a csarnok új. A keskeny ablakok maradtak festetlenek, mert sötét résnek kell látszaniuk.
- A kövek mérete és a felületek fényereje `JAVASLAT` jelölésű.

**Mit vett észre a QA, és hogyan javítottuk:** az 1. kör elbukott, a 2. átment.
- A fekete kapu ködmentes volt, ezért a tűztől nézve fekete kockának látszott a lovag mellett. Most távolról beleolvad a párába, és repülés közben fokozatosan sötétedik el.
- A távoli kő új képe véletlenül megváltoztatta a fa, a fű és a felszerelés mintáját. Visszakapták a régit.
- Teszt került a hegyek és a viadukt felületére is.

Fejlesztés közben a saját teszt fogta meg, hogy a domb teteje a csarnok padlója fölé ért, ezért a kapu alsó felében kő látszott. A padló feljebb került.

**Ismert hiányok:**
- #62: ha valaki átállítja a menü kőmintájának alapértékeit, egy teszt hiba nélkül is pirosra vált.
- #62, #63: a menü megnyitása kb. 0,1 másodperccel lassabb lett a két nagy kőkép miatt.
- A kamera még nem repül át a kapun (#63).
- A lovag, a kard, a farönk és a tűz kövei még a régi felületet viselik (#62).
- Radeon 680M-en nincs sebességmérés (#63).

## Patch notes
- Changed [visual]: The mountains, the broken viaduct and the cathedral in the menu are now painted in the same grimy stone as the zones.
- New [visual]: The gate of the cathedral fades into the mist from afar and is pitch black up close.
