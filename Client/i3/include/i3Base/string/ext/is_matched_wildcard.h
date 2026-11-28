#pragma once

// i3String::IsMatchedWildCard의 일반화 버전... (함수자체는 유용하다..)

// iterator_range가 유용한데, 표기가 길기 때문에 모듈화를 좀더 하는게 좋을것 같다..
#include "extract_filetitle_fileext.h"
#include "../algorithm/detail/case_conv_fast_functor.h"
#include "../../itl/range/value_type.h"

namespace i3
{
namespace detail
{
template <class FileRange, class WildCardRange>
bool scan_wildcard_impl(const FileRange& filename, const WildCardRange& wildcard)
{
	typedef typename i3::range_iterator<FileRange>::type filename_iterator;
	typedef typename i3::range_iterator<WildCardRange>::type wildcard_iterator;
	typedef typename i3::range_value<WildCardRange>::type wildcard_value;
	filename_iterator fend = filename.end();
	wildcard_iterator wend = wildcard.end();
	filename_iterator fbeg = filename.begin();
	wildcard_iterator wbeg = wildcard.begin();

	to_lower_functor_fast<wildcard_value> to_lower_fn;

	for (; fbeg != fend && wbeg != wend; ++fbeg, ++wbeg)
	{
		switch (*wbeg)
		{
		case wildcard_value('*'):
			return true;
		case wildcard_value('?'):
			break;
		default:
			if (to_lower_fn(*fbeg) != to_lower_fn(*wbeg)) return false;
		}
	}

	return (fbeg == fend && wbeg == wend);
}

template <class PathRange, class WildCardRange>
bool is_matched_wildcard_imp(const PathRange& filename, const WildCardRange& wildcard)
{
	typedef typename i3::get_iterator_range_type<const PathRange>::type itPathRange;
	typedef typename i3::get_iterator_range_type<const WildCardRange>::type itWildCardRange;

	itPathRange ipr_title, ipr_ext;
	extract_filetitle_fileext_iterator_range(filename, ipr_title, ipr_ext);
	itWildCardRange iwr_title, iwr_ext;
	extract_filetitle_fileext_iterator_range(wildcard, iwr_title, iwr_ext);

	if (!iwr_title.empty())
	{
		if (!detail::scan_wildcard_impl(ipr_title, iwr_title)) return false;
	}

	if (!iwr_ext.empty())
	{
		if (!detail::scan_wildcard_impl(ipr_ext, iwr_ext)) return false;
	}

	return true;
}
}

template <class PathRange, class WildCardRange>
inline bool is_matched_wildcard(const PathRange& filename, const WildCardRange& wildcard)
{
	return detail::is_matched_wildcard_imp(i3::as_literal(filename), i3::as_literal(wildcard));
}

}