# Nincs új QA, ha csak a main frissült (#50)
Dátum: 2027-01-02

**Mi készült el:** a `tools/review.mjs` elfogadja a korábbi review-t, ha azóta csak a main változásai kerültek az ágba. A PR saját fájljának bármilyen változása továbbra is új QA-t kér.

**Miért így:** a négy utolsó PR-nél két teljes kör, összesen 4,6 perc ment el arra, hogy a main frissült. A projektgazda döntése. Az ára: ha két PR csak együtt hibás, azt a GitHubon futó teljes teszt foghatja meg, QA már nem.

**Mit vett észre a QA, és hogyan javítottuk:** ha az összefésülés eldobta a main javítását, a fájl ugyanolyan maradt, mint a review-nál, ezért a szabály átengedte. Most minden olyan fájl új review-t kér, amelyet a main módosított, és a PR mégis eltér tőle. Az egymásra épülő PR-ekre tett kivétel a 2. körben újabb rést nyitott, ezért kikerült.

**Ismert hiányok:** egymásra épülő PR-eknél az alsó beolvadása után új QA kell. Akkor is, ha a PR és a main ugyanazt a fájlt módosítja, még ha a két változás nem érinti is egymást.

## Patch notes
- Internal: A branch that only picked up the latest main no longer needs a second review.
