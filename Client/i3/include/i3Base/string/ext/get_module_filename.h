#pragma once

//
// winapi GetModuleFileName의 일반화 버전 필요함..
// api는 문자열 길이를 요구하기 때문에 그 버전부터 만든다..
// 길이를 요구하지 않는 컨테이너 버전을 만든다..

// 함수 리턴값은 api를 따른다..


namespace i3
{
inline DWORD get_module_filename(char* out, DWORD size)
{
	return ::GetModuleFileNameA(GetModuleHandle(nullptr), out, size);
}

inline DWORD get_module_filename(wchar_t* out, DWORD size)
{
	return ::GetModuleFileNameW(GetModuleHandle(nullptr), out, size);
}

namespace detail
{
template <class StackString> DWORD get_module_filename_impl(StackString& out)
{
	typedef typename i3::range_value<StackString>::type Ch;
	static const size_t init_max_len = StackString::BuffSize - 1;

	DWORD size = get_module_filename(&out[0], init_max_len);

	if (size == 0) return 0;

	out.resize(size);

	if (size >= init_max_len) // 큰 경우는 없고,같은 경우일듯 하다..
	{
		size_t temp_max_size = init_max_len;

		while (size >= temp_max_size && ::GetLastError() == ERROR_INSUFFICIENT_BUFFER)
		{
			out.resize(out.capacity() * 3 / 2);

			temp_max_size = out.size();

			size = get_module_filename(&out[0], temp_max_size);
		}

		out.resize(size);
	}

	return size;
}
}


template <class Seq> typename i3::disable_if_iterator<Seq, DWORD>::type get_module_filename(Seq& seq)
{
	typedef typename i3::range_value<Seq>::type Ch;
	static const size_t init_max_len = 255;
	typedef i3::stack_basic_string<mpl::size_t<init_max_len + 1>, Ch> string_type;

	string_type strTemp(init_max_len, 0);

	size_t size = detail::get_module_filename_impl(strTemp);

	if (size == 0) return 0;

	i3::generic_string_copy(seq, strTemp);
	return size;
}

template <class S, class C, class T, class A> inline DWORD get_module_filename(i3::stack_basic_string<S, C, T, A>& seq)
{
	static const size_t init_max_len = i3::stack_basic_string<S, C, T, A>::BuffSize - 1;
	seq.resize(init_max_len);
	return detail::get_module_filename_impl(seq);
}

}