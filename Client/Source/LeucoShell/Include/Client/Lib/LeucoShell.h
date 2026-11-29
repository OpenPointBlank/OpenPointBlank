// Placeholder for the LeucoShell client library header.
// LeucoShell is a proprietary protection component that is not part of this
// repository. All code that uses it is guarded by USE_LEUCO_SHELL, which is
// only defined by the *_LeucoShell.props property sheets. Do not enable those
// unless you have the real LeucoShell SDK in this folder.
#pragma once

#if !defined(USE_LEUCO_SHELL)
#ifndef VAR_LR
#define VAR_LR(type, id) type
#endif
#ifndef VAR_NMLR
#define VAR_NMLR(type, id) type
#endif
#ifndef LS_STR
#define LS_STR(x) x
#endif
#endif
