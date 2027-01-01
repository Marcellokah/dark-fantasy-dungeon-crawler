# Két új skill és képellenőrző (#0)
Dátum: 2027-01-01

**Mi készült el:** a `create-game-assets` és az `rpg` skill, valamint a `tools/assets.mjs`, amely PNG-k méretét, színszámát, átlátszóságát és képpontrácsát ellenőrzi, és előnézeti lapot készít. A `/plan` és az `/optimize` mostantól megnézi, hogy aktuális lett-e egy korábban kihagyott skill.

**Miért így:** a pixelart váltás miatt szükség van egységes képkészítési folyamatra. A skill eredeti scriptjei Pythont igényelnek, ezért Node-ban készültek el újra, telepítés nélkül. A jelöltek listája: [külső csomagok](../automation/third-party.md).

**Ismert hiányok:** a képellenőrző csak nem váltottsoros PNG-t olvas, és a CI még nem futtatja, mert nincs képfájl a játékban. Az előnézeti lapon nincs felirat, a parancs írja ki, melyik kép hol van.
