// Stub of the Themida SDK header (Oreans). The real SDK is proprietary and is
// not part of this repository. These macros normally mark regions for Themida's
// virtualisation / code-mutation; they are no-ops in a normal build.
// Drop the real ThemidaSDK folder over this one if you have a license.
#pragma once

#define VM_START
#define VM_END
#define VM_START_WITHOUT_STACK
#define VM_END_WITHOUT_STACK
#define CODEREPLACE_START
#define CODEREPLACE_END
#define CLEAR_START
#define CLEAR_END
#define ENCODE_START
#define ENCODE_END
#define REGISTERED_START
#define REGISTERED_END
#define UNREGISTERED_START
#define UNREGISTERED_END
#define STR_ENCRYPT_START
#define STR_ENCRYPT_END
#define STR_ENCRYPTW_START
#define STR_ENCRYPTW_END
#define MUTATE_START
#define MUTATE_END
