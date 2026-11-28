#pragma once

#include "../control/pp_iif.h"
#include "../logical/pp_bool.h"
#include "../tuple/pp_tuple_eat.h"

#ifndef pp_assert
#define pp_assert(cond)         pp_assert_d(cond)
#define pp_assert_d(cond)       pp_iif(pp_bool(cond), pp_tuple_eat(1), pp_assert_error)(0)
#define pp_assert_error(x)      pp_assert_error_impl(x)
#define pp_assert_error_impl(x) static_assert(false, "pp_assert failed")
#endif

#ifndef pp_assert_msg
#define pp_assert_msg(cond, msg) pp_iif(pp_bool(cond), pp_tuple_eat(1), pp_assert_msg_impl)(msg)
#define pp_assert_msg_impl(msg)  msg
#endif
