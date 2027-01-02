# A csontváz döntései és kibillentése (#38)
Dátum: 2027-01-02

**Mi készült el:** a kardos csontváz viselkedése jelenet nélkül, a `game/src/enemies/` mappában. Észreveszi a játékost, közeledik, vár, támadást választ, két gyors találattól kibillen, hárítás után pedig 2 másodpercig védtelen.

**Miért így:**
- A csontváz minden száma egy fájlban van (`skeleton_swordsman.tres`). Új ellenfélhez elég egy másik ilyen fájl, a kód közös.
- Viselkedésfa helyett egyszerű osztály készült, mert négy helyzetet kell kezelnie, és így a véletlen is rögzíthető a tesztekben.
- A támadások ideje és a tántorgás a játékoséval közös `ActionRunner`-ben fut. A kettős csapás két egymás utáni csapás.
- A projektgazda döntése: várakozás közben áll, és lassan, másodpercenként 180 fokkal fordul, így egy jó gurulással a háta mögé lehet kerülni.
- Megszakított támadás után is vár egy kicsit, hogy a tántorgásból ne azonnal üssön vissza (`JAVASLAT`).

**Mit vett észre a QA, és hogyan javítottuk:** folyamatban.

**Ismert hiányok:**
- A játékban még semmi sem használja. A modell és a mozgás a #42 része, ott kell a falak kikerülését is megoldani.
- A csapások sebzése, hatótávja és íve a #37-tel kerül be.
- Csak akkor indul el, ha legfeljebb 60 fokra néz a játékostól, különben előbb helyben megfordul (`JAVASLAT`).
- Ha egyszer észrevette a játékost, nem felejti el.

## Patch notes
- Internal: The Skeleton Swordsman can notice, approach and choose its attacks; it does not appear in the game yet.
