# A hub specifikációja (#144)
Dátum: 2027-01-02

**Mi készült el:** a katedrálisban lévő hub [specifikációja](../specs/011-hub.md), és a hozzá igazított 001, 002, 005 és 008. A feladatok: #144–#151 és az átírt #19.

**Miért így:** a projektgazda azt kérte, hogy a hős mindig a katedrális kapuján át lépjen be. Ez illik ahhoz, hogy a kánon szerint halál után a tábortűznél ébred. A hub ezért bejárható hely lett, nem egyetlen képernyő. A gyors újraindulás miatt az ébredés és a lift átugorható, és semmi nem kötelező a hubban.

**Mit vett észre a QA, és hogyan javítottuk:** az átnézés után kerül ide.

**Ismert hiányok:** a hubból még semmi nincs a játékban. Amíg el nem készül, a New Game és a Continue célja nem változik. A hősök jelenlétének története nyitott kérdés, `/story` kell hozzá.

## Patch notes
- Internal [story]: The hub inside the cathedral is designed: wake at the campfire, walk through the gate, prepare, and ride the chain lift down.
