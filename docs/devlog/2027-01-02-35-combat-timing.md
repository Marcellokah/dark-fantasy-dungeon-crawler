# Műveletek időzítése és állóképesség (#35)
Dátum: 2027-01-02

**Mi készült el:** a harc időzítője a `game/src/combat/` mappában. Egyszerre egy művelet fut, előkészülettel, találati idővel és visszatéréssel. Kész az előre lenyomott gomb megjegyzése, a visszatérés megszakítása gurulással, a sprint, valamint az állóképesség fogyása és töltődése.

**Miért így:**
- Egy művelet adatai külön fájlban vannak (`game/src/combat/actions/`), így a könnyű és a nehéz ütés, a gurulás és a hárítás ideje kód nélkül hangolható.
- Az `ActionRunner` jelenet nélküli osztály, nem node-alapú állapotgép, mert a csontváz is ezt használja, és így egyszerűen tesztelhető. Az ellenfélnek nem kell állóképesség.
- Minden fizikai lépést feloszt a változások pillanatánál, ezért 10 és 144 FPS mellett is ugyanaz az eredmény.
- A gurulásnál a találati idő a sebezhetetlenség, a hárításnál a hárítás ablaka. A #36 erre épülhet.
- A `paused` a művelet és az állóképesség számlálóját is megállítja, ez kell a megakadáshoz (#44).

**Mit vett észre a QA, és hogyan javítottuk:** folyamatban.

**Ismert hiányok:**
- A játékban még semmi sem használja, kipróbálni sincs mit.
- Az ütéssorozat és a döfés a #37-ben, a tántorgás és a pajzs szabályai a #36-ban készülnek el.
- Ha egy túl korai gombnyomás elvész, a már megjegyzett korábbi gomb érvényben marad. A specifikáció ezt nem mondja ki.
