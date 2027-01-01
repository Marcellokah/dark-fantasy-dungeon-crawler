# 002: Claude helyben, tesztek a GitHubon is
Dátum: 2027-01-01 · Döntötte: a projektgazda

**Döntés:** Claude a fejlesztők gépén dolgozik. A GitHub Actions AI nélkül futtatja újra az ellenőrzéseket.

**Elvetett lehetőségek és okuk:** A teljesen felhős futtatáshoz megosztott Claude-kulcs kellene, és egyikük keretét terhelné. CI nélkül nem lenne független ellenőrzés.

**Következmény:** Fejlesztés csak bekapcsolt gépen halad.
