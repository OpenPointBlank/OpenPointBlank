# Contributing to OpenPointBlank

Thank you for your interest in contributing to **OpenPointBlank**! This project exists strictly for **non-commercial educational, research, and historical preservation purposes** (see [`LICENSE`](LICENSE)). By participating, you agree to abide by our [Code of Conduct](CODE_OF_CONDUCT.md).

---

## 1. Getting Started

1. Read [`BUILD.md`](BUILD.md) to set up Visual Studio 2022+ (with MFC & ATL), the required third-party SDKs, and SQL Server.
2. Fork the repository on [GitHub](https://github.com/OpenPointBlank/OpenPointBlank) and clone your fork locally.
3. Create a descriptive branch from `main` before making changes:
   ```powershell
   git checkout -b fix/short-description
   # or: feat/..., refactor/..., docs/...
   ```

---

## 2. What NOT to Commit

Please make sure your Pull Request never includes:

- **Proprietary game assets** (`.i3Pack`, `.i3s`, `.pef`, `.i3RegXML`, textures, sounds, maps)
- **Commercial third-party SDK binaries or dumps** (`PhysX/SDKs/`, `DirectX9/Lib/`, `fmodex_vc.lib`, etc.)
- **Build outputs or IDE caches** (`Distribute*/`, `Debug*/`, `Release/`, `DevBin/`, `.vs/`, `*.obj`, `*.pch`, `*.pdb`, `*.lib`, `*.dll`, `*.exe`)
- **Personal credentials, database passwords, or private IPs** in server config files
- **Unrelated formatting diffs** in vendor/third-party folders excluded by [`.clang-format-ignore`](.clang-format-ignore)

---

## 3. Code Style, Formatting & Encoding

### Formatting
The repository uses [`.editorconfig`](.editorconfig), [`.clang-format`](.clang-format), and [`.clang-tidy`](.clang-tidy) (Allman braces, 4-wide tabs, `#include` order preserved so `stdafx.h` / `pch.h` stay first).

Before committing C/C++/HLSL changes, format only your modified files:

```powershell
# Check formatting (dry-run)
powershell -NoProfile -ExecutionPolicy Bypass -File tools\format_changed.ps1

# Apply formatting in-place
powershell -NoProfile -ExecutionPolicy Bypass -File tools\format_changed.ps1 -Apply
```

### File Encodings
To avoid MSVC `C4819` warnings and tool/compiler issues, please keep these exact encodings:

| File Types | Encoding | Reason |
| --- | --- | --- |
| `.c`, `.cpp`, `.h`, `.hpp`, `.inl`, `.sql` | **UTF-8 with BOM** | Preserves Korean comments cleanly in MSVC & SSMS |
| `.hlsl`, `.lua`, `.ini`, `.cfg`, `.bat`, `.md` | **UTF-8 without BOM** | DirectX 9 `fxc`, Lua 5.1, `GetPrivateProfileString`, and `cmd.exe` break on BOM bytes |
| `.rc`, `.rc2` | **CP949** (`#pragma code_page(949)`) | Required by Visual Studio `rc.exe` unless migrated to UTF-16LE |

### Korean Developer Comments
Original Korean comments from Zepetto developers are preserved in UTF-8. Translating Korean comments to English during refactoring is welcome, as long as the original technical intent is accurately maintained.

---

## 4. Commit Messages & Pull Requests

- Use clear, concise commit prefixes:
  - `feat:` new functionality or compatibility support
  - `fix:` bug fixes, crash/BugTrap fixes, build fixes
  - `refactor:` code cleanup, modernization, comment translation
  - `docs:` documentation updates (`README.md`, `BUILD.md`, etc.)
  - `chore:` tooling, `.gitignore`, formatting configs
- Keep Pull Requests focused on a single issue or feature.
- In your PR description, include:
  - **What changed** and **why**
  - **How you tested it** (which Client/Server projects built, and whether tested in-game/in-match)
  - Any **SQL schema or stored procedure changes** (add compatible patch scripts under `Server/Source/DataBase/`)

---

## 5. Reporting Bugs

When opening a [GitHub Issue](https://github.com/OpenPointBlank/OpenPointBlank/issues), please include:

- **Component:** Client (`PointBlank.exe`), `i3Engine`, or specific Server (`Game`, `Dedi`, `SIA`, `Trans`, etc.)
- **Environment:** Visual Studio version, build configuration (e.g., `Distribute_Indonesia | Win32`), and game asset version
- **Steps to reproduce** the issue or crash
- **Relevant logs / call stacks** (BugTrap stack trace, `BC.log`, or Server log excerpt - redact any personal paths/IPs)
