# 010: Szabályokból generált harci szobák
Dátum: 2027-01-02 · Döntötte: a projektgazda

**Helyzet:** a [002-es specifikáció](../specs/002-progression.md) és a [004-es döntés](004-pixelart.md) kézzel tervezett pályákkal számolt. A futamokat viszont sokszor játsszák újra, és a kézi szobák hamar felismerhetők. A projektgazda kötött szerkezet helyett generálási szabályokat kért.

**Döntés:** a harci szobákat a játék szabályokból és kész elemekből építi fel. A bossterem és a pihenőszoba kézzel tervezett marad. Egy területen kötött a szobák száma, a sorrendjük változik. A játékos két ajtó közül választ, és lejjebb nehezebb, hullámzó feszültségű szobák várják. A részletek: [008](../specs/008-room-generation.md).

**Elvetett lehetőségek és okuk:**
- Kézi szoba változó tartalommal: sok kézi munka, és hamar felismerhető.
- Teljesen generált futam, bossteremmel és pihenővel együtt: kevésbé emlékezetes helyek.
- Bejárható labirintus: el lehet tévedni, és nehezebb tartani a 35–45 percet.
- Előre látott térkép: kevesebb a meglepetés. Egyenes út: nincs döntés útközben.
- A játékoshoz igazodó nehézség: csalásnak érződhet.
- Változó szobaszám: újra kellene számolni a jutalmakat és a gyógyítást.

**Következmény:** a 004-es döntésből a „pályákat kézzel tervezzük” rész a harci szobákra már nem érvényes. A világ továbbra sem bontható, és nem kell voxelmotor. Új zónához nem szobákat kell tervezni, hanem saját elemeket, ellenfeleket, bosstermet és pihenőt.
