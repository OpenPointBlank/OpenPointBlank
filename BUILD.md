# Building the client on Windows

Target: **Visual Studio 2022 or newer**, x86 (Win32). Projects now use
`$(DefaultPlatformToolset)` and the latest installed Windows 10/11 SDK, so you
no longer need the old v140 / v140_xp toolset.

Install the VS workload **Desktop development with C++** and tick these
individual components: **C++ MFC for latest build tools (x86 & x64)** and
**C++ ATL for latest build tools (x86 & x64)**. The client uses MFC.

## 1. Third-party SDKs you must add yourself

These are proprietary and are not in this repository. Nothing below can be
generated from the source.

| What | Put it here | Notes |
|---|---|---|
| DirectX SDK (June 2010), `Lib\x86\*.lib` (`d3d9`, `d3dx9`, `dxerr`, `dinput8`, ...) | `Client/i3/DirectX9/Lib/X86/` | Headers are already in `Client/i3/DirectX9/Include`. |
| NVIDIA PhysX **2.8.1** SDK | `Client/i3/PhysX/` | Needs `SDKs/`, `common/` and `Tools/NxuStream2/` underneath. The engine (`i3Scene`) depends on it, and it can't be stubbed out. |
| FMOD Ex 4.x low-level API, `fmodex_vc.lib` | `Client/i3/FMOD/api/lib/` | Headers are already in `Client/i3/FMOD/api/inc`. |
| BugTrap `BugTrap.lib` (+ `BugTrap.dll` at runtime) | `Client/Source/ClientSource/lib/` | Build it from `Client/Source/BugTrap/source/BugTrap.vs2015.sln` (Release, Win32). |

## 2. Already handled in this repo

* **Themida, LeucoShell** – stub headers in `Client/Source/Themida` and
  `Client/Source/LeucoShell`. All macros are no-ops. The real SDKs can be dropped over them.
* **Twitch SDK** – `Source/TwitchTV/twitchsdk_stub.cpp` replaces the missing
  `twitchsdk_32_*.lib`. Every call returns `TTV_EC_NOT_INITIALIZED`, so Twitch features are inert.
* **CaseRun test automation** – the `TestAutomation/*.cpp` files are excluded
  from the build, and `CaseRunModule.lib` is no longer linked.
* **nProtect, XignCode, XTrap, HackShield, Arxan, LeucoShell** – all disabled by default.
  Do not use the `*_Arxan` or `*_LeucoShell` configurations or add those defines.
* Output folders the post-build steps copy into (`Client/i3/bin`,
  `Client/i3/lib/DirectX/*`, `Common/Library/{bin,lib}`) exist.
* The hard-coded `D:\pb15\...` include path was removed.

## 3. Build order

Always **Win32 / x86**.

1. **S2MO** (networking library): open `Server/Source/S2MO/S2MO.sln`.
   Build `Debug` and `Release`. This produces `S2MOd_32bit.lib` and
   `S2MO_32bit.lib` in `Common/Library/lib/`.
2. **i3 engine**: open `Client/i3/Project/I3_DX/I3_DX.sln`.
   Build **Distribute** (this is what the client's `Distribute_*` configurations link against).
   Build **Debug** too if you want a `Debug_*` client build.
   The `.lib` files land in `Client/i3/lib/DirectX/DistributeDLL` (or `DebugDLL`)
   and the `.dll` files in `Client/i3/bin`.
3. **Client**: open `Client/Source/ClientSource/ClientSource.sln`.
   Select **`Distribute_English | Win32`** (or any `Distribute_<locale>`) and build.
   The other locales only differ by `LOCALE_*` defines.

   Avoid `Release_*` configurations. They have no engine library path set in the
   project file, and the original authors don't appear to have used them.

## 4. If it still fails

I could not run MSVC on the machine that made these changes, so the changes were
checked by reading the code only. A 2015-era codebase built with a current compiler
may produce errors that can't be predicted from here. Typical ones:

* `C4996` / deprecated CRT functions: add `_CRT_SECURE_NO_WARNINGS` to the project.
* `/permissive-` strictness errors: set **Conformance mode = No** in C/C++ → Language.
* `error C2065`/`C3861` on old headers: send the first error in the Output window.
