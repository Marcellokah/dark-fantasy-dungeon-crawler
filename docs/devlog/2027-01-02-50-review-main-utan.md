# Nincs új QA, ha csak a main frissült (#50)
Dátum: 2027-01-02

**Mi készült el:** a `tools/review.mjs` elfogadja a korábbi review-t, ha azóta csak a main változásai kerültek az ágba. A PR saját fájljának bármilyen változása továbbra is új QA-t kér.

**Miért így:** a négy utolsó PR-nél két teljes kör, összesen 4,6 perc ment el arra, hogy a main frissült. A projektgazda döntése. Az ára: ha két PR csak együtt hibás, azt a GitHubon futó teljes teszt foghatja meg, QA már nem.

**Mit vett észre a QA, és hogyan javítottuk:** a QA-kör után kerül ide.

**Ismert hiányok:** ha a PR és a main ugyanazt a fájlt módosítja, akkor is új QA kell, ha a két változás nem érinti egymást.

## Patch notes
- Internal: A branch that only picked up the latest main no longer needs a second review.
