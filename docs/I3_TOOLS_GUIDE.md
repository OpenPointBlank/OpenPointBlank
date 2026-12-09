# OpenPointBlank — i3Engine Tools & `.i3*` File Format Guide

This guide documents all authoring, packing, editing, and debugging tools in `Client/i3/Tools/` ([Tools.sln](../Client/i3/Tools/Tools.sln)), their exact purposes, and every `.i3*` (and companion Point Blank) file format they open or produce.

---

## 1. Building & Running the Tools

### Build All Tools

All standalone tools are unified in `Client/i3/Tools/Tools.sln` and target modern Visual Studio (`$(DefaultPlatformToolset)`) with the Windows 10/11 SDK (`Win32` / x86):

```powershell
MSBuild.exe "Client\i3\Tools\Tools.sln" /p:Configuration=Debug /p:Platform=Win32 /v:minimal
```

*(For the Windows Explorer `.i3i` thumbnail shell extension DLL, build `Client\i3\Tools\i3ImageShellExtension\i3ImageShellExtension.sln`.)*

### Where Executables & Runtime DLLs Live

- **`Client/i3/bin/`** — Primary staging folder containing all built tool `.exe` binaries alongside all required runtime DLLs (`i3BaseDx_DEBUG.dll`, `i3GfxDx_DEBUG.dll`, `i3SceneDx_DEBUG.dll`, `i3FrameworkDx_DEBUG.dll`, `i3TDK_DEBUG.dll`, `i3GIC_DEBUG.dll`, `lua_DEBUG.dll`, `fmodex.dll`, `PhysXLoader.dll`, `NxCharacter.dll`, etc.).
- **`Client/i3/Tools/Debug/`** — Visual Studio `Debug|Win32` output directory (also staged with runtime DLLs so tools can be launched directly or debugged via **F5** in Visual Studio).

---

## 2. Quick Lookup: Which Tool Opens Which `.i3*` File Extension?

### `.i3*` Engine Formats

| Extension | Format Name & What It Stores | Where Found in Point Blank | Tool(s) That Open / Edit / Generate It |
| :--- | :--- | :--- | :--- |
| **`.i3Pack`** | i3Engine virtual filesystem archive volume (contains packed `.i3s`, `.i3i`, `.pef`, `.i3UIs`, `.luab`, `.wav`, etc.) | `Pack/*.i3Pack` | **`i3PackTool.exe`** |
| **`.i3PackScript`** | Batch packing script automating `.i3Pack` creation & CRC/encryption rules | Authoring / CI scripts | **`i3PackTool.exe`**, **`LiveManager.exe`** |
| **`.i3i`** | i3Engine native texture/image (supports DXT1/3/5, RGBA32, 16-bit, paletted, mipmaps) | Inside `*.i3Pack` (`Gui/`, `Chara/`, `Weapon/`, `Stage/`) | **`i3ImageMakeAndViewer.exe`**, **`i3ImageViewer.exe`**, **`i3ImageMaker.exe`**, **`i3ImageShellExtension.dll`** (Explorer thumbnails) |
| **`.i3VTex`** | UI Virtual Texture atlas metadata (maps logical UI sprites onto large atlas `.i3i` pages; `Legacy` & `New` formats) | `UI_V10` / `UI_V11` / `UI_V12` / `UI_V15` packs | **`i3UIEditorEx.exe`** |
| **`.i3VTexList`** | Virtual Texture reference list used during UI atlas repacking | UI authoring workspace | **`i3UIEditorEx.exe`** |
| **`.i3UIe`** | Editable UI Scene/Template project file (design-time source for `.i3UIs` and `.i3UILib`) | UI authoring workspace | **`i3UIEditorEx.exe`** |
| **`.i3UIs`** | Compiled runtime UI Scene loaded by Point Blank (`UI_V10`–`UI_V15` screens & popups) | `UI_Re/`, `Scene/UI/` inside `UI_*.i3Pack` | **`i3UIEditorEx.exe`** |
| **`.i3UILib`** / **`.i3UIL`** | Compiled UI Template Library defining reusable control skins (buttons, frames, listviews, checkboxes) | `UI_Re/*.i3UILib` inside `UI_*.i3Pack` | **`i3UIEditorEx.exe`** |
| **`.i3UILibHdr`** | Header index generated alongside `.i3UILib` template libraries | UI authoring workspace | **`i3UIEditorEx.exe`** |
| **`.i3UTx`** / **`.i3RefTex`** / **`.i3Subset`** | UI texture subset and reference descriptors for UI template slicing | UI authoring workspace | **`i3UIEditorEx.exe`** |
| **`.i3Animation`** | 2D UI sprite keyframe animation sequence | `UI_Re/` inside `UI_*.i3Pack` | **`i3UIAnimation.exe`**, **`i3UIEditorEx.exe`** |
| **`.i3s`** | i3Engine 3D Scene Graph (3D meshes, skeletons, materials, collision shapes, weapons, characters, map geometry) | `Chara/`, `Weapon/`, `World/`, `Object/`, `Effect/` | **`i3Viewer2.exe`**, **`I3S_Check.exe`**, **`i3ExternRef.exe`**, **`i3CharaEditor.exe`**, **`i3LevelDesign.exe`**, **`i3ObjectEditor.exe`**, **`i3EffectEditor.exe`** |
| **`.i3a`** | Single 3D skeletal/transform keyframe animation track | `Chara/`, `Weapon/`, `Object/` | **`i3AnimationKey.exe`**, **`AnimOpt.exe`**, **`i3CharaEditor.exe`** |
| **`.i3AnimPack`** | Packed bundle combining many `.i3a` animation tracks into one fast-loading archive | `Chara/*/*.i3AnimPack`, `Weapon/*/*.i3AnimPack` | **`AnimOpt.exe`**, **`i3CharaEditor.exe`** |
| **`.i3Chr`** | Compiled runtime Character definition (links `.i3s` mesh, LODs, bones, `.i3AnimPack`, and AI state tables) | `Chara/*/*.i3Chr` | **`i3CharaEditor.exe`** |
| **`.i3CharaEditor`** / **`.i3CharaXML`** | Design-time character project file (binary or XML) that exports `.i3Chr` | Character authoring workspace | **`i3CharaEditor.exe`**, **`LiveManager.exe`** |
| **`.i3AI`** | Character AI/animation state machine graph | Character authoring workspace | **`i3CharaEditor.exe`** |
| **`.i3Obj`** | Compiled interactive/destructible stage object (breakable glass, helicopters, generators, doors, C4 targets) | `Object/*/*.i3Obj`, `World/*/` | **`i3ObjectEditor.exe`**, **`i3LevelDesign.exe`** |
| **`.i3ObjectEditor`** | Design-time multi-state destructible object project that exports `.i3Obj` | Object authoring workspace | **`i3ObjectEditor.exe`** |
| **`.i3EffProj`** / **`.i3EffXML`** | Particle, decal, & sound effect project file (exports runtime effect `.i3s`) | `Effect/` authoring workspace | **`i3EffectEditor.exe`** |
| **`.i3LevelDesign`** | Stage/map editor master project file | Map authoring workspace | **`i3LevelDesign.exe`**, **`LiveManager.exe`** |
| **`.i3Wrd`** / **`.i3Ins`** / **`.i3Evt`** / **`.i3ResDB`** | Stage world definition (`.i3Wrd`), placed object/spawn instances (`.i3Ins`), level triggers/events (`.i3Evt`), and level resource DB (`.i3ResDB`) | `World/<MapName>/` | **`i3LevelDesign.exe`** |
| **`.i3Game`** | High-level game framework stage/phase flow graph | Framework authoring | **`i3GameEditor.exe`** |
| **`.i3Reg`** / **`.i3RegXML`** / **`.i3RKF`** | Unencrypted binary (`.i3Reg`), XML (`.i3RegXML`), or keyfile (`.i3RKF`) property registry tree | `Config/`, `Script/` | **`PropertyEditor.exe`**, **`NationEditor.exe`**, **`LiveManager.exe`** |
| **`.i3GL`** / **`.i3GL_XML`** | Compiled shader cache library (`Shader.i3GL` / `Shader.cache` containing HLSL + precompiled DX9 shader bytecode & `ISSVersion`) | `Shader/Shader.i3GL` or `Shader.i3Pack` | **`i3ShaderManager.exe`** |
| **`.i3Fnt`** / **`.i3Font`** / **`.i3FontPrj`** | Legacy i3Engine 1.0 (DX8/PSP) bitmap font descriptor (superseded by dynamic TrueType font rendering in i3Engine 2) | Legacy archives | `i3Font` *(archived DX8/i3Engine 1.0 source)* |
| **`.i3OptList`** / **`.i3OptConfig`** | Batch scene/GUI optimization list and optimizer preset configuration | Asset build pipeline | **`i3GuiOpt.exe`** |

### Companion Point Blank File Formats Opened by These Tools

| Extension | What It Stores | Tool(s) That Open / Edit / Generate It |
| :--- | :--- | :--- |
| **`.pef`** | **Property Editor File** — bit-rotated/encrypted `i3RegistrySet` (`Weapon.pef`, `Chara.pef`, `Goods.pef`, `Stage.pef`, `Basic.pef`) | **`PropertyEditor.exe`**, **`NationEditor.exe`**, **`LiveManager.exe`** |
| **`.nlf`** | **Nation List File** — defines multi-country locale columns (`Korea`, `Indonesia`, `Thailand`, `Russia`, `NorthAmerica`, etc.) for `.pef` editing | **`PropertyEditor.exe`**, **`NationEditor.exe`** |
| **`.env`** | Client user environment settings (`EnvSet/*.env` — resolution, UI version, audio, keybinds, stored as `i3RegistrySet`) | **`PropertyEditor.exe`** |
| **`.sif`** | Encrypted server/launcher configuration (`Config/lwsi_En.sif` containing server IP, ports, patch URLs) | **`i3Encrypter.exe`**, **`i3Dump.exe`** |
| **`.rsc`** / **`.rsg`** | Runtime Resource List (`.rsc`, e.g., `Weapon.rsc`, `Chara.rsc`, `Sound.rsc`) & Resource Generator project (`.rsg`) | **`i3RSCGen.exe`** |
| **`.lua`** / **`.luab`** | UI Lua source scripts (`.lua`) and compiled Lua 5.1 bytecode (`.luab`) inside `UI_*_Script.i3Pack` | **`i3LuaCompiler.exe`** (`.lua` → `.luab`), **`i3UIEditorEx.exe`** |
| **`.gui`** / **`.guiproj`** / **`.guinode`** / **`.guitmp`** | Legacy PB v1.0 `i3Gui` UI layout files (predecessor to `.i3UIs`) | **`i3GuiEditor.exe`**, **`i3GuiOpt.exe`** |
| **`.nm`** / **`.pth`** | AI Bot NavMesh (`.nm`, Recast navigation mesh) and AI waypoint path graph (`.pth`) for Challenge / AI Mode | **`i3LevelDesign.exe`** |
| **`.dump`** | Raw or 3-bit-rotate encrypted binary payload / C++ byte-array dump | **`i3Dump.exe`** |

---

## 3. Tool-by-Tool Reference Guide

### A. Archive, Property (`.pef`), Resource & Encryption Tools

#### 1. `i3PackTool.exe` (`Client/i3/Tools/i3PackTool`)
- **Opens / Saves**: `.i3Pack`, `.i3PackScript`
- **Purpose**: Official GUI and script-driven manager for Point Blank's `.i3Pack` virtual filesystem volumes.
- **What You Can Do**:
  - Open any existing `Pack/*.i3Pack` file to inspect its internal directory tree, file offsets, sizes, checksums, and encryption flags.
  - Extract individual files or entire directory trees out of an `.i3Pack` volume.
  - Pack modified folders (`.pef`, `.i3i`, `.i3UIs`, `.i3s`, `.wav`) into a new or updated `.i3Pack`, or run automated `.i3PackScript` batch jobs.

#### 2. `PropertyEditor.exe` (`Client/i3/Tools/PropertyEditor`)
- **Opens / Saves**: `.pef`, `.env`, `.i3Reg`, `.i3RegXML`, `.i3RKF`, `.nlf` (exports `.xml`, `.txt`, `.sql`)
- **Purpose**: The primary data-table editor for Point Blank's `.pef` registry files (`Weapon.pef`, `Chara.pef`, `Stage.pef`, `Goods.pef`, `Quest.pef`, `Basic.pef`) and `EnvSet/*.env` files.
- **What You Can Do**:
  - Set your working `Media`/`Config` folder and load `Nation.nlf` so multi-region columns (`Indonesia`, `Korea`, `NorthAmerica`, etc.) display side-by-side.
  - Browse the hierarchical `i3RegKey` tree on the left and edit typed values (`INT32`, `REAL32`, `STRING`, `VEC3D`, `COLOR`, weapon stats, damage, recoil, stage UIDs) on the right.
  - Save directly back to `.pef` (automatically applying Point Blank's binary registry serialization) or export/import `.i3RegXML`.

#### 3. `NationEditor.exe` (`Client/i3/Tools/NationEditor`)
- **Opens / Saves**: `.nlf`, `.i3RegXML`, `.pef`
- **Purpose**: Manages multi-locale (`Nation.nlf`) columns across `.pef` / `.i3RegXML` files—adding, cloning, comparing, or synchronizing values across regional Point Blank publishers.

#### 4. `i3Encrypter.exe` (`Client/i3/Tools/i3Encrypter`)
- **Opens / Saves**: `.sif` (and any plain-text config/script file)
- **Purpose**: MDI text editor that reads and writes Point Blank's bit-rotated encrypted `.sif` configuration files (such as `Config/lwsi_En.sif`).
- **What You Can Do**:
  - Open `lwsi_En.sif` directly—`i3Encrypter` decrypts it into plain editable INI text in the window.
  - Edit `ServerIp00`, ports, banner URLs, or locale flags, and click **Save** to re-encrypt back to `.sif`.

#### 5. `i3Dump.exe` (`Client/i3/Tools/i3Dump`)
- **Opens / Saves**: Any binary/text file → `.dump` and optional `.cpp` (`unsigned char g_<name>[]`)
- **Purpose**: Drag-and-drop utility that applies i3Engine's 3-bit rotate cipher (`BitRotateEncript(..., 3)`) and/or converts any file (e.g., default shaders, keys, embedded resources) into a C++ `unsigned char` hex array source file.

#### 6. `i3RSCGen.exe` (`Client/i3/Tools/i3RSCGen`)
- **Opens / Saves**: `.rsc`, `.rsg` (scans `.i3s`, `.i3Chr`, `.i3a`, `.i3i`, `.wav`, `.pef`)
- **Purpose**: Builds `.rsc` resource manifest files (`Chara.rsc`, `Weapon.rsc`, `Sound.rsc`, `Effect.rsc`, `Stage.rsc`) that tell Point Blank which assets to preload and how resource paths map to engine types.

#### 7. `LiveManager.exe` (`Client/i3/Tools/LiveManager`)
- **Opens / Saves**: `.pef`, `.nlf`, `.i3Reg`, `.i3RegXML`, `.i3CharaEditor`, `.i3Chr`, `.i3LevelDesign`, `.rsg`, `.sif`, `.i3PackScript`
- **Purpose**: Integrated QA/live-ops dashboard combining weapon/item `.pef` verification, resource cross-checking, SVN revision log inspection, and `.i3Pack` deployment packaging.

---

### B. UI, Font & Lua Script Tools

#### 8. `i3UIEditorEx.exe` (`Client/i3/Tools/i3UIEditorEx`)
- **Opens / Saves**: `.i3UIe`, `.i3UIs`, `.i3UILib`, `.i3UIL`, `.i3UILibHdr`, `.i3VTex`, `.i3VTexList`, `.i3UTx`, `.i3RefTex`, `.i3Subset`, `.i3Animation`, `.i3i`, `.tga`, `.png`, `.lua`, `.luab`, `.xml`
- **Purpose**: Full WYSIWYG editor for Point Blank's `i3UI` interface system (`UFV_1_0`, `UFV_1_1`, `UFV_1_2`, `UFV_1_5`).
- **What You Can Do**:
  - Open and edit UI scenes (`.i3UIe` / `.i3UIs`) and control template libraries (`.i3UILib`), inspect control names (`i3UIListView_Box`, `i3UICheckBox_*`, `i3UIFrameWnd_*`), positions, anchors, fonts, and Lua event bindings.
  - Manage Virtual Texture atlases (`.i3VTex`), slice `.tga`/`.png`/`.i3i` sprites, and preview live UI screens with attached Lua scripts.

#### 9. `i3UIAnimation.exe` (`Client/i3/Tools/i3UIAnimation`)
- **Opens / Saves**: `.i3Animation`, `.i3i`
- **Purpose**: Timeline & keyframe editor for 2D UI sprite animations (`.i3Animation`) used in roulette, gacha, HUD effects, and animated lobby widgets.

#### 10. `i3LuaCompiler.exe` (`Client/i3/Tools/i3LuaCompiler`)
- **Opens / Saves**: `.lua` → `.luab` (CLI tool)
- **Purpose**: Command-line batch compiler that compiles plain-text UI `.lua` scripts into Point Blank's Lua 5.1 bytecode (`.luab`) packed inside `UI_V10_Script.i3Pack` / `UI_V12_Script.i3Pack` / `UI_V15_Script.i3Pack`.
- **CLI Usage**:
  ```powershell
  i3LuaCompiler.exe <options> "<input_glob_e.g._Script\uiLua\*.lua>" luab [exclude_list.txt]
  ```

#### 11. `i3GuiEditor.exe` (`Client/i3/Tools/i3GuiEditor`)
- **Opens / Saves**: `.gui`, `.guiproj`, `.guinode`, `.guitmp`, `.i3i`, `.tga`, `.wav`
- **Purpose**: Legacy visual editor for earliest Point Blank `i3Gui` screens (`.gui`), predating the newer `i3UI` (`.i3UIs`) framework.

#### 12. `i3GuiOpt.exe` (`Client/i3/Tools/i3GuiOpt`)
- **Opens / Saves**: `.i3OptList`, `.i3OptConfig` (processes `.i3s` / `.gui` batches)
- **Purpose**: GUI batch optimizer runner that executes configurable `i3SceneOptimizer` pipelines across lists of scene/GUI assets.

> **Archived Legacy Note (`i3Font` / `i3PSPCompiler`)**: `Client/i3/Tools/i3Font` and `i3PSPCompiler` are archived i3Engine 1.0 (DirectX 8 / PlayStation Portable) utilities that predate i3Engine 2's DirectX 9 TrueType font system and are not built in `Tools.sln`.

---

### C. Texture & Image (`.i3i`) Tools

#### 14. `i3ImageMakeAndViewer.exe` (`Client/i3/Tools/i3ImageMaker&Viewer`)
- **Opens / Saves**: `.i3i` ↔ `.tga`, `.bmp`, `.dds`
- **Purpose**: Combined `.i3i` texture viewer and converter—preview alpha channels, mipmap levels, and pixel formats, or convert standard images (`.tga`, `.bmp`, `.dds`) to and from `.i3i`.

#### 15. `i3ImageViewer.exe` (`Client/i3/Tools/i3ImageViewer`)
- **Opens / Saves**: `.i3i`, `.tga`, `.bmp`, `.dds`
- **Purpose**: Fast standalone `.i3i` texture inspector (zoom, RGB/Alpha channel toggle, mipmap inspection, and export back to `.tga`/`.i3i`).

#### 16. `i3ImageMaker.exe` (`Client/i3/Tools/i3ImageMaker`)
- **Opens / Saves**: `.tga`, `.bmp`, `.dds`, `.png` → `.i3i`
- **Purpose**: Drag-and-drop / batch converter that converts source art textures into compressed DXT or uncompressed `.i3i` files with optional mipmap generation.

#### 17. `i3ImageShellExtension.dll` (`Client/i3/Tools/i3ImageShellExtension`)
- **Opens**: `.i3i` (Windows File Explorer Thumbnail Provider)
- **Purpose**: Windows Shell COM extension (`IThumbnailProvider`) that renders live `.i3i` image thumbnails directly inside Windows File Explorer!
- **Optional Registration (32-bit Shell host)**:
  ```powershell
  regsvr32 "Client\i3\Tools\i3ImageShellExtension\Debug\i3ImageShellExtension.dll"
  ```

---

### D. 3D Scene (`.i3s`), Character, Animation, Map & Effect Editors

#### 18. `i3Viewer2.exe` (`Client/i3/Tools/i3Viewer2`)
- **Opens / Saves**: `.i3s` (also inspects `.dds`, `.hlsl`, exports batch optimization `.csv`)
- **Purpose**: Primary 3D `.i3s` Scene Graph viewer, tree inspector, and optimizer.
- **What You Can Do**:
  - Open any weapon, character, world mesh, or skybox `.i3s` file in 3D, orbit the camera, toggle wireframe/colliders/bones/lighting, inspect every node (`i3Node`, `i3AttrSet`, `i3Geometry`, `i3Transform`, `i3PhysixShapeSet`), and run render-attribute optimizations.

#### 19. `I3S_Check.exe` (`Client/i3/Tools/I3S_Check`)
- **Opens**: `.i3s`
- **Purpose**: Validation and QA auditing tool that scans `.i3s` files for broken textures, invalid geometry/normals, missing PhysX collision shapes, or unoptimized render attributes.

#### 20. `i3ExternRef.exe` (`Client/i3/Tools/i3ExternRef`)
- **Opens / Saves**: `.i3s` (drag-and-drop)
- **Purpose**: Extracts embedded textures/sub-resources inside `.i3s` files into shared external file references (so multiple weapons/maps share a single `.i3i` on disk instead of duplicating it in RAM/VRAM).

#### 21. `i3CharaEditor.exe` (`Client/i3/Tools/i3CharaEditor`)
- **Opens / Saves**: `.i3CharaEditor`, `.i3CharaXML`, `.i3Chr`, `.i3s`, `.i3a`, `.i3AnimPack`, `.i3AI`, `.dds`
- **Purpose**: Complete character & weapon rig assembly studio.
- **What You Can Do**:
  - Combine 1PV/3PV `.i3s` LOD meshes, bind `.i3a` / `.i3AnimPack` animations, configure upper/lower body AI state machines (`.i3AI`, `Idle`, `Run`, `Fire`, `Reload`, `Hit`), set hitboxes/PhysX ragdolls, and export runtime `.i3Chr` files.

#### 22. `i3AnimationKey.exe` (`Client/i3/Tools/i3AnimationKey`)
- **Opens / Saves**: `.i3a`
- **Purpose**: Inspects and edits individual bone transform channels, keyframe timings, and scale/translation tracks inside `.i3a` animation files.

#### 23. `AnimOpt.exe` (`Client/i3/Tools/AnimOpt`)
- **Opens / Saves**: `.i3a` ↔ `.i3AnimPack`
- **Purpose**: Animation compressor and `.i3AnimPack` builder/editor—packs dozens of `.i3a` files into `.i3AnimPack` archives, optimizes redundant keyframes, and inspects/extracts tracks inside existing `.i3AnimPack` files.

#### 24. `i3LevelDesign.exe` (`Client/i3/Tools/i3LevelDesign`)
- **Opens / Saves**: `.i3LevelDesign`, `.i3Wrd`, `.i3Ins`, `.i3Evt`, `.i3ResDB`, `.i3s`, `.i3Obj`, `.i3Chr`, `.i3a`, `.i3i`, `.nm`, `.pth`, `.pef`, `.xml`
- **Purpose**: Point Blank's full 3D Map / Stage Editor.
- **What You Can Do**:
  - Load stage world geometry (`.i3s` / `.i3Wrd`), place red/blue team respawn points, bomb sites (A/B), destructible mission objects (`.i3Obj`), weapon boxes, triggers/events (`.i3Evt`), world sections/portals, map sector callout tables, and bake Recast AI **NavMeshes (`.nm`)** & paths (`.pth`) for AI/Bot Mode!

#### 25. `i3ObjectEditor.exe` (`Client/i3/Tools/i3ObjectEditor`)
- **Opens / Saves**: `.i3ObjectEditor` → `.i3Obj` (imports `.i3s`, `.i3a`, `.wav`)
- **Purpose**: Builds multi-state interactive/destructible stage objects (`.i3Obj`)—defining undamaged → damaged → destroyed mesh states, HP thresholds, explosion particle effects, and sound triggers (e.g., Breakdown generators, Helispot helicopters, Black Panther tanks, breakable windows).

#### 26. `i3EffectEditor.exe` (`Client/i3/Tools/i3EffectEditor`)
- **Opens / Saves**: `.i3EffProj`, `.i3EffXML` → `.i3s` (imports `.i3i`, `.tga`, `.wav`)
- **Purpose**: Real-time particle & VFX editor for muzzle flashes, bullet impacts, blood/sparks, smoke grenades, C4 explosions, and hit decals, exporting directly to runtime effect `.i3s` files.

#### 27. `i3GameEditor.exe` (`Client/i3/Tools/i3GameEditor`)
- **Opens / Saves**: `.i3Game`, `.rsc`
- **Purpose**: Node/stage flow editor for `i3Framework` game stage transitions and resource group bindings (`.i3Game`).

#### 28. `ToolAM.lib` (`Client/i3/Tools/ToolAutomation`) & `i3Export2` (`Client/i3/Tools/i3Export2`)
- **`ToolAM.lib`**: Static automation helper library linked by `i3CharaEditor` for batch `.i3s` / character processing.
- **`i3Export2`**: Autodesk 3ds Max (2010–2013) exporter plugin (`.dle`) that exports `.max` artist scenes into `.i3s` meshes and `.i3a` animations (excluded from default `Tools.sln` builds unless the proprietary 3ds Max SDK is installed).

---

### E. Shader, Visual Debugging & Server Log Tools

#### 29. `i3ShaderManager.exe` (`Client/i3/Tools/i3ShaderManager`)
- **Opens / Saves**: `.i3GL`, `.i3GL_XML` (compiles `.hlsl`)
- **Purpose**: Opens, inspects, recompiles, and exports i3Engine's precompiled shader cache (`Shader.i3GL` / `Shader.cache`), allowing inspection of shader permutations and `ISSVersion` caches.

#### 30. `i3VLogger.exe` (`Client/i3/Tools/i3VLogger`)
- **Opens**: Live UDP network stream from i3Engine (`SO_RCVBUF` visual debug receiver)
- **Purpose**: Live 3D visual debugger that receives and renders real-time raycasts, collision boxes, and AI debug vectors streamed over UDP from a debug client/dedi instance.

#### 31. `LogViewer.exe` (`Client/i3/Tools/LogViewer`)
- **Opens**: Point Blank Server log directories (`*.txt` / `*.log` from `Auth`, `Trans`, `Control`, `Clan`, `Messenger`, `Game`, `Dedi`)
- **Purpose**: Filters and extracts server & Dedi anti-cheat logs across date/hour windows for server incident and match debugging.

---

## 4. Common Modding & Asset Workflows

1. **Editing Weapon / Stage / Shop Stats (`.pef`)**:
   - Open `Pack/Script.i3Pack` with **`i3PackTool.exe`** and extract `Weapon.pef`, `Stage.pef`, `Goods.pef`, and `Nation.nlf`.
   - Open `Weapon.pef` (with `Nation.nlf`) in **`PropertyEditor.exe`**, edit stats, and save.
   - Repack into `Script.i3Pack` using **`i3PackTool.exe`**.
2. **Editing Server IP / Launcher Config (`lwsi_En.sif`)**:
   - Open `Config/lwsi_En.sif` in **`i3Encrypter.exe`**, edit `ServerIp00` / ports in plain text, and save.
3. **Customizing Textures / Skins (`.i3i`)**:
   - Unpack the target `.i3Pack` in **`i3PackTool.exe`**.
   - Open the `.i3i` file in **`i3ImageMakeAndViewer.exe`**, export to `.tga` / `.dds`, edit in Photoshop/GIMP, convert back to `.i3i`, and repack.
4. **Inspecting or Editing 3D Models (`.i3s`) & UI Screens (`.i3UIs` / `.luab`)**:
   - Preview any 3D `.i3s` weapon/character/map mesh in **`i3Viewer2.exe`**.
   - Inspect or modify UI layouts (`.i3UIs` / `.i3UILib` / `.i3VTex`) in **`i3UIEditorEx.exe`**, compile modified `.lua` scripts to `.luab` with **`i3LuaCompiler.exe`**, and repack with **`i3PackTool.exe`**.

> **Note**: Client-specific packaging & resource sync utilities (`PBConfig`, `RscTool`, `BuildTool`) live separately under `Client/Source/ClientSource/`.
