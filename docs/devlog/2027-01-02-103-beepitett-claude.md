# Plugin-telepítés claude parancs nélkül (#103)
Dátum: 2027-01-02

**Mi készült el:** a Godot-skillek hiányát jelző üzenet és a beállítási útmutató az asztali alkalmazás beépített példányának útvonalát adja meg, ha nincs `claude` parancs.

**Miért így:** az első valódi telepítés hibára futott, mert a gépen csak az asztali alkalmazás volt fent. Az útvonal verziónként változik, ezért a script keresi meg.

**Mit vett észre a QA, és hogyan javítottuk:** függőben.

**Ismert hiányok:** a beépített példány helyét csak a Windowsos, Store-ból telepített alkalmazásnál ismerjük. Máshol a futó session saját útvonala segít, annak híján a rövid parancs jelenik meg.

## Patch notes
- Internal: The hint for installing the Godot skills also works when only the desktop app is installed.
