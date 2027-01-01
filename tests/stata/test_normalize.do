* informal writing turned into words
args repo
clear all
set more off
sysdir set PLUS "`c(pwd)'/plus"
net install tx, from("`repo'") replace

set obs 9
generate strL t = ""
replace t = "I can't go :( it's sooooo bad!!" in 1
replace t = "LOL gr8 job " + uchar(128077) + uchar(127997) + " " + uchar(10084) + uchar(65039) + "." in 2
replace t = "see https://example.com/a?b=1 and @anna_b, mail me at x@y.org" in 3
replace t = "#MakeItCount2020 #covid_19 is number #1" in 4
replace t = "idk tbh, w/o u I wouldn't; Plan R stays" in 5
replace t = "Plain text.  Two spaces and   three, nothing to do." in 6
replace t = "it costs 5 * 3 = 15 (approx): fine http" in 7
replace t = "Gooood MORNINGGG" in 8
replace t = "covfefe is here" in 9
tx normalize t, generate(n)
assert n[1] == "I cannot go frown it is so bad!!"
assert n[2] == "Laughing out loud great job thumbs up red heart."
assert n[3] == t[3] & n[4] == t[4] & n[6] == t[6] & n[7] == t[7]
assert n[5] == "i do not know to be honest, without you I would not; Plan R stays" | n[5] == "I do not know to be honest, without you I would not; Plan R stays"
assert n[8] == "Good MORNING"
list n, notrim

tx normalize t, generate(n) replace urls mentions hashtags
assert n[3] == "see and, mail me at x@y.org"
assert n[4] == "Make It Count 2020 covid 19 is number 1"
assert n[1] == t[1]

tx normalize t, generate(n) replace emoji emoticons drop
assert n[1] == "I can't go it's sooooo bad!!"
assert n[2] == "LOL gr8 job."

tempname f
tempfile words
file open `f' using "`words'", write text
file write `f' "covfefe" _tab "coverage" _n
file close `f'
tx normalize t, generate(n) replace words("`words'")
assert n[9] == "coverage is here" & r(N_words) == 1 & r(N_changed) == 1

tx normalize t if _n == 1, generate(t) replace
assert t[1] == "I cannot go frown it is so bad!!" & t[9] == "covfefe is here"
* Roman numerals and web addresses are not drawn-out words
clear
set obs 3
generate strL t = ""
replace t = "World War III, Henry VIII and chapter iii are sooooo old" in 1
replace t = "see www.example.com/aaa or http://baaad.org today, cooool" in 2
replace t = "(www.example.org) XXX" in 3
tx normalize t, generate(n)
assert n[1] == "World War III, Henry VIII and chapter iii are so old"
assert n[2] == "see www.example.com/aaa or http://baaad.org today, cool"
assert n[3] == t[3]

display "PASS test_normalize"
