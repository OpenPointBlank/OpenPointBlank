#pragma once

#include "pp_inc.h"
#include "../comparison/pp_less_equal.h"		// pp_sub가 포함됨..pp_sub에 pp_tuple_elem이 포함됨..
#include "../control/pp_while.h"

#include "detail/pp_div_impl.h"

#define pp_div(x, y)						pp_div_impl(x, y)
#define pp_div_d(d, x, y)					pp_div_d_impl(d, x, y)
