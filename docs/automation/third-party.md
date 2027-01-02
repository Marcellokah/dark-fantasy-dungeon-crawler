# Külső csomagok

Átnézve és rögzítve: 2027-01-01. Frissítés csak külön PR-ben, a változások átnézése után.

| Csomag | Verzió | Licenc | Hol |
|---|---|---|---|
| [GodotPrompter](https://github.com/jame581/GodotPrompter) | 1.19.1, `30da60cd25a64c7d32096c42b5efe5d73a1f5cc0` | MIT | plugin, `.claude/settings.json` |
| [awesome-gamedev-agent-skills](https://github.com/gamedev-skills/awesome-gamedev-agent-skills): `game-feel`, `rpg` | `1963ef1e45628f2e7ade9acf23ef5f2cb09c0c74` | Apache-2.0 | `.claude/skills/`, módosítás nélkül |
| [GdUnit4](https://github.com/godot-gdunit-labs/gdUnit4) | 6.2.3, `f2e4f8679ebd28e27ef523a4fb7b09e8337bfce9` | MIT | `game/addons/gdUnit4/`, saját tesztjei nélkül |

- A GdUnit4 hivatalos listája a beépítéskor Godot 4.7.1-ig tartott. Godot 4.8 alatt nálunk működik.
- A `level-design` és a `create-game-assets` 2027-01-02-án törölve (#110): 31 feladatnapló egyikében sem szerepelt. A `tools/assets.mjs` tőlük függetlenül megmaradt.
- A másolt skillek olyan skillekre is hivatkozik, amelyek nincsenek telepítve. Helyettük a megfelelő `godot-prompter:*` skill használható.
- Megnéztük, de nem építettük be: [Claude Code Game Studios](https://github.com/Donchitos/Claude-Code-Game-Studios). A 78 skillje saját fejlesztési folyamatot hoz, amely ütközne az ittenivel.

## Később aktuális skillek

A `/plan` minden új funkciónál, az `/optimize` minden elemzésnél átnézi ezt a listát. Ha egy sor feltétele teljesül, Claude szól. Telepítés csak jóváhagyás után, külön PR-ben, a skill teljes elolvasása után. Az elutasítás oka is ide kerül, hogy ugyanazt ne kérdezze meg újra.

Forrás, ha nincs más megadva: awesome-gamedev-agent-skills. A lista nem teljes: új témánál a csomag friss tartalmát is meg kell nézni.

| Skill | Mikor aktuális | Előtte nézd meg, elég-e |
|---|---|---|
| `audio-design` | hangok, zene, keverés; a [009](../specs/009-audio.md) óta aktuális, a telepített skill elég hozzá | `godot-prompter:audio-system` |
| `game-visuals` | időjárás, fények, hangulati effektek | `godot-prompter:3d-essentials`, `particles-vfx` |
| `ai-behavior-trees-utility-ai`, `game-ai` | összetettebb ellenfél vagy boss viselkedés | `godot-prompter:ai-navigation`, `limboai` |
| `game-ui-ux` | menük, irányító kezelés, akadálymentesség | `godot-prompter:godot-ui`, `hud-system` |
| `dialogue-systems` | elágazó párbeszédek | `godot-prompter:dialogue-system` |
| `save-systems` | mentés | `godot-prompter:save-load` |
| `performance-optimization` | kevés FPS | `godot-prompter:godot-optimization` |
| `roguelike`, `procedural-gen` | újrakezdős futamok vagy generált pályák; a [008](../specs/008-room-generation.md) óta aktuális, a telepített skill elég hozzá | `godot-prompter:procedural-generation` |
| `level-design` | kézzel tervezett bossterem vagy pihenő, ha a saját szabályaink nem elegek; egyszer már törölve, mert nem használtuk | [008](../specs/008-room-generation.md) |
| `create-game-assets` | kívülről hozott vagy generált kép, mert eddig minden felület kódból készült; egyszer már törölve, mert nem használtuk | `tools/assets.mjs`, `godot-prompter:assets-pipeline` |
| `survival-crafting` | gyűjtögetés, tárgykészítés | nincs megfelelője |
| `steam-publish`, `itch-publish` | kiadás vagy nyilvános demó | `godot-prompter:export-pipeline` |
