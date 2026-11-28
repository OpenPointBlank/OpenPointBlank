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
- 2 - [Repository Structure](#2-repository-structure)
- 3 - [Requirements & Game Assets](#3-requirements--game-assets)
- 4 - [Building the Game (Client & Server)](#4-building-the-game-client--server)
- 5 - [Code Style & Formatting](#5-code-style--formatting)
- 6 - [Contributing](#6-contributing)
  - 6.1 - [Bug fixes](#61-bug-fixes)
  - 6.2 - [New features & modernization](#62-new-features--modernization)
  - 6.3 - [Translation & documentation](#63-translation--documentation)
- 7 - [License & Disclaimer](#7-license--disclaimer)
- 8 - [Support & Donation](#8-support--donation)

---

# 1. Introduction

**OpenPointBlank** is an open-source re-implementation of Point Blank, created primarily for learning and educational purposes. Back in late 2009, I spent much of my childhood at local *Warnet* (internet cafes) just to play Point Blank. As a kid, I didn't have much money for hourly rates, so I saved my pocket money to buy *Paket Malam* (the cheapest overnight package, running from 22:00 to 05:00). When the legendary Point Blank player `JinX*|Pro-Amanda` (the first player to reach General rank in Indonesia) went viral back in the day, it motivated me to chase the same rank - and I finally achieved it in late 2019. Even 17 years later, I still occasionally follow Point Blank Indonesia updates. A few months ago, I came across the [original Point Blank source code leaked on GitHub](https://github.com/RakaKuswanto/src_pointblank_blow).

Point Blank brought me this far - I became a programmer because of this game, and it truly changed my life. Back in the day, I used rEdox Packet Editor to manipulate network packets for massive EXP in a single match, along with other hacking experiments. From that moment on, I fell in love with learning how networking works, reverse engineering, etc.

That's why I started this project: purely for educational purposes and to bring back my childhood memories.

Dear Zepetto,

Thank you! And please allow me to keep this project going as an educational tribute.

---

# 2. Repository Structure

| Folder | Description |
| --- | --- |
| `Client/i3/` | Zepetto's **i3Engine** (graphics, scene graph, physics, audio, UI, shaders, Lua scripts, and SDK tools) |
| `Client/Source/` | Point Blank game client (`ClientSource`), `i3Viewer`, `BugTrap`, `Avatar`, `PBConfig` |
| `Common/` | Shared headers and definitions used by both Client and Server |
| `Server/i3Server/` | Server-side i3Engine networking and base libraries |
| `Server/Source/` | Full server stack (`Control`, `Cast`, `Trans`, `SIA`, `Clan`, `Messenger`, `Game`, `Dedication`, `ZLog`, `S2MO`) and SQL Server database scripts (`DataBase/`) |
| `tools/` | Helper scripts for formatting and repository maintenance |

---

# 3. Requirements & Game Assets

OpenPointBlank **does not** distribute proprietary Point Blank game assets or third-party commercial SDKs. To build and run the project locally on Windows, you will need:

- **Visual Studio 2022 or newer** with the **Desktop development with C++** workload (including **MFC** and **ATL** for x86 & x64)
- **Third-party SDKs** (not redistributed in this repository - see [`BUILD.md`](BUILD.md) for exact paths):
  - DirectX SDK (June 2010)
  - NVIDIA PhysX 2.8.1 SDK
  - FMOD Ex 4.x low-level API
- **Microsoft SQL Server** (for the database schemas and stored procedures under `Server/Source/DataBase/`)
- **Point Blank client game assets** (maps, textures, packs, UI resources)

---

# 4. Building the Game (Client & Server)

Full step-by-step instructions are documented in **[`BUILD.md`](BUILD.md)**.

### Quick Build Order (Windows / Visual Studio)
1. **S2MO networking library** - `Server/Source/S2MO/S2MO.sln`
2. **i3Engine** - `Client/i3/Project/I3_DX/I3_DX.sln` (`Distribute | Win32`)
3. **Game Client** - `Client/Source/ClientSource/ClientSource.sln` (`Distribute_Indonesia` or `Distribute_English | Win32`)
4. **Server Stack** - solutions under `Server/Source/` + database initialization scripts in `Server/Source/DataBase/`

---

# 5. Code Style & Formatting

This repository includes consistent formatting and static-analysis configurations:

- [`.editorconfig`](.editorconfig) - UTF-8 with BOM, CRLF line endings, 4-space tabs for C/C++
- [`.clang-format`](.clang-format) & [`.clang-format-ignore`](.clang-format-ignore) - Allman braces, 4-wide tabs, `#include` order preserved
- [`.clang-tidy`](.clang-tidy) - safe `clang-analyzer-*` and `bugprone-*` checks

Before opening a pull request, you can check or format your modified C/C++/HLSL files

---

# 6. Contributing

Contributions are welcome! Please read [`CONTRIBUTING.md`](CONTRIBUTING.md) and our [`CODE_OF_CONDUCT.md`](CODE_OF_CONDUCT.md) before opening an Issue or Pull Request on [GitHub](https://github.com/OpenPointBlank/OpenPointBlank).

## 6.1 Bug fixes
Check the [issue tracker](https://github.com/OpenPointBlank/OpenPointBlank/issues) for open bugs, crash reports, or compatibility issues. Feel free to comment on an issue before working on a fix to avoid duplicate effort.

## 6.2 New features & modernization
Areas where help is especially appreciated:
- Modernizing legacy MSVC / Win32 / DirectX 9 code for newer compilers and Windows versions
- Improving compatibility with newer Point Blank game asset versions
- Fixing client/server protocol, physics, and stability issues

## 6.3 Translation & documentation
The original codebase contains many historical comments written in Korean (preserved in UTF-8). Translating comments, improving build guides, and documenting engine/protocol internals are all very helpful contributions.

---

# 7. License & Disclaimer

This repository is shared under an **Educational & Non-Commercial Notice** - see [`LICENSE`](LICENSE) for full details.

- **Original code & trademarks:** *Point Blank* and the *i3Engine* remain the exclusive intellectual property of **Zepetto Co.** No ownership or commercial license is claimed over Zepetto's code.
- **Third-party libraries:** Bundled libraries (`Boost`, `zlib`, `libpng`, `Lua`, `Ogg Vorbis`, `BugTrap`, etc.) retain their respective original licenses.
- **OpenPointBlank contributions:** Original patches, tooling, scripts, and documentation are provided "AS IS" strictly for **non-commercial educational, research, and historical preservation purposes**.

No copyright infringement is intended; if you are a rights holder with concerns, please contact the repository maintainer.

---

# 8. Support & Donation

OpenPointBlank is a free, open-source passion project. If you enjoy this project, learned something from it, or want to support ongoing development, maintenance, and coffee for late-night debugging sessions, any voluntary support is deeply appreciated!

- **Star this repository** on GitHub to help others discover the project
- **Contribute** code, bug reports, or documentation via Issues & Pull Requests
- **Donations (optional):**
  - [Buy Me a Coffee](https://buymeacoffee.com/yuliusardian)
  - [Saweria (Indonesia)](https://saweria.co/yuliusardian)

*All donations are strictly voluntary and go toward supporting open-source development time and tooling - no in-game items, advantages, or commercial services are sold.*
