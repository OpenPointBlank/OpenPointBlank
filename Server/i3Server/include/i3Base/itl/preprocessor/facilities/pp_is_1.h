#pragma once

#include "pp_is_empty.h"	// pp_cat포함..

#include "detail/pp_is_1_impl.h"

#define pp_is_1(x)		pp_is_1_impl(x)
