# Automatikus review a kézi jóváhagyás helyett (#23)
Dátum: 2027-01-02

**Mi készült el:** a `human-gate` a `qa` és a `reviewer` agent eredményét nézi, nem a másik fejlesztő jóváhagyását. Az eredményt a `tools/review.mjs` írja a PR-be.

**Miért így:** lásd a [008-as döntést](../decisions/008-automatikus-review.md). A GitHub az eredményt a commithoz köti, ezért új commit után új review kell. A régi kockázati szabály és a tesztjei megszűntek, mert már semmi nem használja őket.

**Ismert hiányok:** az új kapu csak a merge után lép életbe, élesben utána próbálható ki.
