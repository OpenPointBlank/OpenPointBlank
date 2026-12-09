<p align="center">
  <a href="https://github.com/OpenPointBlank">
    <img src="https://avatars.githubusercontent.com/u/360937440?s=200&v=4" style="width: 128px;" alt="OpenPointBlank logo"/>
  </a>
</p>

<h1 align="center">OpenPointBlank</h1>

<p align="center">
  <a href="https://github.com/OpenPointBlank/OpenPointBlank/actions/workflows/ci.yml">
    <img src="https://github.com/OpenPointBlank/OpenPointBlank/actions/workflows/ci.yml/badge.svg" alt="CI Status"/>
  </a>
</p>

<h3 align="center">An open-source re-implementation and preservation effort for Point Blank (Video Game by Zepetto).</h3>

---

# Contents
- 1 - [Introduction](#1-introduction)
- 2 - [Project Status & Highlights](#2-project-status--highlights)
- 3 - [Repository Structure](#3-repository-structure)
- 4 - [Requirements & Game Assets](#4-requirements--game-assets)
- 5 - [Building & Local Development](#5-building--local-development)
  - 5.1 - [Quick Build Order](#51-quick-build-order)
  - 5.2 - [Local Multi-Client & UDP-Relay Testing (Opt-In)](#52-local-multi-client--udp-relay-testing-opt-in)
- 6 - [Code Style, Encoding & Hygiene](#6-code-style-encoding--hygiene)
- 7 - [Contributing](#7-contributing)
  - 7.1 - [Bug fixes](#71-bug-fixes)
  - 7.2 - [New features & modernization](#72-new-features--modernization)
  - 7.3 - [Translation & documentation](#73-translation--documentation)
- 8 - [License & Disclaimer](#8-license--disclaimer)
- 9 - [Support & Donation](#9-support--donation)

---

# 1. Introduction

**OpenPointBlank** is an open-source re-implementation of Point Blank, created primarily for learning and educational purposes. Back in late 2009, I spent much of my childhood at local *Warnet* (internet cafes) just to play Point Blank. As a kid, I didn't have much money for hourly rates, so I saved my pocket money to buy *Paket Malam* (the cheapest overnight package, running from 22:00 to 05:00). When the legendary Point Blank player `JinX*|Pro-Amanda` (the first player to reach General rank in Indonesia) went viral back in the day, it motivated me to chase the same rank - and I finally achieved it in late 2019. Even 17 years later, I still occasionally follow Point Blank Indonesia updates. A few months ago, I came across the [original Point Blank source code leaked on GitHub](https://github.com/RakaKuswanto/src_pointblank_blow).

Point Blank brought me this far - I became a programmer because of this game, and it truly changed my life. Back in the day, I used rEdox Packet Editor to manipulate network packets for massive EXP in a single match, along with other hacking experiments. From that moment on, I fell in love with learning how networking works, reverse engineering, etc.

That's why I started this project: purely for educational purposes and to bring back my childhood memories.

Dear Zepetto,

Thank you! And please allow me to keep this project going as an educational tribute.

---

# 2. Project Status & Highlights

OpenPointBlank focuses on **backward compatibility first**: keeping the original Point Blank `3.15` baseline intact while modernizing the toolchain and supporting multiple Point Blank asset eras.

- **Modern Windows Toolchain**: Builds cleanly on **Visual Studio 2022 & 2026 (`MSVC v143`–`v145`)** with the Windows 10/11 SDK (`Win32 / x86`) and non-elevated `asInvoker` UAC manifests for `PointBlank.exe` and `PBConfig.exe`.
- **Multi-Era Asset & UI Compatibility**: Supports compiled UI framework versions (`UFV_1_0`, `UFV_1_1`, `UFV_1_2`, `UFV_1_5`), preserves `ISS v38` shader caching with non-destructive precompiled bytecode fallback (`ISS v35`+), and supports both legacy and newer virtual texture packs.
- **All 20 Room Modes & Weapon Rules**: Unlocks all 20 room modes (including **AI Mode / Battle with Bot**) and backward-compatible weapon restriction rules across UI eras and SQL stored procedures.
- **Full Backend Server Stack & SQL Database**: Complete 10-project server suite (`Control`, `Trans`, `SIA`, `Clan`, `Messenger`, `Cast`, `Game`, `Dedication`, `ZLog`, `S2MO`) with SQL Server initialization schemas and compatibility patches under `Server/Source/DataBase/`.
- **28 Standalone i3Engine Tools**: Modernized asset, UI, scene, character, level, shader, and pack editors under `Client/i3/Tools/Tools.sln` — documented in **[`docs/I3_TOOLS_GUIDE.md`](docs/I3_TOOLS_GUIDE.md)**.
- **Decoupled SemVer 2.0.0 Versioning**: Releases follow standard Semantic Versioning (`v0.1.0`, `v0.2.0`, ...) decoupled from Zepetto's internal build numbers — see **[`docs/VERSIONING.md`](docs/VERSIONING.md)**.

| Layer | Baseline / Supported Target |
| --- | --- |
| **Platform & Architecture** | Windows 10 / 11 (`Win32` / `x86`), DirectX 9.0c |
| **Compiler & SDK** | Visual Studio 2022 / 2026 (`MSVC v143`–`v145`), Windows 10/11 SDK |
| **Game & Wire Protocol** | Point Blank `3.15` baseline (`VER_SC_PROTOCOL 1015.12`) |
| **UI Framework Versions** | `UFV_1_0` (`UI_V10`), `UFV_1_1` (`UI_V11`), `UFV_1_2`, `UFV_1_5` (`UI_V15`) |
| **Shader Cache (`i3ShaderCache`)** | `ISSVersion 38` primary with precompiled bytecode fallback (`v35`+) |
| **Physics Engine** | NVIDIA PhysX `2.8.1` and `2.8.4` |

---

# 3. Repository Structure

| Folder | Description |
| --- | --- |
| `Client/i3/` | Zepetto's **i3Engine** (graphics, scene graph, physics, audio, UI, shaders, Lua scripts) and **28 standalone SDK tools** (`Client/i3/Tools/Tools.sln`) |
| `Client/Source/` | Point Blank game client (`ClientSource`), `i3Viewer`, `BugTrap`, `Avatar`, `PBConfig`, and opt-in client config template (`ClientSource/Config/OpenPointBlank.ini`) |
| `Common/` | Shared protocol, game structures, and definitions used by both Client and Server |
| `Server/i3Server/` | Server-side i3Engine networking and base libraries |
| `Server/Source/` | Full server stack (`Control`, `Cast`, `Trans`, `SIA`, `Clan`, `Messenger`, `Game`, `Dedication`, `ZLog`, `S2MO`) and SQL Server database scripts (`DataBase/`) |
| `docs/` | Project documentation, including [`VERSIONING.md`](docs/VERSIONING.md) (SemVer 2.0.0 & legacy version layers) and [`I3_TOOLS_GUIDE.md`](docs/I3_TOOLS_GUIDE.md) (i3Engine tools & `.i3*` formats) |
| `tools/` | Helper scripts for CI hygiene/encoding checks (`ci_check_hygiene.py`), formatting (`format_changed.ps1`), `UserFileList.dat` generation (`generate_userfilelist.ps1`), and release packaging (`package_client_release.ps1`, `package_server_release.ps1`) |

---

# 4. Requirements & Game Assets

OpenPointBlank **does not** distribute proprietary Point Blank game assets or third-party commercial SDKs. To build and run the project locally on Windows, you will need:

- **Visual Studio 2022 or newer** with the **Desktop development with C++** workload (including **C++ MFC** and **C++ ATL** for latest build tools, x86 & x64)
- **Third-party SDKs** (not redistributed in this repository — see **[`BUILD.md`](BUILD.md)** for exact folder layouts):
  - DirectX SDK (June 2010)
  - NVIDIA PhysX **2.8.1** or **2.8.4** SDK
  - FMOD Ex 4.x low-level API
  - BugTrap (`BugTrap.lib` / `BugTrap.dll`, buildable from `Client/Source/BugTrap/`)
- **Microsoft SQL Server** (for the database schemas and stored procedures under `Server/Source/DataBase/`)
- **Point Blank client game assets** (`.i3Pack` archives, maps, textures, audio, and UI scripts)

---

# 5. Building & Local Development

Full step-by-step instructions are documented in **[`BUILD.md`](BUILD.md)**. All solutions target **`Win32` (`x86`)**.

## 5.1 Quick Build Order
1. **S2MO networking library** — `Server/Source/S2MO/S2MO.sln` (`Debug` and `Release | Win32`)
2. **i3Engine** — `Client/i3/Project/I3_DX/I3_DX.sln` (`Distribute | Win32`, plus `Debug | Win32` for debug client/tools)
3. **Game Client** — `Client/Source/ClientSource/ClientSource.sln` (`Distribute_Indonesia` or `Distribute_English | Win32`; `Debug_Indonesia | Win32` for debugging)
4. **Server Stack & Database** — solutions under `Server/Source/` (including `Dedication/Dedi/DediServer.vcxproj`) + SQL scripts in `Server/Source/DataBase/`
5. **Standalone i3Engine Tools (Optional)** — `Client/i3/Tools/Tools.sln` (`Debug | Win32`) to build all 28 asset/editor utilities (see **[`docs/I3_TOOLS_GUIDE.md`](docs/I3_TOOLS_GUIDE.md)**)

## 5.2 Local Multi-Client & UDP-Relay Testing (Opt-In)

All local development conveniences are **disabled (`0`) by default** so unconfigured builds behave 100% identically to the original Point Blank baseline:

- **Client (`Config/OpenPointBlank.ini`)**: Copy [`Client/Source/ClientSource/Config/OpenPointBlank.ini`](Client/Source/ClientSource/Config/OpenPointBlank.ini) into your test client's `Config/` directory to opt into running multiple `PointBlank.exe` instances (`AllowMultipleInstances = 1`), automatic local UDP port probing (`UdpPortAutoProbe = 1`), and loopback/LAN relay IP auto-fixing (`AutoFixRelayIp = 1`).
- **DediServer (`Config.ini` `[Relay]`)**: Supports `UdpIp = "0.0.0.0"` (`INADDR_ANY`) and opt-in lightweight `[Relay]` options (`RelayMode`, `SkipXmlLoad`, `SkipMapLoad`, `DisableHackKick`) for local single-machine battle testing without full server-side map/XML packs.

---

# 6. Code Style, Encoding & Hygiene

This repository enforces consistent formatting, file encodings, and static-analysis configurations:

- [`.editorconfig`](.editorconfig) & [`tools/ci_check_hygiene.py`](tools/ci_check_hygiene.py) — repository encoding and artifact hygiene rules:
  - `.c`, `.cc`, `.cpp`, `.cxx`, `.h`, `.hh`, `.hpp`, `.hxx`, `.inl`, `.sql` containing non-ASCII text (such as historical Korean comments): **UTF-8 with BOM** (required for MSVC `C4819` & SQL Server tooling)
  - `.md`, `.ps1`, `.bat`, `.ini`, `.cfg`, `.lua`, `.hlsl`: **UTF-8 without BOM**
  - `.rc`, `.rc2`: **CP949** preserved for legacy Win32 resource scripts
- [`.clang-format`](.clang-format) & [`.clang-format-ignore`](.clang-format-ignore) — Allman braces, 4-wide tabs, `#include` order preserved
- [`.clang-tidy`](.clang-tidy) — safe `clang-analyzer-*` and `bugprone-*` checks

Before opening a pull request, format your modified C/C++ files and run the CI hygiene check:

```powershell
pwsh ./tools/format_changed.ps1
python ./tools/ci_check_hygiene.py
```

---

# 7. Contributing

Contributions are welcome! Please read [`CONTRIBUTING.md`](CONTRIBUTING.md) and our [`CODE_OF_CONDUCT.md`](CODE_OF_CONDUCT.md) before opening an Issue or Pull Request on [GitHub](https://github.com/OpenPointBlank/OpenPointBlank).

## 7.1 Bug fixes
Check the [issue tracker](https://github.com/OpenPointBlank/OpenPointBlank/issues) for open bugs, crash reports, or compatibility issues. Feel free to comment on an issue before working on a fix to avoid duplicate effort.

## 7.2 New features & modernization
Areas where help is especially appreciated:
- Modernizing legacy MSVC / Win32 / DirectX 9 code for newer compilers and Windows versions
- Improving compatibility across Point Blank game asset eras while preserving baseline behavior via opt-in configuration
- Fixing client/server protocol, physics, AI mode, and runtime stability issues

## 7.3 Translation & documentation
The original codebase contains many historical comments written in Korean (preserved in UTF-8). Translating comments, improving build guides, and documenting engine/protocol internals are all very helpful contributions.

---

# 8. License & Disclaimer

This repository is shared under an **Educational & Non-Commercial Notice** - see [`LICENSE`](LICENSE) for full details.

- **Original code & trademarks:** *Point Blank* and the *i3Engine* remain the exclusive intellectual property of **Zepetto Co.** No ownership or commercial license is claimed over Zepetto's code.
- **Third-party libraries:** Bundled libraries (`Boost`, `zlib`, `libpng`, `Lua`, `Ogg Vorbis`, `BugTrap`, etc.) retain their respective original licenses.
- **OpenPointBlank contributions:** Original patches, tooling, scripts, and documentation are provided "AS IS" strictly for **non-commercial educational, research, and historical preservation purposes**.

No copyright infringement is intended; if you are a rights holder with concerns, please contact the repository maintainer.

---

# 9. Support & Donation

OpenPointBlank is a free, open-source passion project. If you enjoy this project, learned something from it, or want to support ongoing development, maintenance, and coffee for late-night debugging sessions, any voluntary support is deeply appreciated!

- **Star this repository** on GitHub to help others discover the project
- **Contribute** code, bug reports, or documentation via Issues & Pull Requests
- **Donations (optional):**
  - [Buy Me a Coffee](https://buymeacoffee.com/yuliusardian)
  - [Saweria (Indonesia)](https://saweria.co/yuliusardian)

*All donations are strictly voluntary and go toward supporting open-source development time and tooling - no in-game items, advantages, or commercial services are sold.*
