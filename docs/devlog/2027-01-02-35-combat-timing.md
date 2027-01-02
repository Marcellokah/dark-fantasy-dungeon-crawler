# Műveletek időzítése és állóképesség (#35)
Dátum: 2027-01-02

**Mi készült el:** a harc időzítője a `game/src/combat/` mappában. Egyszerre egy művelet fut, előkészülettel, találati idővel és visszatéréssel. Kész az előre lenyomott gomb megjegyzése, a visszatérés megszakítása gurulással, a sprint, valamint az állóképesség fogyása és töltődése.

**Miért így:**
- Egy művelet adatai külön fájlban vannak (`game/src/combat/actions/`), így a könnyű és a nehéz ütés, a gurulás és a hárítás ideje kód nélkül hangolható.
- Az `ActionRunner` jelenet nélküli osztály, nem node-alapú állapotgép, mert a csontváz is ezt használja, és így egyszerűen tesztelhető. Az ellenfélnek nem kell állóképesség.
- Minden fizikai lépést feloszt a változások pillanatánál, ezért 10 és 144 FPS mellett is ugyanaz az eredmény.
- A gurulásnál a találati idő a sebezhetetlenség, a hárításnál a hárítás ablaka. A #36 erre épülhet.
- A `paused` a művelet és az állóképesség számlálóját is megállítja, ez kell a megakadáshoz (#44).

**Mit vett észre a QA, és hogyan javítottuk:** mindkét átnézés átment, hat apróság maradt:
- Hiányzott a teszt a nehéz ütés megszakítására, a fázisok hosszára, a 0,2 másodperces határra és arra, hogy a gurulás törli a megjegyzett gombot. Pótoltuk.
- Ha egy jelzés közben megszakították a műveletet, az új mégis elindultnak látszott. Javítottuk, és vele egy rokon hibát is: ha ez egy megjegyzett gurulásnál történt, a kód üres műveletre hivatkozott.
- Két kérdés a specifikációé, lásd lent.

**Ismert hiányok:**
- A játékban még semmi sem használja, kipróbálni sincs mit.
- Az ütéssorozat és a döfés a #37-ben, a tántorgás és a pajzs szabályai a #36-ban készülnek el.
- Ha egy túl korai gombnyomás elvész, a már megjegyzett korábbi gomb érvényben marad. A specifikáció ezt nem mondja ki.
- 0 állóképességnél a gombot nem jegyzi meg, akkor sem, ha a töltődés 0,2 másodpercen belül elkezdődne.
- #44: megakadás közben tétlen állapotból most elindul egy művelet, és levonja az árát, csak az ideje áll. Ott kell eldönteni, hogy ez jó-e.
- A #36 pótolja, a működés most jó: teszt arra, hogy a nehéz ütés közvetlenül a határ előtt (1,05 másodpercnél) még nem szakítható meg, és hogy a sprint egy lépés közben is elfogyhat.
- #36: ha egy figyelő váltás közben megszakítja, majd újra elindítja ugyanazt a műveletet, az kétszer jelez, és kétszer fogyaszt. Most semmi sem használja így.
- #36: a tántorgás alatt az állóképességnek töltődnie kell, futó művelet alatt viszont nem töltődik. Ezért a tántorgás ne sima művelet legyen.
- #37: a megjegyzett gomb egy konkrét műveletet tárol. Hogy könnyű ütés vagy döfés legyen belőle, azt az induláskor kell eldönteni.
