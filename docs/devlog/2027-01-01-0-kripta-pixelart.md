# A kripta pixelart stílusban (#0)
Dátum: 2027-01-01

**Mi készült el:** a próbajáték low poly látványa helyett kockás formák és pixeles textúrák, Hytale-szerű irányban. A harc és a köd változatlan, az alapfény kicsit erősebb (0,28 helyett 0,42), hogy a textúrák látszódjanak. Új betűtípusok: Jacquard 12 a nagy, rövid feliratokhoz, Jersey 10 minden máshoz. Új jelenet a stílus megítéléséhez: `crypt_lineup.tscn`.

**Miért így:** a pixeleket egy shader rajzolja a felületekre, ezért egyelőre nem kell textúrafájl. A világ 16, a szereplők 32 képpontot kapnak méterenként. Távolról a részletek elhalványulnak, hogy a kép ne vibráljon.

A betűk csak a saját képpontrácsuk egész többszörösein élesek, ezért a HUD ehhez igazítja a méretüket.

**Ismert hiányok:** halálkor a test kissé a padló felett marad. a végleges textúrák kézzel rajzolt vagy külön eszközzel készült fájlok lehetnek, ez még nincs eldöntve. Az animáció a korábbi, kódból készült változat.
