# Beállítás

## Mindkét gépen
1. Programok:
   ```powershell
   winget install GodotEngine.GodotEngine --version 4.8
   winget install GitHub.cli
   ```
   Kell még Git, Git LFS, Node 22 vagy újabb, és Claude Code.
2. Új terminálban:
   ```powershell
   gh auth login
   ```
3. A repo klónozása után, a repo mappájában:
   ```powershell
   git lfs install
   ```
   ```powershell
   claude plugin install godot-prompter@godot-prompter-marketplace --scope user
   ```
   Ha nincs `claude` parancs, mert csak az asztali alkalmazás van telepítve, az alkalmazás beépített példánya is megteszi:
   ```powershell
   & (Get-ChildItem "$env:LOCALAPPDATA\Claude-Data\*\claude-code\*\*\claude.exe" | Sort-Object LastWriteTime | Select-Object -Last 1).FullName plugin install godot-prompter@godot-prompter-marketplace --scope user
   ```
   Ha ez sem találja, kérd meg Claude-ot a sessionben, hogy futtassa a `node tools/doctor.mjs` parancsot, és telepítse a kiírt paranccsal.
   A Claude Code-nak előbb meg kell bíznia a mappában. A plugin verzióját a `.claude/settings.json` rögzíti. A `--scope user` azért kell, mert a `project` csak egyetlen mappára szól, a sessionök viszont külön worktree-ben dolgoznak. Telepítés után indíts új sessiont.
4. A repó publikus, és a commitokban az e-mail címed is látszik. A GitHub rejtett címét a [beállításoknál](https://github.com/settings/emails) találod, ezt add meg a repó mappájában:
   ```powershell
   git config user.email "<szám>+<felhasználónév>@users.noreply.github.com"
   ```
5. Ellenőrzés:
   ```powershell
   node tools/doctor.mjs
   ```

## Több session egyszerre
A Claude asztali alkalmazásban:
1. A repó állandó mappában legyen, ne felhőbe szinkronizált mappában (OneDrive): a Godot gyorsítótára ott hibázhat.
2. Új session indításakor válaszd ki ezt a mappát, és kapcsold be a worktree lehetőséget. Így minden session saját mappát és ágat kap a `.claude/worktrees/` alatt, a gitbe ez nem kerül be.
3. Sessiononként egy issue: `/build <issue>`. Olyanokat indíts egyszerre, amelyek nem függnek egymástól, és nem ugyanazt a jelenetfájlt módosítják.

Friss mappában az első Godot-futás magától elvégzi az importálást. A tesztek több mappában is futhatnak egyszerre. A sebességmérés ne fusson más Godot-munka mellett.

## Egyszer, a GitHubon
1. Repo létrehozása és a main feltöltése.
2. A másik fejlesztő meghívása írási joggal. Az ő review-ja csak így számít.
3. Védelem és címkék. Az első parancs csak megmutatja, mi fog történni:
   ```powershell
   node tools/setup-github.mjs
   ```
   ```powershell
   node tools/setup-github.mjs --apply
   ```

Privát repónál az ágvédelemhez fizetős GitHub csomag kellhet. Nélküle minden ellenőrzés lefut, de a GitHub nem kényszeríti ki őket. Ilyenkor a `tools/automerge.mjs` nem kapcsol be semmit, és kézzel kell merge-elni.

## Frissítés
Godot-frissítéskor együtt módosítandó: `tools/lib/common.mjs`, `.github/workflows/ci.yml` (verzió és SHA512), `game/project.godot`, `CLAUDE.md`, `README.md` és ez a fájl.
