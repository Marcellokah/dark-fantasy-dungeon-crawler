# Feladatnaplók
Feladatonként egy fájl: `<issue>-<name>.json`. A `/build` írja, az `/optimize` olvassa. A `repo-checks` ellenőrzi a formátumát.

```json
{
  "issue": 12,
  "date": "2027-01-01",
  "result": "done",
  "fix_rounds": 1,
  "failures": [{ "round": 1, "found_by": "qa", "cause": "logic", "what": "negatív sebzés gyógyít" }],
  "ci_only_failures": [],
  "slow_steps": ["teljes teszt: 95 s"],
  "repeated_manual_steps": [],
  "human_corrections": [],
  "rules_broken": [],
  "skills_used": ["godot-prompter:state-machine"],
  "trial_breaks": { "total": 12, "missed": 3 }
}
```

- `issue`: az issue száma. A régi naplókban `0` jelzi, hogy nem volt. `result`: `done` vagy `stuck`.
- `cause`: `logic`, `engine-api`, `spec-unclear`, `test-wrong`, `scene-setup`, `visual`, `performance`, `environment`, `docs`, `other`.
- `deferred_to`: a `failures` egy bejegyzésében annak az issue-nak a száma, amelyikre a hiba marad. Az `automerge` oda is beírja.
- `trial_breaks`: a fejlesztő saját próbarontásai (`tools/mutate.mjs`). `total`: hány volt, `missed`: hányat nem vettek észre a tesztek elsőre. Ha nem volt, helyette egy legalább 15 karakteres indoklás. `game/src` változásánál kötelező.
