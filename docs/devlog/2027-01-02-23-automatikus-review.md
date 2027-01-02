# Automatikus review a kézi jóváhagyás helyett (#23)
Dátum: 2027-01-02

**Mi készült el:** a `human-gate` a `qa` és a `reviewer` agent eredményét nézi, nem a másik fejlesztő jóváhagyását. Az eredményt a `tools/review.mjs` írja a PR-be.

**Miért így:** lásd a [008-as döntést](../decisions/008-automatikus-review.md). A GitHub az eredményt a commithoz köti, ezért új commit után új review kell. A régi kockázati szabály és a tesztjei megszűntek, mert már semmi nem használja őket.

**Mit vett észre a QA, és hogyan javítottuk:** a `/build` a kapura várt volna, mielőtt a review-t rögzíti, így örökre megáll. Üres indoklással is átment egy gyengített teszt. A kód 3 kör előtt is kérhetett embert, a szabály viszont nem. Az eszközök saját tesztjeinek gyengítését semmi nem jelezte. Mind javítva; a kód hibáira teszt is van.

**Ismert hiányok:** az új kapu csak a merge után lép életbe, élesben utána próbálható ki.

## Patch notes
- Internal: Automatic reviews replace manual approvals; a developer decides only after three failed fix rounds.
