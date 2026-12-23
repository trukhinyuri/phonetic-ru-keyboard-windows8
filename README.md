# Russian – QWERTY (Mac) keyboard layout for Windows

[![build](https://github.com/trukhinyuri/russian-phonetic-keyboard-windows/actions/workflows/build.yml/badge.svg)](https://github.com/trukhinyuri/russian-phonetic-keyboard-windows/actions/workflows/build.yml)

Apple's macOS **Russian – QWERTY** layout (called **Russian – Phonetic** before
macOS renamed it; `com.apple.keylayout.Russian-Phonetic`) for Windows 10 and
Windows 11 on **ARM64**, **x64** and **x86**. Every key, every Shift and Option
combination and the Mac Caps Lock behaviour are the same as on a Mac:
[400 of 400 values match](docs/sources.md#apples-data).

Microsoft's own layout tool cannot build for ARM64, so here one `.klc` source is
compiled to a native DLL for each architecture.
[Every build](https://github.com/trukhinyuri/russian-phonetic-keyboard-windows/actions/workflows/build.yml)
is installed on x64 and ARM64 Windows, which then has to type the right character
for every key.

![Russian – QWERTY (Mac) layout](docs/layout.svg)

*Left: Shift / base, or a letter above the Latin key it is on. Right, coloured:
Shift+AltGr / AltGr, the Mac Option layer.*

[Русская версия ниже](#по-русски).

## Install

1. Download `kbdrumph-<version>-setup.exe` from the
   [latest release](https://github.com/trukhinyuri/russian-phonetic-keyboard-windows/releases/latest)
   and run it. Approve the administrator prompt. The program is not code-signed:
   if Windows shows *Windows protected your PC*, choose *More info > Run anyway*.
2. Switch layouts with **Win+Space**. The layout is listed under Russian as
   *Russian - QWERTY (Mac)*. If an already running application does not pick it
   up, sign out and back in.

To remove it, uninstall *Russian - QWERTY (Mac) keyboard layout* in
*Settings > Apps > Installed apps*. This takes the keyboard out of the input
methods of the account that runs the uninstaller. Anyone else who added it, or
you if another account approved the administrator prompt, should remove it in
their own language settings.

For an unattended installation, run the setup program with
`/VERYSILENT /SUPPRESSMSGBOXES /NORESTART`. It returns 0 on success, 7 when
nothing was installed and 10 when the layout is installed but could not be
added to your input methods.

**Zip package.** `kbdrumph-<version>.zip` holds the same DLLs and scripts, which
you can read before you run them. Extract it to a folder on a local disk and
double-click `install.cmd`, or `uninstall.cmd` to remove the layout. Use the
same package to remove the layout as you used to install it.

The installer works on every Windows architecture and only touches what it
installs. It places the native DLL in `System32` and the 32-bit (WOW64) DLL in
`SysWOW64`, and registers the layout under
`HKLM\SYSTEM\CurrentControlSet\Control\Keyboard Layouts`, picking a free
`A0xx0419` identifier the way MSKLC does. It then adds the layout to your input
methods with `InstallLayoutOrTip`, the same API that MSKLC's installer uses.
Your other languages and keyboards are left as they are. Running it again
upgrades an installed copy in place. From PowerShell you can also run
`powershell -ExecutionPolicy Bypass -File .\Install.ps1` (or `Uninstall.ps1`).

The DLLs and the setup program are not code-signed, so SmartScreen may warn
about the download. The SHA-256 of each file is next to it in the release. If
[Smart App Control](https://support.microsoft.com/topic/what-is-smart-app-control-285ea03d-fa88-4d56-882e-6698afdb7003)
is turned on, Windows may refuse to load them.

### Upgrading from 1.x

The 1.x layouts use other DLL names, so 2.0 installs next to them instead of
replacing them. `install.cmd` warns when one is still present. The setup program
does not, so look for an older *Russian - Phonetic* entry in Win+Space. To
remove an old one:

1. Remove the old keyboard under *Settings > Time & language > Language &
   region > Russian > Keyboards*.
2. If it came from one of the 2013 installers ("Russian - Phonetic - Trukhin
   ..."), uninstall it from *Settings > Apps > Installed apps*.
3. The 2025 ARM64 workaround ("Russian Phonetic (QWERTY)", `RuPhon.dll`) and the
   MacBook Pro 16 DLLs (`RTruk16.dll`) have no uninstaller. As administrator,
   delete the key under
   `HKLM\SYSTEM\CurrentControlSet\Control\Keyboard Layouts` whose `Layout File`
   is that DLL, then delete the DLL from `System32` (and `SysWOW64`).

## The layout

| | macOS | Windows |
|---|---|---|
| Letters, digits, punctuation | as on the Mac (`я ш е р т ы у и о п ю ж э`, `а с д ф г ч й к л`, `з х ц в б н м`, `щ` on <kbd>&#96;</kbd>, `ь ъ` on <kbd>-</kbd> <kbd>=</kbd>) | identical |
| Option layer (`ё`, `є ї і ґ ў`, `ђ љ њ ћ џ ѕ ј`, `« » „ “ ” ’`, `₽ № § ¶ • ° ≈ ≤ ≥ …`, `[ ] { } \`) | <kbd>Option</kbd> and <kbd>Shift</kbd>+<kbd>Option</kbd> | <kbd>AltGr</kbd> (right <kbd>Alt</kbd>) and <kbd>Shift</kbd>+<kbd>AltGr</kbd> |
| Caps Lock | selects the whole Shift layer, digits and punctuation too; <kbd>Shift</kbd> does not undo it | identical |
| Option+Space | no-break space | <kbd>AltGr</kbd>+<kbd>Space</kbd> |
| Keypad decimal key | `,` | `,` |

Some practical notes:

- **ё** is <kbd>AltGr</kbd>+<kbd>E</kbd> or <kbd>AltGr</kbd>+<kbd>2</kbd>, and
  **Ё** adds <kbd>Shift</kbd>, just like Option on the Mac. **₽** is
  <kbd>AltGr</kbd>+<kbd>R</kbd>.
- Brackets are on <kbd>AltGr</kbd>+<kbd>9</kbd>/<kbd>0</kbd> (`[` `]`) and
  <kbd>Shift</kbd>+<kbd>AltGr</kbd>+<kbd>9</kbd>/<kbd>0</kbd> (`{` `}`), and
  backslash is on <kbd>Shift</kbd>+<kbd>AltGr</kbd>+<kbd>/</kbd>. As on the Mac,
  `_ | ~` are not part of this layout, so type them in your English layout.
- Shortcuts are not affected: <kbd>Ctrl</kbd>+<kbd>C</kbd>, <kbd>Ctrl</kbd>+<kbd>V</kbd>
  and the rest work as in English layouts. Terminal control keys behave as in
  the US layout: <kbd>Ctrl</kbd>+<kbd>[</kbd> is Esc, and so on.
- Left <kbd>Alt</kbd> stays a normal Alt key. Windows cannot turn it into an
  Option key, because Alt combinations are reserved for menus. As with every
  AltGr layout, <kbd>Ctrl</kbd>+<kbd>Alt</kbd> also produces the AltGr characters.
- **ANSI vs ISO keyboards.** The Mac <kbd>&#96;</kbd> key (`щ`) is the top-left key
  on ANSI (US-style) keyboards, which is where this layout puts it. ISO
  keyboards have an extra key next to left <kbd>Shift</kbd>, and it types `>` and
  `<`, like the Mac's <kbd>§</kbd> key.

[docs/sources.md](docs/sources.md) lists the data sources and explains each
decision, including the few places where Windows differs from macOS.

## Other Russian layouts for Windows

This project covers one layout. If you are used to a different one, these may
suit you better:

- **Already in Windows:** *Russian - Mnemonic*. Nothing to install, but some
  letters are typed as sequences of keys.
- **The standard Mac layout (ЙЦУКЕН, *Russian*):**
  [mac-keyboard-windows](https://github.com/itechmeat/mac-keyboard-windows),
  which also brings the Mac's Cmd shortcuts, or
  [kbdwinmac](https://github.com/Thedimka/kbdwinmac).
- **ЯВЕРТЫ:** [yaWERTY](https://github.com/githubcatw/yaWERTY).
- **The phonetic layout from Ubuntu:**
  [russian-phonetic-keyboard](https://github.com/epoblaguev/russian-phonetic-keyboard).
  It also has a Mac version with the same letters, without the Mac's Option
  layer.

## Build from source

You need Windows 10 or 11 (x64 or ARM64) and Visual Studio 2022 or newer. The
free *Build Tools* are enough, with the **MSVC x64/x86** and **MSVC ARM64**
build tools and a **Windows SDK**.

```powershell
.\build.ps1 -Package              # out\bin\<arch>\kbdrumph.dll and out\kbdrumph-<version>.zip
.\tests\Test-Generator.ps1        # .klc parser and generator regression cases
.\tests\Test-Tables.ps1           # all architectures contain identical tables
.\tests\Test-Layout.ps1           # every key and modifier state matches macOS
.\tests\Test-Layout.ps1 -Mode Installed   # the same, asked from Windows (after installing)
.\build.ps1 -Installer            # also out\kbdrumph-<version>-setup.exe, needs Inno Setup 6
.\tests\Test-Setup.ps1            # installs, upgrades and removes it: use a test machine
```

On a Mac, `swift tests/check-macos.swift` compares the test data with the layout
that macOS itself uses.

| Path | What it is |
|---|---|
| [`layout/kbdrumph.klc`](layout/kbdrumph.klc) | The layout source, in Microsoft Keyboard Layout Creator 1.4 format. It opens in MSKLC. |
| [`tools/KbdLayout.psm1`](tools/KbdLayout.psm1) | Turns the `.klc` file into the C tables, resources and exports of a layout DLL, with the same tables MSKLC's own compiler produces. |
| [`build.ps1`](build.ps1) | Builds `arm64` (ARM64X, like Windows' own ARM64 layouts), `amd64`, `x86` and `wow64` DLLs with MSVC. |
| [`installer/`](installer) | `Install.ps1` / `Uninstall.ps1`, the double-click `.cmd` wrappers and the Inno Setup script. The setup program runs the same two scripts. |
| [`tests/`](tests) | Generator regression cases, table comparison across architectures, and key-by-key checks against [`macos-russian-qwerty.json`](tests/macos-russian-qwerty.json), Apple's layout transcribed per key and modifier state. |
| [`tools/kbddump/`](tools/kbddump) | A small tool that prints all tables of a layout DLL. |
| [`tools/New-LayoutChart.ps1`](tools/New-LayoutChart.ps1) | Draws `docs/layout.svg` from the `.klc` file. |

**Why not just MSKLC?** Microsoft Keyboard Layout Creator 1.4 cannot build
ARM64 DLLs, and the ones it builds for other platforms come from a 2005
toolchain. Here the `.klc` file stays the source and MSKLC can still edit it,
but the DLLs are built by a current MSVC the way Windows builds its own
layouts. They have no entry point, no C runtime and no imports, and every
table lives in one read-only `.data` section, which is the section the kernel
reads. The table test compiles the same file with MSKLC's `kbdutool` (pass
`-KbdUtool <path>`) and requires identical tables.

GitHub Actions runs on every push to `master`, every pull request and every
`v*` tag. It lints the workflows and the scripts, runs the generator tests,
builds all architectures once, compares their tables and checks every key
against macOS. Clean x64 and ARM64 machines then take the built files, install
the layout, check it again through `ToUnicodeEx`, uninstall it, and do the same
with the setup program. A `v*` tag publishes the same files with a signed build
provenance, which
`gh attestation verify <file> --repo trukhinyuri/russian-phonetic-keyboard-windows`
checks.

The MSKLC comparison does not run in CI, because MSKLC cannot be redistributed.
After changing `tools/KbdLayout.psm1`, install MSKLC from Microsoft and run
`tests\Test-Tables.ps1 -KbdUtool <path to kbdutool.exe>` locally.

## History

This repository started in 2012 with MSKLC layouts for Boot Camp on a MacBook
Pro 13 (2011) and later a MacBook Pro Retina 15 (2013) under Windows 8. In 2025
an ARM64 workaround was added for a Surface Pro. Version 2.0 (2026) replaces
all of them with a single layout taken from Apple's data and built for every
architecture. The old layouts remain in the git history; a copy of Microsoft
Keyboard Layout Creator that the ARM64 workaround had included was removed from
the branches and tags, because its licence does not allow redistribution. See
[CHANGELOG.md](CHANGELOG.md).

## License

[Apache License 2.0](LICENSE). Copyright 2012–2026 Yuri Trukhin. Apple and macOS
are trademarks of Apple Inc. This project is not affiliated with Apple or
Microsoft.

---

## По-русски

Раскладка **«Русская – QWERTY»** из macOS (раньше она называлась
**«Русская – фонетическая»**, её ещё зовут ЯШЕРТЫ) для Windows 10 и 11 на
**ARM64**, **x64** и **x86**. Она повторяет Mac полностью. Все буквы на тех же местах. Слой Option
доступен через правый <kbd>Alt</kbd> (<kbd>AltGr</kbd>): там `ё` (<kbd>AltGr</kbd>+<kbd>E</kbd>
или <kbd>AltGr</kbd>+<kbd>2</kbd>), `₽` (<kbd>AltGr</kbd>+<kbd>R</kbd>), украинские,
белорусские, сербские и македонские буквы, кавычки «ёлочки». Caps Lock
работает, как на Mac: включает весь слой Shift. Скобки `[` `]` набираются через
<kbd>AltGr</kbd>+<kbd>9</kbd>/<kbd>0</kbd>, `{` `}` через
<kbd>Shift</kbd>+<kbd>AltGr</kbd>+<kbd>9</kbd>/<kbd>0</kbd>, `\` через
<kbd>Shift</kbd>+<kbd>AltGr</kbd>+<kbd>/</kbd>. Знаков `_ | ~` в раскладке нет,
как и на Mac: для них переключитесь на английскую.

**Установка:** скачайте `kbdrumph-<версия>-setup.exe` из раздела
[Releases](https://github.com/trukhinyuri/russian-phonetic-keyboard-windows/releases/latest),
запустите и подтвердите запрос администратора. У программы нет цифровой подписи.
Если Windows покажет окно «Система Windows защитила ваш компьютер», нажмите
*Подробнее > Выполнить в любом случае*. При включённом Smart App Control Windows
может не загрузить раскладку. Переключение раскладок:
<kbd>Win</kbd>+<kbd>Пробел</kbd>. Если какая-то программа не видит раскладку,
выйдите из системы и войдите снова. Удаление: *Параметры > Приложения >
Установленные приложения*. Тот же набор есть в виде zip-архива со скриптами
`install.cmd` и `uninstall.cmd`. Старые версии 1.x
устанавливаются отдельно, как их удалить, описано в разделе
[Upgrading from 1.x](#upgrading-from-1x).
