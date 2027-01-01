---
name: plan
description: Jóváhagyott specifikációt GitHub Issue-kra bont. Akkor használd, ha egy docs/specs/ fájl jóváhagyott, és kezdődhet a munka.
argument-hint: [specifikáció száma]
---
Specifikáció: $ARGUMENTS

1. Ha az állapota nem `jóváhagyva`, állj meg, és kérj jóváhagyást.
2. Nézd meg a kódot és a nyitott issue-kat, hogy ne legyen átfedés.
3. Bontsd fel. Egy issue:
   - önállóan tesztelhető, és lehetőleg 400 sornál kisebb változás
   - lehetőleg elválasztja a logikát (`game/src`, magától bemehet) a jelenettől és látványtól (emberi jóváhagyás)
   - megnevezi az érintett `.tscn` fájlokat; ugyanazt a jelenetet két párhuzamos issue nem módosíthatja
4. Nézd át a `docs/automation/third-party.md` „Később aktuális skillek” részét. Ha ehhez a funkcióhoz valamelyik kell, és a telepített skillek nem fedik le, javasold a listával együtt, egy mondatos indokkal. Telepíteni csak jóváhagyás után, külön PR-ben szabad. Ha egyik sem kell, ne említsd.
5. Mutasd meg a listát sorrenddel, függőségekkel és azzal, mi futhat párhuzamosan. Jóváhagyás után hozd létre őket `gh issue create` paranccsal, a `.github/ISSUE_TEMPLATE/task.md` szerkezetében. Az elfogadási feltételeket szó szerint vedd át.
6. Írd be az issue-számokat a specifikációba.

Ha nincs GitHub kapcsolat, a feladatok a specifikáció „Feladatok” részébe kerülnek.
