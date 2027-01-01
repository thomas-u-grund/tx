* A short check of tx llm code against a real service. It costs a fraction of a cent and needs your own key.
*   do tools/try_llm_real.do anthropic claude-haiku-5-5  /path/to/keyfile
*   do tools/try_llm_real.do openai    <a model you have> /path/to/keyfile
* The key is read from the file by the plugin; it is not shown or stored.
args provider model keyfile
clear
input byte id str80 text
1 "The new bus line is wonderful, I use it every day."
2 "My street has not been cleaned for three weeks."
3 "When does the library open on Saturdays?"
end
tempname f
tempfile book
file open `f' using `"`book'"', write
file write `f' "praise: the writer is pleased. complaint: the writer reports a problem. question: the writer asks something." _n
file close `f'
tx llm code text, provider(`provider') model(`model') codebook(`"`book'"') categories(praise complaint question) ///
    keyfile(`"`keyfile'"') generate(code)
list id code text, noobs
assert code == id
display "PASS: `provider' `model'"
