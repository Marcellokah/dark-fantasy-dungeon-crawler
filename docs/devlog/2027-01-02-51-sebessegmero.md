# Közös sebességmérő (#51)
Dátum: 2027-01-02

**Mi készült el:** a `tools/perf.mjs` megméri egy vagy több jelenet betöltési idejét, képkockánkénti GPU-idejét és FPS-ét. A `--max-gpu` határ túllépése hiba.

**Miért így:** négy feladatnapló szerint is külön script kellett hozzá. A p95 számít a határnál, mert az átlag elrejti az akadásokat.

**Mit vett észre a QA, és hogyan javítottuk:** a hibásan írt vagy érték nélküli kapcsolót csendben kihagyta, így a határt nem ellenőrizte. Most megáll rajta. A betöltési idő a jelenetek sorrendjétől függött, ezért minden jelenet külön Godot-folyamatban fut.

**Ismert hiányok:** csak azt a gépet méri, amelyiken fut, és CI-ban nem működik. A Radeon 680M-en ott kell lefuttatni.

## Patch notes
- Internal: A shared tool measures how fast a scene loads and renders.
