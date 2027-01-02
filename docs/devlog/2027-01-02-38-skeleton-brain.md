# A csontváz döntései és kibillentése (#38)
Dátum: 2027-01-02

**Mi készült el:** a kardos csontváz viselkedése jelenet nélkül, a `game/src/enemies/` mappában. Észreveszi a játékost, közeledik, vár, támadást választ, két gyors találattól kibillen, hárítás után pedig 2 másodpercig védtelen.

**Miért így:**
- A csontváz minden száma egy fájlban van (`skeleton_swordsman.tres`). Új ellenfélhez elég egy másik ilyen fájl, a kód közös.
- Viselkedésfa helyett egyszerű osztály készült, mert négy helyzetet kell kezelnie, és így a véletlen is rögzíthető a tesztekben.
- A támadások ideje és a tántorgás a játékoséval közös `ActionRunner`-ben fut. A kettős csapás két egymás utáni csapás.
- A projektgazda döntése: várakozás közben áll, és lassan, másodpercenként 180 fokkal fordul, így egy jó gurulással a háta mögé lehet kerülni.
- Kibillentés és védtelenség után mindig vár egy kicsit, hogy a tántorgásból ne azonnal üssön vissza (`JAVASLAT`).

**Mit vett észre a QA, és hogyan javítottuk:** az 1. kör nem ment át.
- Egy teszt akkor is zöld maradt, ha a védtelen állapotra vonatkozó szabályt kivették. Most elbukik.
- Ha a védtelenség pontosan egy lépés végén járt le, a következő kibillentés is védtelenségnek látszott, és a #37-ben jogtalan döfést engedett volna. Halál után is védtelennek látszott. Javítottuk.
- 0 súlyú támadásoknál a választás üres lehetett. Javítottuk.
- Pótoltuk a hiányzó teszteket, például a 12 méteres határra és a csapások idejére különböző képkockaszámnál.

**Ismert hiányok:**
- A játékban még semmi sem használja. A modell és a mozgás a #42 része, ott kell a falak kikerülését is megoldani.
- A csapások sebzése, hatótávja és íve a #37-tel kerül be.
- Legalább egy támadásnak 0-nál nagyobb súly kell, különben az ellenfél hibára fut.
- Ha egyszer észrevette a játékost, nem felejti el.
- A #37 pótolja, a működés most jó: teszt a 60 fokos elindulási határra, és arra, hogy a megakadás a kibillentés számlálóját is megállítja.
- #42: a halott csontváz időzítője tántorgásban maradhat, ezért a mozdulat előbb az `is_dead()` értékét nézze. Ha egy művelet lépés közben ér véget, a sebesség a teljes lépésre szól (30 FPS-nél legfeljebb 8 cm).

## Patch notes
- Internal: The Skeleton Swordsman can notice, approach and choose its attacks; it does not appear in the game yet.
