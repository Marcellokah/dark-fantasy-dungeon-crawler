# Dark fantasy dungeon crawler (munkacím)

Souls-szerű, kockás 3D világ festett, koszos pixelart textúrákkal, dinamikus fényekkel. Motor: **Godot 4.8**, GDScript.

Ti adjátok az ötleteket, és ti ítélitek meg a játékélményt. A fejlesztést, tesztelést, hibajavítást és dokumentálást Claude Code végzi az itt leírt folyamat szerint.

- Új gépen kezded? → [docs/automation/setup.md](docs/automation/setup.md)
- Mi a történet? → [docs/story/](docs/story/README.md)

## Napi használat

| Parancs | Mikor | Mi történik |
|---|---|---|
| `/idea <ötlet>` | új mechanika vagy tartalom jut eszedbe | Claude visszakérdez, majd specifikációt ír |
| `/plan <szám>` | jóváhagytad a specifikációt | GitHub Issue-kra bontja |
| `/build <issue>` | kezdődhet a munka | kód, QA, javítás, dokumentáció, PR |
| `/story <ötlet>` | történet, szereplő, helyszín | forgatókönyvet ír, és ellentmondást keres |
| `/story check` | időnként | átnézi a teljes történetet |
| `/optimize` | 10 feladatonként szól, de bármikor futhat | javítja magát a folyamatot |

## Így készül el egy feladat

```mermaid
flowchart TD
  A["/idea: ötlet és kérdések"] --> B["Specifikáció"]
  B -->|te hagyod jóvá| C["/plan: Issue-k"]
  C --> D["/build: teszt és kód"]
  D --> E["Független QA és kódáttekintés"]
  E -->|hiba, legfeljebb 3 kör| F["Automatikus javítás"]
  F --> E
  E -->|3 kör után is hibás| G["Megáll, és megkérdez"]
  E -->|rendben| H["PR és CI"]
  H --> I{"Kockázat"}
  I -->|alacsony| J["Automatikus merge"]
  I -->|emberi| K["A másik fejlesztő jóváhagyja"]
  K --> J
```

### QA
Két külön agent ellenőriz, egymással párhuzamosan. Egyik sem kapja meg a fejlesztő véleményét, és nincs fájlszerkesztő eszközük.

- **`qa`**: lefuttatja a teszteket, elindítja a játékot, képernyőképet néz, és a specifikáció feltételeihez mér. Azt is vizsgálja, hogy a tesztek valóban elbuknának-e hibás működésnél.
- **`reviewer`**: a kódban keres logikai, teljesítmény- és Godot-specifikus hibákat.

### Automatikus javítás
A **`fixer`** agent előbb olyan tesztet ír, amely elbukik a hibával, és csak utána javít. Minden kör után teljes QA következik.

Meglévő tesztet nem gyengíthet. Ezt script ellenőrzi (`tools/risk.mjs --tests-only`): a törölt, kihagyott vagy átírt ellenőrzés megállítja a folyamatot.

A javítás leáll és kérdez, ha 3 kör nem volt elég, ha ugyanaz a hiba visszatér, vagy ha maga a specifikáció hibásnak tűnik.

## Ki engedi be a main ágba?
A döntést script hozza a módosított fájlok alapján (`tools/lib/risk.mjs`), nem Claude. Ami nincs az automatikus listán, ahhoz ember kell.

| Automatikus | A másik fejlesztő jóváhagyása kell |
|---|---|
| játéklogika (`game/src/*.gd`) | jelenet, látvány, hang |
| új teszt | játékadat, meglévő hangolható érték |
| devlog és feladatnapló | történet és specifikáció |
| | automatizálás, CI, projektbeállítás |
| | törölt kód, módosított teszt, 400 sornál nagyobb változás |
| | `needs-human` címke |

A saját PR-t senki sem hagyhatja jóvá, és új commit után a korábbi jóváhagyás érvényét veszti.

Minden PR-nek három kötelező ellenőrzése van:

| Ellenőrzés | Mit néz |
|---|---|
| `game-tests` | importálás, minden script és jelenet betöltése, GdUnit4 tesztek |
| `repo-checks` | az automatizálás öntesztjei és a dokumentáció |
| `human-gate` | a fenti kockázati szabály, és hogy a PR címe létező issue-ra hivatkozik, például `(#12)` |

A CI-ban nem fut AI, ezért nincs szükség megosztott Claude-kulcsra.

## Dokumentáció
A dokumentálás a feladat része. Nélküle a CI nem engedi be a PR-t.

| Hol | Mi |
|---|---|
| [docs/story/](docs/story/README.md) | világ, forgatókönyv, szereplők, nyitott kérdések |
| `docs/specs/` | mit építünk, ellenőrizhető feltételekkel |
| `docs/decisions/` | mit döntöttünk és miért |
| `docs/devlog/` | minden PR-ről egy bejegyzés |
| `docs/automation/` | telepítés, feladatnaplók, elemzések, külső csomagok |

A történet jelenetei azonosítót kapnak (`CH01-S03`), a specifikációk erre hivatkoznak. Amit Claude talált ki, `JAVASLAT` jelöléssel áll ott, amíg jóvá nem hagyjátok.

## Hogyan javítja magát a folyamat?
1. Minden `/build` naplózza a javítóköröket, a hibák okát, a lassú és ismétlődő lépéseket, valamint a ti javításaitokat.
2. 10 új napló után Claude a munkamenet elején szól, hogy érdemes lefuttatni az `/optimize` parancsot.
3. Az `/optimize` legalább két naplóban látott mintára javasol megoldást: scriptet, hookot, tesztet vagy törlést.
4. Minden elfogadott javaslat külön PR, amelyet a másik fejlesztő hagy jóvá.
5. Az `/optimize` és a `/plan` azt is megnézi, hogy kell-e új [külső skill](docs/automation/third-party.md). Telepíteni csak jóváhagyással lehet.
6. A következő elemzés visszaméri, hogy használt-e. Ha nem, a visszavonását javasolja.

A folyamat nem gyengítheti a teszteket, a jogosultságokat vagy a jóváhagyási szabályokat.

## Ketten egy repóban
- Minden munka issue-val kezdődik, a kicsi is. Nélküle a PR nem mehet be.
- Egy issue egy emberé. A `/build` magára veszi, és megáll, ha már másé.
- Egy jelenetfájlt egyszerre egy ág módosít, mert a `.tscn` nehezen egyesíthető.
- A devlog, a napló és a döntések külön fájlok, így nem írjátok felül egymást.

## Mappák

```text
CLAUDE.md            közös szabályok Claude-nak
.claude/agents/      qa, reviewer, fixer
.claude/skills/      a fenti parancsok és négy külső skill
.claude/hooks/       tiltott műveletek, munkamenet-indítás
.github/             CI, human-gate, sablonok
docs/                dokumentáció és forgatókönyv
game/                a Godot projekt
tools/               tesztelő, ellenőrző és beállító scriptek
```

## Korlátok
- A tesztek nem mondják meg, hogy jó-e játszani. Ezért kell ember a látványhoz és az egyensúlyhoz.
- Képernyőkép csak saját gépen készül, a CI-ban nincs videokártya.
- A hookok véletlen hibát állítanak meg. A valódi védelem a GitHub ágvédelme, amelyet külön be kell kapcsolni.
