# Point Blank & OpenPointBlank Versioning Reference

Point Blank uses **several independent version numbers** across the game protocol, UI framework, rendering engine, and retail asset files. Community terms like *"v1.5"*, *"UI 2.0"*, *"V3"*, or binary header values like *"v35"* and *"v38"* refer to **different layers** of the stack and are easily confused.

This document maps every legacy version identifier found in the Point Blank codebase to its exact source location, binary format, and historical release era — and defines **OpenPointBlank's own [SemVer 2.0.0](https://semver.org/) release policy** (see [Section 8](#8-openpointblank-release-versioning-policy-semver-200)).

---

## 1. Quick Disambiguation: The Five Version Layers

| Layer | Examples in This Repo | Source of Truth | What It Actually Controls |
| :--- | :--- | :--- | :--- |
| **Game & Protocol Version** | `3.15.1603.10` (`VER_GAME = 3`, `VER_SC_PROTOCOL = 15`) | `Common/CommonSource/BuildVerInfo.h`, `CommonDef.h` | Client–Server and Server–Server packet compatibility & build date |
| **Server/Client Era Tag** | `PB_VER_V10`, `PB_VER_V15`, `PB_VER_V3` | `Common/CommonSource/CommonDef.h` (`enum PB_VER`) | Server-side gameplay/equipment rule branching between V1.0 and V1.5 clients |
| **UI Framework Version** | `UFV_1_0`, `UFV_1_1`, `UFV_1_2`, `UFV_1_5` | `Client/Source/ClientSource/Source/EnvSet.h` | Runtime lobby/menu/HUD layout and UI asset pack subfolder (`UI_V10`–`UI_V15`) |
| **i3Engine Shader Cache Version** | `g_ISSVersion = 38` (engine) vs `35` (retail `DefaultSHGL`) | `Client/i3/src/i3Gfx/i3ShaderCache.cpp`, `i3Shader.cpp` | Internal DX9 shader bytecode cache (`SHC2` / `SHD1`) invalidation — **not** a game or UI version |
| **File / Integrity Formats** | `UserFileList.dat` `VER_4`, `GAME_KEY_VERSION_CUR = 1112121` | `FileList/FileList.h`, `Source/EnvSet.h` | Binary layout of patcher integrity lists and saved user keymaps |

---

## 2. Historical Point Blank UI Eras vs. This Codebase

Public timelines (especially in Indonesia) describe Point Blank by visual UI eras, while Zepetto's internal source code uses different version numbers for the same eras:

| Public / Community Era | Approx. Timeline (ID) | Publisher(s) | Key Visual & UX Traits | Status in OpenPointBlank | Internal Code / Asset Mapping |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Prototype UI** | 2007–2008 (KR beta only) | Zepetto | Industrial framing, compact character box, early `i3Gui` layout | **Dead / Uncompiled** (leftover files excluded from `Source.vcxproj`) | `Client/Source/ClientSource/Source/StageGui/` (22 `.cpp`, 21 `.h`) |
| **UI 1.0 (Classic)** | 2009–2016 | Gemscool, Garena | Dark grey metallic panels, compact room list, classic yellow highlights | **Compiled & Active** | `UFV_1_0` / `UFV_1_2` (`UI_V10/` — 28 `.cpp`, 30 `.h`, `UIMainFrame_V10`, packs `UI_V10` / `UI_V12`) |
| **UI 1.1 (Late Classic)** | ~2013–2016 (regional) | Regional publishers (PH, BR, NA, TH, VN, JP, etc.) | Transitional classic layout bridging V1.0 and V1.5 | **Compiled & Active** | `UFV_1_1` (`UI_V11/` — 52 `.cpp`, 54 `.h`, `UIMainFrame_V11`, pack `UI_V11`) |
| **UI 2.0 (Evolution)** *(internally "V1.5")* | 2017–2023 (ID); 2015–2016 (KR) | Garena, Zepetto | Translucent blue/cyan panels, larger character stage, illustrated portraits, modernized HUD | **Compiled & Active (Default for KR/ID/TR/TW/SG)** | `UFV_1_5` (`UI/` — 352 `.cpp`, 365 `.h` + `UI_V15/` — 1 `.cpp`, 1 `.h`, `UIMainFrame_V15`, pack `UI_V15`, `CEnvSet::IsV2Version()`) |
| **Modern UI (DX11)** | 2024–Present | Zepetto | Visual map thumbnails, cleaner settings tabs, Battle Pass & ranked queue UI, DirectX 11 renderer | **Not Present** (this codebase is DirectX 9, March 2016 snapshot) | N/A |

### Why *"UI 2.0 (Evolution)"* Is Called *"V1.5"* in the Source Code

Zepetto originally designed the revamped interface as **UI Framework 1.5** (`UFV_1_5`) and later marketed it publicly as **Point Blank Evolution / UI 2.0**. You can see this naming transition directly in `Client/Source/ClientSource/Source/EnvSet.h`:

```cpp
UI_FRAMEWORK_VERSION GetUIVersion(void) const { return m_nUIVersion; }
inline bool IsV2Version(void) { return (m_nUIVersion == UFV_1_5); }
inline bool IsBaseOnUIVersion_1_0(void) { return (m_nUIVersion == UFV_1_0 || m_nUIVersion == UFV_1_2); }
```

In short:
- **`UFV_1_5`** (code) == **`PB_VER_V15`** (server enum) == **`IsV2Version()`** (helper) == **"UI 2.0 / Evolution"** (public marketing) == **"v1.5 / V3"** (private-server community).

---

## 3. Game & Network Protocol Versioning

### 3.1 Build Version Macros (`Common/CommonSource/BuildVerInfo.h`)

```cpp
#define VER_GAME 3
#define VER_SC_PROTOCOL 15

// Automatically set by the build system:
#define VER_DATE 1603
#define VER_COUNT 10
#define BUILD_COUNT 160304010
```

At runtime, `PointBlank.exe` prints this to `BC.log` as:

```text
Version Log( GAME VER : 3.15.1603.10 )
```

Breakdown of each component:

| Field | Value | Meaning |
| :--- | :--- | :--- |
| `VER_GAME` | `3` | Major game generation (**V3** branch). Checked during client–server and server–server handshakes. |
| `VER_SC_PROTOCOL` | `15` | Client–Server packet protocol revision (`SC_VERSION::_ui16VerSC`). |
| `VER_SS_PROTOCOL` | `3` | Server–Server internal packet protocol revision (`CommonDef.h`, `SS_VERSION::_ui16VerSS`). |
| `VER_DATE` | `1603` | `YYMM` snapshot date — **March 2016**. |
| `VER_COUNT` | `10` | Incremental build number within that month. |
| `BUILD_COUNT` | `160304010` | Full `YYMMDD` + sequence identifier (**2016-03-04**, build `010`). |

### 3.2 Handshake Structs & Server Era Enum (`Common/CommonSource/CommonDef.h`)

Client–Server and Server–Server version checks compare exact `(VER_GAME, VER_SC_PROTOCOL)` and `(VER_GAME, VER_SS_PROTOCOL)` pairs:

```cpp
struct SC_VERSION // Server <-> Client
{
    UINT8  _ui8VerGame = VER_GAME;        // 3
    UINT16 _ui16VerSC  = VER_SC_PROTOCOL; // 15
};

struct SS_VERSION // Server <-> Server
{
    UINT8  _ui8VerGame = VER_GAME;        // 3
    UINT16 _ui16VerSS  = VER_SS_PROTOCOL; // 3
};
```

In addition, `CommonDef.h` defines `enum PB_VER` used across Client, `Trans`, `Dedi`, and `Game` servers to distinguish V1.0 and V1.5 rulesets within the V3 codebase:

```cpp
enum PB_VER
{
    // Used by Client, Trans, Dedi, and Game servers
    PB_VER_V10 = 0, // V3 - v1.0
    PB_VER_V15,     // V3 - v1.5

    // Used by Game server only
    PB_VER_V3,      // Internal server tag (uses client version)
    PB_VER_PASS,    // Unused (legacy V2 tag; bypasses equipment checks)

    PB_VER_COUNT
};
```

---

## 4. UI Framework & HUD Versioning

All three active UI frameworks are compiled into the **same `PointBlank.exe` binary** and switched at runtime in `Client/Source/ClientSource/Source/UI/UIFramework.cpp`:

```cpp
if (g_pEnvSet->m_nUIVersion == UFV_1_5)
    m_pMainfram = UIMainFrame_V15::new_object();
else if (g_pEnvSet->m_nUIVersion == UFV_1_1)
    m_pMainfram = UIMainFrame_V11::new_object();
if (g_pEnvSet->IsBaseOnUIVersion_1_0())
    m_pMainfram = UIMainFrame_V10::new_object();
```

### 4.1 Enum Values & Asset Pack Folders

Defined in `Client/Source/ClientSource/Source/EnvSet.h`, `UI/UIHudDefine.h`, and mapped to pack subdirectories in `GameFramework.cpp`:

| Enum (`UI_FRAMEWORK_VERSION`) | Int Value | Main Frame Class | UI Pack Folder (`i3UIFilePathMgr`) | Default HUD Style (`HUD::HUD_STYLE`) | Notes |
| :--- | :---: | :--- | :--- | :--- | :--- |
| `UFV_NON` | `-1` | *(auto-resolved by locale)* | — | — | Triggers locale-based default selection in `CEnvSet::SetUIVersion()` |
| `UFV_1_5` | `0` | `UIMainFrame_V15` | `UI_V15` | `HUD::HS_1_5` | UI 2.0 / Evolution (`IsV2Version() == true`) |
| `UFV_1_1` | `1` | `UIMainFrame_V11` | `UI_V11` | `HUD::HS_1_0` | Late Classic UI |
| `UFV_1_0` | `2` | `UIMainFrame_V10` | `UI_V10` | `HUD::HS_1_0` | Original Classic UI (`IsBaseOnUIVersion_1_0() == true`) |
| `UFV_1_2` | `3` | `UIMainFrame_V10` | `UI_V12` | `HUD::HS_1_0` | Classic UI variant used for Russia (`IsBaseOnUIVersion_1_0() == true`) |

### 4.2 Regional Defaults & Runtime Selection

1. **Compile-time locale default** (`Client/Source/ClientSource/Source/GlobalVariables.cpp`):
   - **`UFV_1_5`**: `LOCALE_KOREA`, `LOCALE_INDONESIA`, `LOCALE_THAILAND`, `LOCALE_TURKEY`, `LOCALE_ITALY`, `LOCALE_ENGLISH`, `LOCALE_MIDDLE_EAST`, `LOCALE_TAIWAN`, `LOCALE_SINGMAL`, `LOCALE_VIETNAM`, `LOCALE_JAPAN`, `DEV`.
   - **`UFV_1_1`**: `LOCALE_BRAZIL`, `LOCALE_LATIN_AMERICA`, `LOCALE_NORTHAMERICA`, `LOCALE_PHILIPPINES`.
   - **`UFV_1_2`**: `LOCALE_RUSSIA`.
2. **Runtime `EnvSet.env` loading** (`Client/Source/ClientSource/Source/EnvSet.cpp`):
   - `LOCALE_PHILIPPINES`, `LOCALE_BRAZIL`, `LOCALE_NORTHAMERICA`, and `LOCALE_LATIN_AMERICA` force `SetUIVersion(UFV_1_1)`.
   - `LOCALE_RUSSIA` forces `SetUIVersion(UFV_1_2)`.
   - Other locales read the `"UI_Version"` key from `EnvSet.env` (note: only values `> 0` override the default; otherwise the locale default applies).
3. **Fallback table in `CEnvSet::SetUIVersion()`** (`EnvSet.h`):
   - When called with `UFV_NON`, maps `RESOURCE_LANGUAGE_*` to `UFV_1_5`, `UFV_1_1`, or `UFV_1_2`.

> **Asset requirement:** Switching `m_nUIVersion` at runtime only works if the corresponding UI pack directory (`UI_V10`, `UI_V11`, `UI_V12`, or `UI_V15`) is present in the client's `.i3Pack` files.

### 4.3 Legacy `StageGui/` (2007–2008 Prototype UI)

`Client/Source/ClientSource/Source/StageGui/` contains 22 `.cpp` and 21 `.h` files from the original `i3Gui`-based prototype interface (Phase Lobby, Phase ReadyRoom, Phase Shop, etc.). None of these files are included in `Source.vcxproj`, and the legacy loader call in `UIFramework::OnQueryLoad()` (`m_gui_operator.LoadOldGUI()`) is commented out.

---

## 5. i3Engine Shader Cache Version (`ISSVersion`: e.g., `v35` vs `v38`)

`v35` and `v38` are **not** Point Blank game versions or UI versions — they are **internal i3Engine DirectX 9 shader cache revision numbers** (`ISSVersion` = *i3Engine Shader System Version*).

### 5.1 Where the Numbers Come From

1. **Engine Source (`Client/i3/src/i3Gfx/i3ShaderCache.cpp`)**:
   ```cpp
   // Original upstream baseline value:
   static UINT32 g_ISSVersion = 38; // Engine shader version (not Cache.i3GL container version)
   ```
2. **Binary Cache Container (`SHC2`) in `Shader/DefaultSHGL` and `Shader/Cache.i3GL`**:
   ```cpp
   struct I3_SHADER_CACHE_INFO
   {
       UINT8  m_ID[4]      = {'S', 'H', 'C', '2'};
       UINT32 m_Count      = 0;
       UINT32 m_ISSVersion = 0; // e.g., 35 in older shipped retail asset packs
       UINT32 pad[31]      = {0};
   };
   ```
3. **Per-Shader Entry (`SHD1`) in `Client/i3/src/i3Gfx/i3Shader.cpp`**:
   ```cpp
   struct ALIGN4 SHADER
   {
       UINT8  m_ID[4] = {'S', 'H', 'D', '1'};
       UINT64 m_Code  = 0;
       UINT32 m_Style = 0;
       UINT32 m_DataSize[I3G_SHADER_TYPE_MAX]     = {0}; // Precompiled DX9 VS/PS bytecode sizes
       UINT16 m_VersionTable[I3G_SHADER_TYPE_MAX] = {0};
       UINT32 m_ISSVersion = 0; // Individual shader's ISSVersion (e.g., 35)
       UINT16 m_Version[2] = {0};
       UINT32 pad[3]       = {0};
   };
   ```

### 5.2 Why Mismatched `ISSVersion` Crashes Without `HLSL.i3Pack`

When `PBConfig.exe` or `PointBlank.exe` instantiates a shader (`i3ShaderCache::Instanciate()` / `i3ShaderCache::LoadShader()`):

```cpp
if (pShader->getISSVersion() < GetRequestedISSVersion())
{
    pShader->Rebuild();
    m_bModified = true;
}
```

- In Zepetto's internal dev environment, raw HLSL templates exist (e.g., `Pack/HLSL.i3Pack` or loose `.hlsl` files), so `i3Shader::Rebuild()` recompiles the shader bytecode on the fly and updates `Cache.i3GL` to the new `g_ISSVersion`.
- In **shipped retail client asset packs** (whose `DefaultSHGL` / `Cache.i3GL` were precompiled with an earlier engine build such as `ISSVersion = 35`), raw HLSL source files are usually **stripped**.
- Original `i3Shader::Rebuild()` (`Client/i3/src/i3Gfx/i3Shader.cpp`) clears `m_State = 0` and releases `m_pCtx` **before** attempting to compile from HLSL. If HLSL sources are absent, recompilation fails and wipes the previously loaded, valid DX9 bytecode (`m_pData[]`), leading to a null-pointer crash (`0xC0000005`) in `i3GfxDx_DISTRIBUTE.dll` (`SelectShader` / `_syncShader`).

> **Backward-Compatibility Takeaway:** To support asset packs from multiple eras (`ISSVersion 35`, `38`, etc.) without breaking dev-mode shader rebuilding, keep `g_ISSVersion = 38` as the target version, and only replace a cached shader when `Rebuild()` succeeds — falling back to its precompiled `m_pData[]` bytecode when HLSL source files are unavailable.

---

## 6. Auxiliary Format Versions

### 6.1 `UserFileList.dat` Format (`Client/Source/ClientSource/FileList/FileList.h`)

Used by the launcher and by `CCoreFileChecker::CoreFilesCheck()` (when `CHECK_CORE_FILE_MD5` is enabled, e.g., `Distribute_Indonesia`):

```cpp
enum VERSION
{
    UNKNOWN_VER = 0,
    VER_1 = 1,
    VER_2 = 2,
    VER_3 = 3, // Added start-button check flags
    VER_4 = 4, // Added manual check-button flags (current)
    LAST_VER = VER_4,
};
```

- Stored as a 4-byte little-endian `INT32` (`4`) followed by ASCII `*Header` / `*FileInfo` text records, encrypted in-place with `BitRotateEncript(buf, len, 4)` (`FileSyncBase/CommonModule.cpp`).
- On login, the client also hashes `.\UserFileList.dat` (32-char lowercase MD5) and transmits it to the server (`GameEventHandler.cpp`).
- See [`tools/generate_userfilelist.ps1`](../tools/generate_userfilelist.ps1) for a standalone generator/verifier compatible with `VER_4`.

### 6.2 Keymap Configuration Version (`Client/Source/ClientSource/Source/EnvSet.h`)

```cpp
//#define GAME_KEY_VERSION_20080417_1  804172
//#define GAME_KEY_VERSION_20080901_1  809011
#define GAME_KEY_VERSION_20111212_1   1112121
#define GAME_KEY_VERSION_CUR          GAME_KEY_VERSION_20111212_1
```

Encoded as `YYMMDD` + single-digit daily revision (`2011-12-12`, rev `1`).

---

## 7. Multi-Version Compatibility Checklist

When pairing OpenPointBlank binaries with a different Point Blank asset pack or server build, check each layer independently:

1. **Protocol (`SC_VERSION` / `SS_VERSION`)**: Client and Server must share `VER_GAME` and `VER_SC_PROTOCOL` (`3.15` in baseline), and Server services must share `VER_SS_PROTOCOL` (`3`).
2. **UI Framework & Packs**: `m_nUIVersion` (`UFV_1_0` / `UFV_1_1` / `UFV_1_2` / `UFV_1_5`) must match the `UI_V*` directory inside the client's `.i3Pack` files.
3. **Shader Cache (`ISSVersion`)**: Check the `SHC2` / `SHD1` `m_ISSVersion` in `Shader/DefaultSHGL` and `Shader/Cache.i3GL` against `g_ISSVersion` (`38`), and verify whether `Pack/HLSL.i3Pack` is present.
4. **Core Integrity Check (`UserFileList.dat`)**: In locales with `CHECK_CORE_FILE_MD5`, `UserFileList.dat` must be `VER_4`, include every file listed in `CoreFileChecker.cpp` (`CheckingFileNames[]`), and its MD5 must match the server's allowed Client MD5 key.
5. **Runtime Dependencies**: DirectX 9 (June 2010, `d3dx9_43.dll`), MSVC x86 Redistributable, FMOD Ex (`fmodex.dll`), and PhysX 2.8.4 runtime DLLs (`PhysXCore.dll`, `PhysXLoader.dll`, `PhysXCooking.dll`, `PhysXDevice.dll`, `NxCharacter.dll`, `cudart32_30_9.dll`).

---

## 8. OpenPointBlank Release Versioning Policy (SemVer 2.0.0)

OpenPointBlank releases, Git tags, and packaged artifacts follow **[Semantic Versioning 2.0.0](https://semver.org/)** (`vMAJOR.MINOR.PATCH[-prerelease]`), **completely decoupled** from Zepetto's internal protocol and engine version numbers.

Zepetto's legacy constants (`VER_GAME = 3`, `VER_SC_PROTOCOL = 15`, `UFV_*`, `g_ISSVersion = 38`) are treated purely as **compatibility targets**, not as OpenPointBlank's release version. This allows a single OpenPointBlank release to support multiple Point Blank asset eras cleanly.

### 8.1 Version Increment Rules

| Version | Meaning | OpenPointBlank Examples |
| :--- | :--- | :--- |
| **`v0.1.0`** | Clean, buildable, runnable **Original Baseline** | Initial verified baseline (PB `3.15` protocol, modern MSVC/CI, UAC `asInvoker`, `PBDedis.exe`, `UserFileList.dat` generator, backward-compatible shader fallback). |
| **`v0.x.Y` (`PATCH`)** | Backward-compatible bug fixes, crash fixes, build/packaging/CI fixes | `v0.1.1` (engine crash fix, packaging script fix, docs/tooling fix). |
| **`v0.X.0` (`MINOR`)** | Backward-compatible new features, gameplay fixes, or **added support for newer/older Point Blank asset eras or platforms** | `v0.2.0` (custom runtime & gameplay fixes)<br>`v0.3.0` (added Zepetto 2026 asset compatibility alongside 2016 assets)<br>`v0.4.0` (cross-platform / Linux exploration). |
| **`vX.Y.Z-alpha.N` / `-rc.N`** | Pre-releases for experimental branches or release candidates | `v0.3.0-alpha.1`, `v0.3.0-rc.1`. |
| **`v1.0.0` (`MAJOR`)** | First stable public release with a frozen compatibility contract | Verified full client + server stack, documented DB migrations, stable tooling. |
| **`v2.0.0+` (`MAJOR`)** | Breaking changes to OpenPointBlank's own protocol, DB schema (without automatic migration), config format, or dropped legacy support | e.g., dropping Win32 / DX9 support in favor of x64 / DX11. |

### 8.2 Keeping SemVer and Legacy Versions Clear in Code & Releases

1. **Leave `Common/CommonSource/BuildVerInfo.h` untouched** unless intentionally changing the Client–Server wire protocol (`VER_GAME` / `VER_SC_PROTOCOL`).
2. **Track OpenPointBlank's SemVer separately** (e.g., via a dedicated `Common/CommonSource/OpenPBVersion.h` defining `OPENPB_VERSION_MAJOR`, `OPENPB_VERSION_MINOR`, `OPENPB_VERSION_PATCH`, `OPENPB_VERSION_STRING`), and log both at startup:
   ```text
   OpenPointBlank : v0.1.0
   Engine / Proto : PB 3.15 (SC=15, SS=3, ISS=38)
   ```
3. **Tag & Artifact Naming**:
   - Git tags: `v0.1.0`, `v0.1.1`, `v0.2.0`, etc. (optionally keep a permanent `baseline/pb-3.15` branch anchored at `v0.1.0` for easy diffing against the original baseline).
   - Release archives: `OpenPointBlank-v0.1.0-client-Indonesia-win32.zip`, `OpenPointBlank-v0.1.0-server-win64.zip`.
4. **Compatibility Matrix in Every GitHub Release**:
   Each release notes entry should list its supported targets explicitly:
   - **Protocol**: e.g., `PB 3.15 (SC=15 / SS=3)`
   - **Supported UI Packs**: e.g., `UI_V10`, `UI_V11`, `UI_V12`, `UI_V15`
   - **Supported Shader Caches**: e.g., `ISS v35`, `ISS v38`
   - **Platform**: e.g., Windows (`Win32` client, `x64` server)

