# Kép egy adott pillanatról és nézőpontból (#109)
Dátum: 2027-01-02

**Mi készült el:** a `tools/screenshot.mjs` be tud állítani egy csomópontot a kép előtt (`--set Camera:flight=0.7`), saját nézőpontból tud képezni (`--camera`, `--look-at`), és rögzített képkockaidővel is fut (`--fixed-fps`). A hibás kapcsoló mostantól hiba, kép nem készül.

**Miért így:** öt feladathoz (0, #34, #40, #61, #63) készült egyszeri script vagy jelenet ugyanerre. Rögzített képkockaidővel a menü repülés közbeni képe két futásban bájtra azonos lett. Ha a jelenet maga felülírja a beállított értéket, a script `NOTE` sorral szól, mert a kép ekkor mást mutat, mint amit kértünk.

**Mit vett észre a QA, és hogyan javítottuk:** az 1. és a 2. kör elbukott.
- A tizedesvesszős `0,7` értéket 0-nak olvasta, hiba nélkül. Most az érték végén maradó szöveg is hiba.
- Az elforgatást és a világbeli helyet a kerekítés miatt visszautasította. Most közelítően hasonlít.
- Az értelmezhetetlen értéket üresnek vette, és így is képet készített. Most hiba.
- A beállítás a jelenet indulása után érkezett, ezért amit a jelenet csak egyszer olvas ki, arra nem hatott. Most előtte és utána is beállítja.
- Nem volt teszt arra, hogy a saját nézőpont átveszi a jelenet hangulatát.

**Ismert hiányok:** a teljes menüben a repülés állását az indítás vezérli, ezért ott a `World/Camera:flight` nem állítható. Helyette a `menu_world.tscn` jelenetet kell képezni. A képkészítéshez kijelző kell, ezért a CI csak a beállítások kezelését ellenőrzi. Nincs teszt arra, hogy a világbeli helyet (`global_…`) valóban csak az indulás után állítja be, és a `0,7] x` alakú elírásra. A QA első teljes tesztfutásában a `room_generator_test.gd` közben a Godot egyszer összeomlott (0xC06D007F), utána kétszer hibátlan volt. Az oka nem ismert, a gépen közben több próba is futott.

## Patch notes
- Internal: Screenshots can show a chosen moment and view of a scene. (#109)
