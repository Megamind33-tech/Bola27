// Bola27: the few Boost features the match engine uses, written on the C++ standard library so no Boost is needed on the phone.
#pragma once
#include <cstring>
#include <climits>
#include <algorithm>
#include <cctype>
#include <cstddef>
#include <functional>
#include <memory>
#include <random>
#include <string>
namespace boost {
using std::shared_ptr;
using std::weak_ptr;
using std::bind;
using std::mt19937;

template <class T> class intrusive_ptr {
  T* p = nullptr;
 public:
  typedef T element_type;
  intrusive_ptr() {}
  intrusive_ptr(T* q, bool add = true) : p(q) { if (p && add) intrusive_ptr_add_ref(p); }
  intrusive_ptr(const intrusive_ptr& o) : p(o.p) { if (p) intrusive_ptr_add_ref(p); }
  intrusive_ptr(intrusive_ptr&& o) noexcept : p(o.p) { o.p = nullptr; }
  template <class U> intrusive_ptr(const intrusive_ptr<U>& o) : p(o.get()) { if (p) intrusive_ptr_add_ref(p); }
  ~intrusive_ptr() { if (p) intrusive_ptr_release(p); }
  intrusive_ptr& operator=(intrusive_ptr o) noexcept { std::swap(p, o.p); return *this; }
  void reset() { intrusive_ptr().swap(*this); }
  void reset(T* q) { intrusive_ptr(q).swap(*this); }
  void swap(intrusive_ptr& o) noexcept { std::swap(p, o.p); }
  T* get() const { return p; }
  T& operator*() const { return *p; }
  T* operator->() const { return p; }
  explicit operator bool() const { return p != nullptr; }
};
template <class T, class U> bool operator==(const intrusive_ptr<T>& a, const intrusive_ptr<U>& b) { return a.get() == b.get(); }
template <class T, class U> bool operator!=(const intrusive_ptr<T>& a, const intrusive_ptr<U>& b) { return a.get() != b.get(); }
template <class T> bool operator==(const intrusive_ptr<T>& a, const T* b) { return a.get() == b; }
template <class T> bool operator!=(const intrusive_ptr<T>& a, const T* b) { return a.get() != b; }
template <class T> bool operator<(const intrusive_ptr<T>& a, const intrusive_ptr<T>& b) { return std::less<T*>()(a.get(), b.get()); }

template <class T, class U> shared_ptr<T> static_pointer_cast(const shared_ptr<U>& p) { return std::static_pointer_cast<T>(p); }
template <class T, class U> intrusive_ptr<T> static_pointer_cast(const intrusive_ptr<U>& p) { return intrusive_ptr<T>(static_cast<T*>(p.get())); }

template <class R = double> struct uniform_real {
  R lo, hi;
  uniform_real(R a = R(0), R b = R(1)) : lo(a), hi(b) {}
  template <class E> R operator()(E& e) const {
    for (;;) { R v = R(e() - E::min()) / (R(E::max() - E::min()) + R(1)) * (hi - lo) + lo; if (v < hi) return v; }
  }
};
template <class E, class D> class variate_generator {
  E e; D d;
 public:
  variate_generator(E e_, D d_) : e(e_), d(d_) {}
  auto operator()() { return d(e); }
  E& engine() { return e; }
};
inline std::string to_upper_copy(std::string s) { for (auto& c : s) c = char(std::toupper((unsigned char)c)); return s; }
}
using namespace std::placeholders;
