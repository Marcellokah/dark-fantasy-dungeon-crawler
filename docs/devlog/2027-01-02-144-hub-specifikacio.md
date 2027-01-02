# A hub specifikációja (#144)
Dátum: 2027-01-02

**Mi készült el:** a katedrálisban lévő hub [specifikációja](../specs/011-hub.md), és a hozzá igazított 001, 002, 005, 008 és 010. A feladatok: #144–#151 és az átírt #19.

**Miért így:** a projektgazda azt kérte, hogy a hős mindig a katedrális kapuján át lépjen be. Ez illik ahhoz, hogy a kánon szerint halál után a tábortűznél ébred. A hub ezért bejárható hely lett, nem egyetlen képernyő. A gyors újraindulás miatt az ébredés és a lift átugorható, és semmi nem kötelező a hubban.

**Mit vett észre a QA, és hogyan javítottuk:** a 13. feltétel nem engedte átugrani a liftet, pedig a szabály igen. Most külön mondja ki a teljes utat és az átugrást. Az ébredés helye, a kovácstűz és az oltár jelzése egyik feladatban sem szerepelt, ezek a #151-hez kerültek. Leírtuk, mi történik a harctermi győzelem után, és a 001, 005, 008 és 010 elavult sorait is igazítottuk.

**Ismert hiányok:** a hubból még semmi nincs a játékban. Amíg el nem készül, a New Game és a Continue célja nem változik. A hősök jelenlétének története nyitott kérdés, `/story` kell hozzá.

## Patch notes
- Internal [story]: The hub inside the cathedral is designed: wake at the campfire, walk through the gate, prepare, and ride the chain lift down.
