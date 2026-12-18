# Project rules for Claude

## What this is

StundenlohnBerechner is a small Windows Forms application that turns a gross monthly salary and a
number of weekly working hours into the matching gross hourly wage. It is an application, **not** a
library: no NuGet package, no `GeneratePackageOnBuild`, no push script. It ships as an Inno Setup
installer that is committed into this repository.

One solution `src/StundenlohnBerechner.sln` with exactly one project
`src/StundenlohnBerechner/StundenlohnBerechner.csproj`, `OutputType` `WinExe`, `UseWindowsForms`.
There is no test project.

Layout inside `src/StundenlohnBerechner`:

- `Program.cs`: the `[STAThread]` entry point. It enables visual styles, runs `Main` and shows a
  message box if that throws.
- `Main.cs`: the whole logic. `ButtonCalculateClick` does the calculation,
  `LoadTitleAndDescription` writes the window title, `InitializeLanguageManager` and
  `LoadLanguagesToCombo` set up the language handling, `ComboBoxLanguageSelectedIndexChanged` and
  `OnLanguageChanged` react to a language switch. Keep new logic in that shape, one small private
  method per concern.
- `Main.Designer.cs` and `Main.resx`: designer generated. `Main.Designer.cs` is the only file with
  German comments and without the copyright header, because Visual Studio wrote it. Do not reformat
  it and do not add `this.`-style cleanups there, the designer rewrites the file.
- `GlobalUsings.cs`: all usings of the project.
- `languages/de-DE.xml` and `languages/en-US.xml`: three keys each (`WeeklyHours`,
  `GrossMonthlySalary`, `Calculate`), copied to the output directory with
  `CopyToOutputDirectory=Always`.
- `License.txt`: copied to the output directory as well, the installer uses it as its license page.
- `Money.ico`: the application and setup icon.

Repository root: `README.md` (the only user documentation, badges plus a link to the changelog),
`Changelog.md`, `License.txt` (MIT), `.gitattributes`, `.gitignore` and `Setup/`. There is no
`Updating.md`, no `HowToUse.md`, no screenshots and no `.github` folder.

`Setup/` holds `StundenlohnBerechner-Setup.iss` (Inno Setup 6 script) and `build-setup-files.bat`
(cleans, publishes, deletes the `*.pdb`). The built `StundenlohnBerechner-Setup.exe` lands there too
but is ignored by git, it is shipped as an asset of the GitHub release.

`build-setup-files.bat` runs with `ECHO off` from its first line, works relative to `%~dp0` instead
of the current directory, and prints paths relative to `src`. Keep it that way, the output should not
carry the local directory layout. `dotnet publish` runs with `--nologo -v quiet` for the same reason,
which is why there is an explicit `ERRORLEVEL` check behind it.

## The calculation

`ButtonCalculateClick` computes

```csharp
var result = Math.Round(wage / (weeklyHours * 13 / 3), 2);
```

`weeklyHours * 13 / 3` is the number of monthly hours, because a month has 52 / 12 weeks, which is
13 / 3 or 4.3333 weeks. That is the usual German payroll convention, it is deliberate, do not
"correct" it to 4 or to 4.35. Input and output are gross values, nothing here knows about taxes or
social security contributions.

`numericUpDownWochenstunden` runs from 0.01 to 60, `numericUpDownBruttomonatslohn` from 0.01 to
10000000000, both with two decimal places. The minimum above zero is what keeps the division safe,
so a `Minimum` of `0` would introduce a division by zero.

## Build

```powershell
dotnet build src/StundenlohnBerechner.sln -c Release
```

- Single target framework `net11.0-windows`, `RuntimeIdentifiers` `win-x64`, no multi-targeting.
- All build properties live directly in `StundenlohnBerechner.csproj`. There is **no**
  `Directory.Build.props` in this repository.
- `TreatWarningsAsErrors` is enabled, so every warning breaks the build, NuGet warnings (`NU****`)
  from restore included. A clean build reports zero warnings, keep it that way.
- `NU1803` (HTTP source usage during restore) is the one warning suppressed via `NoWarn`. Fix
  warnings instead of extending that list. `NuGetAudit` and `NuGetAuditMode=all` are on, so a
  vulnerable transitive package fails the build too.
- Versions come from GitVersion.MsBuild out of the git tags, for example `1.0.8-1` for the first
  commit after tag `1.0.7`. Never edit a version property or an assembly version by hand.
- Restore needs nuget.org. If a private feed is configured globally on the machine and answers 404
  for public packages, restore fails with `NU1301`. Then build with an explicit source:
  `dotnet build src/StundenlohnBerechner.sln --source https://api.nuget.org/v3/index.json`.
- There are no tests. A behaviour change is verified by starting the published executable, checking
  that the window comes up with translated labels and that a calculation returns the expected
  number. Never claim a run happened without running it.

## Code conventions

Follow the surrounding code, it is consistent in every hand written file:

- File header comment block with `<copyright file="..." company="Hämmer Electronics">` and a
  `<summary>`, then the file-scoped namespace. `Main.Designer.cs` is the documented exception.
- XML doc comments on every type and every member, private members included, no exceptions.
- `Nullable`, `ImplicitUsings` and `LangVersion latest` are enabled.
- New `using` directives go into `GlobalUsings.cs`, inside the existing
  `#pragma warning disable IDE0065` block, never at the top of a file. The editorconfig requires
  usings inside the namespace (`csharp_using_directive_placement=inside_namespace:warning`), which
  global usings cannot satisfy, that is what the pragma is for. Do not add other pragmas. The
  comment text in that block is German because Visual Studio generated it, leave it alone.
- Fields, properties, methods and events are always accessed with `this.` qualification
  (`dotnet_style_qualification_for_*` at severity `warning`).
- `src/.editorconfig` also enforces braces everywhere, no multiple blank lines, four spaces, CRLF,
  UTF-8, file scoped namespaces, `System` usings sorted first and `IDE0005` as warning. Analyzer
  warnings are fixed, not silenced.
- Control names keep their German spelling (`numericUpDownWochenstunden`, `buttonBerechne`,
  `textBoxErgebnis`), while methods and language keys are English (`ButtonCalculateClick`,
  `WeeklyHours`). That split is existing style, do not unify it.
- The language files use tabs, CRLF and UTF-8 without BOM. Edit them with a script that preserves
  all three, an editor that "cleans up" whitespace produces a diff over the whole file.

## Known quirks

Do not silently "clean up" these, they are existing behaviour:

- **The window title comes from GitVersion.** `LoadTitleAndDescription` overwrites the designer text
  `Stundenlohn Rechner` with `Application.ProductName + " " + Application.ProductVersion`, so an
  untagged build shows something like `StundenlohnBerechner 1.0.8-1+Branch.master.Sha...`. A release
  build shows the plain version. That is the reason the tag has to exist before the installer is
  built.
- **The language default is set twice.** `InitializeLanguageManager` calls
  `SetCurrentLanguage("de-DE")` before it subscribes to `OnLanguageChanged`, so that call translates
  nothing. What actually fills the labels is `LoadLanguagesToCombo` setting
  `comboBoxLanguage.SelectedIndex = 0`, which raises `SelectedIndexChanged`. The first entry is
  German only because `Directory.EnumerateFiles` returns `de-DE.xml` before `en-US.xml`. The
  explicit `SetCurrentLanguage` call stays as the documented intent.
- **`GetWord` returns `null` for an unknown key** and does not fall back to another language. A key
  added to one language file has to be added to the other one too, otherwise a label goes empty.
- **`SetCurrentLanguage` throws for a missing language.** `LanguageManager` also throws from its own
  constructor when the `languages` folder is missing or holds a non XML file. Both happen while
  `Main` is being constructed, which is why `Program.Main` wraps `Application.Run` in a try block.
- **The currency sign is hardcoded.** `ButtonCalculateClick` appends `" €"` regardless of the
  selected language, and the result text box has no label. The application is a German salary tool,
  that is accepted.
- **The result is not cleared when an input changes.** After a calculation the old number stays in
  `textBoxErgebnis` until the button is pressed again. Known, unchanged.
- **The installer is not tracked.** `Setup/StundenlohnBerechner-Setup.exe` is covered by the `*.exe`
  rule in `.gitignore` and belongs to the GitHub release of its tag, not into a commit. Never
  `git add -f` it back. Up to and including 1.0.8 the installer was committed, so those blobs stay
  in the history and cannot be removed without rewriting it.
- **The `.iss` is UTF-8 with BOM.** Inno Setup 6 only reads a script as UTF-8 if a BOM is present,
  otherwise it falls back to the system code page and turns `Hämmer Electronics` into
  `HÃ¤mmer Electronics` in the installer metadata. Keep the BOM and keep CRLF.
- **`ISCC.exe` compiles without a warning, keep it that way.** The quick launch icon that used to
  write into `{userappdata}` is gone, which is what silenced the `PrivilegesRequired` warning: the
  directive is absent and therefore defaults to `admin`, and per-user areas do not mix with that.
  Anything new under `{userappdata}` or `{userdesktop}` brings the warning back.
- **The publish is self contained.** `build-setup-files.bat` publishes with
  `-r win-x64 --self-contained true`, so the installer carries the .NET runtime and the target
  machine needs nothing preinstalled. The price is roughly 35 MB of installer instead of 2 MB. A
  publish is self contained when its `runtimeconfig.json` has `includedFrameworks` instead of
  `frameworks`.
- **AppVeyor badge without CI in the repository.** `README.md` links an AppVeyor build that is
  configured outside of this repository. There is no pipeline file here.
- **`src/StundenlohnBerechner.sln.DotSettings`** is tracked and holds nothing but a ReSharper user
  dictionary (`Berechner`, `H_00E4mmer`, `Stundenlohn`). Leave it alone.
- **`.gitattributes` sets `* text=auto`** and every rule of the Visual Studio template below it is
  commented out. Any binary file added later needs its own rule, otherwise git decides by heuristic
  whether to normalize its line endings.
- **The startup error dialog cannot be localized.** `Program.Main` catches everything around
  `Application.Run` and shows a message box with an English title, because the most likely failure
  is exactly that the language files could not be loaded. Do not route that title through
  `GetWord`.

## Releasing

1. Make the change.
2. Add an entry at the top of `Changelog.md` in the existing format:
   `* **Version 1.0.8.0 (2026-08-18)** : Short description.`
3. Set `MyAppVersion` in `Setup/StundenlohnBerechner-Setup.iss` to the same four part version.
   Preserve the BOM and CRLF while doing that.
4. Commit that.
5. Tag the commit with the plain version number, no `v` prefix (`1.0.8`, `1.0.7`, ...). The existing
   tags are lightweight tags, create new ones the same way.
6. Push the commits and the tag.
7. **Only now** build the installer: run `Setup/build-setup-files.bat`, then compile
   `Setup/StundenlohnBerechner-Setup.iss` with `ISCC.exe`. The order matters, GitVersion burns the
   version of the current commit into the executable, so building before the tag ships a prerelease
   version to the user. The compile has to stay warning-free.
8. Create the GitHub release for that tag and attach `Setup/StundenlohnBerechner-Setup.exe` to it as
   an asset. The installer is never committed.

The version in the `Changelog.md` has four parts (`1.0.8.0`), the tag has three (`1.0.8`).

There is no `gh` on this machine, so the release goes through the REST API. The token comes from the
credential manager that `git push` already uses, never from a file and never into the output:

```powershell
$cred = "protocol=https`nhost=github.com`n`n" | git credential fill
$tok = ($cred | Select-String '^password=').ToString().Split('=',2)[1]
$h = @{ Authorization = "Bearer $tok"; 'X-GitHub-Api-Version' = '2022-11-28' }
$body = @{ tag_name = '1.0.8'; name = '1.0.8'; body = 'Short description.' } | ConvertTo-Json
$rel = Invoke-RestMethod -Method Post -Headers $h -ContentType 'application/json' -Body $body `
    -Uri 'https://api.github.com/repos/SeppPenner/StundenlohnBerechner/releases'
Invoke-RestMethod -Method Post -Headers $h -ContentType 'application/octet-stream' `
    -InFile 'Setup/StundenlohnBerechner-Setup.exe' `
    -Uri "https://uploads.github.com/repos/SeppPenner/StundenlohnBerechner/releases/$($rel.id)/assets?name=StundenlohnBerechner-Setup.exe"
```

Afterwards check that the asset is reachable without a token and that its size matches the local
file, otherwise the release has no download.

## Git

- **Never amend a commit.** No `git commit --amend`, not for a typo in the message, not to add a
  forgotten file, not even when the commit is still local. Write a follow-up commit instead. The
  release versions come from tags on exact commits, an amended commit leaves its tag pointing at a
  commit that no longer exists in the branch.

## Writing style

- Commit messages are written **in English only**: short, precise subject line, explanatory body
  when needed.
- Code comments and comments in project files such as `.csproj` are **always English**, regardless
  of the language used in the conversation.
- **No em dashes or en dashes**, neither in prose, commit messages, code comments nor documentation.
  Use a regular hyphen, comma, colon, parentheses or a separate sentence.
- German texts (documentation, chat replies) always use real umlauts and ß, never ASCII
  transliterations such as `ae`, `oe`, `ue` or `ss`. Identifiers, file names and configuration keys
  stay unchanged where umlauts are technically undesirable.
