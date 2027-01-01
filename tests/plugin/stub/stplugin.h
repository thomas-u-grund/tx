// Stand-in for StataCorp's header, used only by test_shim. Nothing here ships.
#pragma once

typedef int ST_int;
typedef int ST_retcode;

#define STDLL extern "C" ST_retcode

// One string variable held by the test.
extern ST_retcode stub_macro_save(char* name, char* value);
extern ST_retcode stub_error(char* message);
extern bool stub_is_strl();
extern ST_int stub_nobs();
extern ST_int stub_len(ST_int j);
extern ST_retcode stub_copy(ST_int j, char* out);

#define SF_macro_use(n, c, l) ((c)[0] = 0, 0)
#define SF_vstore(i, j, x) 0
#define SF_mat_store(m, i, j, x) 0
#define SF_sstore(i, j, s) 0
#define SV_missval 8.988465674311579e+307
#define SF_is_missing(z) ((z) >= SV_missval)
#define SF_var_is_string(i) true
#define SF_vdata(i, j, d) (*(d) = 0, 0)
#define SF_nvars() 3
#define SF_macro_save(m, t) stub_macro_save((m), (t))
#define SF_error(a) stub_error((a))
#define SF_display(a) 0
#define SF_var_is_strl(i) stub_is_strl()
#define SF_var_is_binary(i, j) false
#define SF_sdatalen(i, j) stub_len(j)
#define SF_strldata(i, j, s, l) (stub_copy((j), (s)) ? -1 : 0)
#define SF_sdata(i, j, s) stub_copy((j), (s))
inline ST_int stub_in1() { return 1; }
// In StataCorp's header these two expand to function pointers, called as SF_in1().
#define SF_in1 stub_in1
#define SF_in2 stub_nobs
#define SF_ifobs(j) 1
#define SF_poll() 0
#define SW_stopflag 0
