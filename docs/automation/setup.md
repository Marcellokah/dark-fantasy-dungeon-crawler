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
   claude plugin install godot-prompter@godot-prompter-marketplace --scope project
   ```
   A Claude Code-nak előbb meg kell bíznia a mappában. A plugin verzióját a `.claude/settings.json` rögzíti.
4. A repó publikus, és a commitokban az e-mail címed is látszik. A GitHub rejtett címét a [beállításoknál](https://github.com/settings/emails) találod, ezt add meg a repó mappájában:
   ```powershell
   git config user.email "<szám>+<felhasználónév>@users.noreply.github.com"
   ```
5. Ellenőrzés:
   ```powershell
   node tools/doctor.mjs
   ```

## Egyszer, a GitHubon
1. Repo létrehozása és a main feltöltése.
2. A másik fejlesztő meghívása írási joggal. Az ő jóváhagyása csak így számít.
3. Védelem és címkék. Az első parancs csak megmutatja, mi fog történni:
   ```powershell
   node tools/setup-github.mjs
   ```
   ```powershell
   node tools/setup-github.mjs --apply
   ```
4. A `.github/CODEOWNERS` miatt a GitHub magától kér áttekintést a legtöbb emberi jóváhagyást igénylő fájlhoz. Névváltozáskor itt kell átírni.

Privát repónál az ágvédelemhez fizetős GitHub csomag kellhet. Nélküle minden ellenőrzés lefut, de a GitHub nem kényszeríti ki őket. Ilyenkor a `tools/automerge.mjs` nem kapcsol be semmit, és kézzel kell merge-elni.

## Frissítés
Godot-frissítéskor együtt módosítandó: `tools/lib/common.mjs`, `.github/workflows/ci.yml` (verzió és SHA512), `game/project.godot`, `CLAUDE.md`, `README.md` és ez a fájl.
