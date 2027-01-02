# Párhuzamos sessionök egy gépen (#52)
Dátum: 2027-01-02

**Mi készült el:** egy friss worktree-ben az első Godot-futás magától importál. A `.claude/worktrees/` nem kerül a gitbe, a `/build` pedig megáll, ha az issue-n már dolgozik egy másik session. A használat a `docs/automation/setup.md`-ben van.

**Miért így:** egyszerre több feladat készülhet, például Danifeka harca mellett a zónák és a mentés. Az import a közös Godot-indítóban van, így minden eszközre érvényes, nem kell külön előkészítő lépés.

**Mit vett észre a QA, és hogyan javítottuk:** a hibás vagy félbeszakadt importot senki nem vette észre. A `/build` a saját, frissen létrehozott ágát másik sessionnek nézhette volna. Mindkettő javítva, az importra teszt is van.

**Ismert hiányok:** a `/build` csak a helyi és a feltöltött ágakat látja. Ha két gépen egyszerre kezdődik ugyanaz az issue, azt az issue felelőse jelzi.

## Patch notes
- Internal: Several tasks can be developed side by side on one computer.
