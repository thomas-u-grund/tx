* tx import of e-mail: mailboxes and single messages, made up for this test.
args repo
clear all
set more off
sysdir set PLUS "`c(pwd)'/plus"
net install tx, from("`repo'") replace

* a mailbox of four messages: a plain one; a reply with encoded words, quoted-printable Latin-1 and quoted lines; a
* multipart one with HTML only and an attachment; an Outlook reply in base64
tempname f
file open `f' using "box.mbox", write text replace
file write `f' "From ann@example.org Tue Mar 03 14:05:00 2026" _n
file write `f' "Message-ID: <1@example.org>" _n
file write `f' "Date: Tue, 3 Mar 2026 00:30:00 +0100" _n
file write `f' "From: Ann Example <ann@example.org>" _n
file write `f' "To: Bob <bob@example.org>" _n
file write `f' "Subject: The garden," _n " and the fence" _n
file write `f' _n "Shall we paint the fence?" _n ">From Monday on I am away." _n _n "From here it is one message." _n _n
file write `f' "From bob@example.org Tue Mar 03 15:00:00 2026" _n
file write `f' "Message-ID: <2@example.org>" _n "In-Reply-To: <1@example.org>" _n
file write `f' "Date: 3 Mar 2026 15:00 -0500" _n
file write `f' "From: =?utf-8?B?QsO2Yg==?= <bob@example.org>" _n
file write `f' "Subject: =?iso-8859-1?Q?Re:_Zaun_f=FCr?= =?iso-8859-1?Q?_uns?=" _n
file write `f' "Content-Type: text/plain; charset=iso-8859-1" _n "Content-Transfer-Encoding: quoted-printable" _n _n
file write `f' "Yes, gr=FCn would be nice, and a long line that is bro=" _n "ken here." _n _n
file write `f' "On Tue, 3 Mar 2026 at 00:30, Ann Example" _n "<ann@example.org> wrote:" _n "> Shall we paint the fence?" _n _n
file write `f' "From carol@example.org Wed Mar 04 09:00:00 2026" _n
file write `f' "Date: Wed, 04 Mar 2026 09:00:00 GMT" _n "From: carol@example.org (Carol C)" _n "Subject: minutes" _n
file write `f' `"Content-Type: multipart/mixed; boundary="XX""' _n _n "preamble" _n "--XX" _n
file write `f' "Content-Type: text/html; charset=utf-8" _n _n
file write `f' `"<html><style>p{}</style><body><p>The <b>minutes</b> are attached &amp; short.</p><p>"Read" them.</p></body></html>"' _n
file write `f' "--XX" _n "Content-Type: application/pdf" _n
file write `f' `"Content-Disposition: attachment; filename*=utf-8''Protokoll%20M%C3%A4rz.pdf"' _n
file write `f' "Content-Transfer-Encoding: base64" _n _n "JVBERi0xLjQK" _n "--XX--" _n _n
file write `f' "From dan@example.org Thu Mar 05 10:00:00 2026" _n
file write `f' "Date: Thu, 5 Mar 2026 10:00:00 +0000" _n `"From: "Dan D." <dan@example.org>"' _n "Subject: RE: minutes" _n
file write `f' "Content-Type: text/plain; charset=utf-8" _n "Content-Transfer-Encoding: base64" _n _n
* "Agreed.\n\n-----Original Message-----\nFrom: carol\nold text\n"
file write `f' "QWdyZWVkLgoKLS0tLS1PcmlnaW5hbCBNZXNzYWdlLS0tLS0KRnJvbTogY2Fyb2wKb2xkIHRleHQK" _n
file close `f'

tx import "box.mbox", clear
assert r(N) == 4 & _N == 4
list message from_name from_address subject date datetime attachments, noobs
list text, noobs
assert subject[1] == "The garden, and the fence"
assert from_name[1] == "Ann Example" & from_address[1] == "ann@example.org"
assert text[1] == "Shall we paint the fence?" + char(10) + "From Monday on I am away." + char(10) + char(10) + ///
    "From here it is one message."
assert date[1] == td(3mar2026) & datetime[1] == tc(02mar2026 23:30:00)
assert from_name[2] == "Böb" & subject[2] == "Re: Zaun für uns"
assert text[2] == "Yes, grün would be nice, and a long line that is broken here."
assert in_reply_to[2] == message_id[1]
assert datetime[2] == tc(03mar2026 20:00:00)
assert from_name[3] == "Carol C" & from_address[3] == "carol@example.org"
assert strpos(text[3], "The minutes are attached & short.") & strpos(text[3], `""Read" them."') & !strpos(text[3], "p{}")
assert attachments[3] == 1 & attachment_names[3] == "Protokoll März.pdf" & !strpos(text[3], "PDF")
assert from_name[4] == "Dan D." & text[4] == "Agreed."
confirm numeric variable message
capture confirm variable file
assert _rc == 111

tx import "box.mbox", quoted generate(body) clear
assert strpos(body[2], "> Shall we paint the fence?") & strpos(body[4], "old text")

* a folder of single messages
capture mkdir mails
file open `f' using "mails/a.eml", write text replace
file write `f' "From: x@example.org" _n "Subject: one" _n "Date: not a date" _n _n "First." _n
file close `f'
file open `f' using "mails/b.eml", write text replace
file write `f' "From: y@example.org" _n "Subject: two" _n _n "Second." _n
file close `f'
tx import "mails", pattern("*.eml") clear
assert _N == 2 & filename[1] == "a.eml" & filename[2] == "b.eml" & text[2] == "Second." & missing(date[1])
tx set text, id(filename)
tx import "mails/a.eml", clear
assert _N == 1 & text[1] == "First."

* refusals
capture tx import "mails/a.eml"
assert _rc == 4
file open `f' using "mails/c.txt", write text replace
file write `f' "plain" _n
file close `f'
capture tx import "mails", pattern("*") clear
assert _rc == 198
capture tx import "mails", quoted clear
assert _rc == 198
capture tx import "missing.mbox", clear
assert _rc == 601
file open `f' using "no.eml", write text replace
file write `f' "just words" _n
file close `f'
capture tx import "no.eml", clear
assert _rc == 610
display "PASS test_mail"
