# A HUD specifikációja (#130)
Dátum: 2027-01-02

**Mi készült el:** a kijelző [specifikációja](../specs/010-hud.md) és látványterve. A feladatok: #124–#128, valamint a #43, amely a sávokat már a #126-ból köti be.

**Miért így:** a projektgazda Dark Souls-elrendezést kért sima sávokkal, nagy pixelekkel és egyedi textúrával. A mohás kő lett az alap. Díszes, lényes keretek és tárgyként ábrázolt élet (edény, gyertya, gerinc) is készült vázlatként, ezeket elvetettük. Az életnél nincs szám, harcon kívül a kijelző elhalványul, a rothadást pedig csak a keret repedései sejtetik.

**Mit vett észre a QA, és hogyan javítottuk:** a 7. feltétel nem volt teljesíthető, mert az ellenfél feje fölötti sáv kilóghatott a képből, vagy a többi elem elé kerülhetett. Most külön szabálya van. Kimondtuk a boss, a társ és az ellenfél sávjának hosszát és a betűk méretét, azt, hogy a legnagyobb élet csökkenése nem sebződés, mikor ér véget a harc, és melyik feladat számolja az alkukat. Hét új feltétel készült az addig ellenőrizetlen szabályokhoz.

**Ismert hiányok:** a játékban még nincs HUD. A skillek, a boss és a társ sávjának nincs feladata, mert a rendszerük sincs meg. A látványterven a két alak helyőrző, a bossnév példa.

## Patch notes
- Internal: The HUD is designed: plain health and stamina bars in mossy stone, laid out like a souls game.
