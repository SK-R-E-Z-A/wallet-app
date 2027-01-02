// Stands in for the Visual Studio header of the same name, so that building
// does not need the optional C++ ATL component. flutter_secure_storage_windows
// uses only these two text conversions from it.
#pragma once

#include <windows.h>

// Converts system code page text to UTF-16.
class CA2W {
 public:
  explicit CA2W(LPCSTR text) {
    const int size = ::MultiByteToWideChar(CP_THREAD_ACP, 0, text, -1, nullptr, 0);
    m_psz = new wchar_t[size + 1]();
    ::MultiByteToWideChar(CP_THREAD_ACP, 0, text, -1, m_psz, size);
  }
  ~CA2W() { delete[] m_psz; }
  CA2W(const CA2W&) = delete;
  CA2W& operator=(const CA2W&) = delete;

  operator LPWSTR() const { return m_psz; }

  LPWSTR m_psz;
};

// Converts UTF-16 text to the system code page.
class CW2A {
 public:
  explicit CW2A(LPCWSTR text) {
    const int size =
        ::WideCharToMultiByte(CP_THREAD_ACP, 0, text, -1, nullptr, 0, nullptr, nullptr);
    m_psz = new char[size + 1]();
    ::WideCharToMultiByte(CP_THREAD_ACP, 0, text, -1, m_psz, size, nullptr, nullptr);
  }
  ~CW2A() { delete[] m_psz; }
  CW2A(const CW2A&) = delete;
  CW2A& operator=(const CW2A&) = delete;

  operator LPSTR() const { return m_psz; }

  LPSTR m_psz;
};
