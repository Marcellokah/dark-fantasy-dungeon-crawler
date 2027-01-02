---
name: optimize
description: A feladatnaplókból mintákat keres, és javaslatot tesz a fejlesztési automatizálás javítására. Akkor használd, ha a folyamat lassú, ismétlődő vagy hibázik, vagy ha legalább 10 új napló gyűlt össze.
---
1. `node tools/automation-stats.mjs`, majd az előző jelentés: `docs/automation/optimize/`.
2. **Visszamérés.** A korábban bevezetett javaslatok elérték a céljukat? A `trial breaks` sor mutatja, lefutott-e a fejlesztő próbarontása. Ha nem, javasold a visszavonásukat.
3. **Minták.** Egy javaslathoz legalább 2 független napló kell. Egyetlen eset megfigyelés, nem javaslat.

| Minta | Megoldás |
|---|---|
| ismétlődő kézi lépéssor | script vagy skill |
| többször megszegett szabály | hook vagy CI-ellenőrzés, nem újabb mondat |
| visszatérő hibaok | új teszt, QA-lépés, pontosabb sablon |
| CI-ban bukik, helyben nem | a helyi ellenőrzés bővítése |
| lassú lépés | mérés, majd gyorsítótár vagy párhuzamosítás |
| nem használt skill, szabály | törlés |

4. **Skillek.** Nézd át a `docs/automation/third-party.md` listáját, és a forráscsomagok újdonságait a rögzített verzió óta. Az aktuálissá vált skillhez nem kell 2 napló, elég, ha a tervezett munkához szükséges. A nem használtakat javasold törlésre.
5. Jelentés a `docs/automation/optimize/_template.md` alapján, `YYYY-MM-DD.md` néven. A `Naplók:` sorba minden átnézett fájlnév kerüljön be, ettől indul újra a számláló.
6. Mutasd be a javaslatokat várható haszon szerint. Amit a felhasználó elfogad, külön issue és külön PR, `automation` címkével.

Nem javasolhatod a tesztek, jogosultságok, jóváhagyások vagy a javítási korlát gyengítését a gyorsaság kedvéért. A `CLAUDE.md` maradjon 80 sor alatt: új szabály mellé keress törölhetőt. Ha nincs elég adat, mondd ki, és ne találj ki javaslatot.
