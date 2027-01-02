# A /build skill feltöltése (#7)
Dátum: 2027-01-02

**Mi készült el:** a `/build` skill bekerült a repóba, így mindkét fejlesztőnél működik. Issue nélküli kérésnél először issue-t hoz létre.

**Miért így:** a `.gitignore` `build/` sora a skill mappáját is kizárta, ezért csak egy gépen volt meg, és ezt semmi nem jelezte. Teszt figyeli, hogy a `CLAUDE.md`-ben említett összes parancs a repóban van-e.

**Ismert hiányok:** a `/build` teljes útja issue-tól PR-ig még nem futott végig éles feladaton.
