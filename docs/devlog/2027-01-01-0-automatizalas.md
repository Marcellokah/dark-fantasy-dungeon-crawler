# Fejlesztési automatizálás (#0)
Dátum: 2027-01-01

**Mi készült el:** a teljes folyamat az ötlettől a merge-ig: parancsok, független QA, automatikus javítás, kockázati kapu, dokumentáció és önfejlesztés.

**Miért így:** lásd a `docs/decisions/` mappát.

**Mit vett észre a QA, és hogyan javítottuk:** a folyamatot egy próbafeladaton teszteltük, három szándékosan elrejtett hibával. A QA és a reviewer egymástól függetlenül mindhármat megtalálta, a fixer hét új teszttel javította. A próba két hiányt is feltárt: a tesztfuttató az első bukásnál leállt, és az üres devlog átment az ellenőrzésen. Mindkettő javítva. A próba kódja nem került a játékba, a naplója igen.

**Ismert hiányok:** a GitHubon futó részek (CI, human-gate, automatikus merge) még nem futottak élesben, mert a repo nincs feltöltve.
