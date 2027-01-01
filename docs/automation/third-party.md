# Külső csomagok

Átnézve és rögzítve: 2027-01-01. Frissítés csak külön PR-ben, a változások átnézése után.

| Csomag | Verzió | Licenc | Hol |
|---|---|---|---|
| [GodotPrompter](https://github.com/jame581/GodotPrompter) | 1.19.1, `30da60cd25a64c7d32096c42b5efe5d73a1f5cc0` | MIT | plugin, `.claude/settings.json` |
| [awesome-gamedev-agent-skills](https://github.com/gamedev-skills/awesome-gamedev-agent-skills): `game-feel`, `level-design` | `1963ef1e45628f2e7ade9acf23ef5f2cb09c0c74` | Apache-2.0 | `.claude/skills/`, változtatás nélkül |
| [GdUnit4](https://github.com/godot-gdunit-labs/gdUnit4) | 6.2.3, `f2e4f8679ebd28e27ef523a4fb7b09e8337bfce9` | MIT | `game/addons/gdUnit4/`, saját tesztjei nélkül |

- A GdUnit4 hivatalos listája a beépítéskor Godot 4.7.1-ig tartott. Godot 4.8 alatt nálunk működik.
- A két másolt skill olyan skillekre is hivatkozik, amelyek nincsenek telepítve. Helyettük a megfelelő `godot-prompter:*` skill használható.
- Megnéztük, de nem építettük be: [Claude Code Game Studios](https://github.com/Donchitos/Claude-Code-Game-Studios). A 78 skillje saját fejlesztési folyamatot hoz, amely ütközne az ittenivel.
