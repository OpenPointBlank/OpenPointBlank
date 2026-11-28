#pragma once

#include "pp_seq_size.h"		// pp_cat포함

#include "detail/pp_seq_enum_impl.h"

#define pp_seq_enum(seq)	pp_seq_enum_impl(seq)
