*@ data
clear
input int id str100 post
1 "idk tbh, the new timetable is sooooo bad :("
2 "Gr8 job on the bike lanes! 👍👍 #SaferStreets"
3 "can't believe the bus is late again 😡 @citytransit"
4 "LOL the app crashed... thx for nothing https://example.com/app"
5 "Loooove the new library ❤️ w/o a doubt the best thing this year"
end
tx set post, id(id)
*@ clean
tx normalize post, generate(clean)
list clean, noobs sep(0) string(90)
*@ more
tx normalize post, generate(words) urls mentions hashtags emoji drop
list words, noobs sep(0) string(90)
*@ sentiment
* tx sentiment reads emoticons, emoji and drawn-out words as they stand
tx sentiment post
list sent_compound post, noobs sep(0) string(70)
*@ count
tx dtm clean, name(m) stopwords(english) stem
tx freq, dtm(m) top(8)
