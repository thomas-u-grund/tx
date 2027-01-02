#!/usr/bin/env python3
"""make_help.py: give every help file the same layout and write the overview pages. Safe to run again.
The text of a command's help file is edited by hand; its breadcrumb, examples, "Also see" and version line, and the
pages txtopical, txalphabetical and tests/stata/test_examples.do, come from here and tools/help_topics.py."""
import ast, glob, os, re, sys, datetime
os.chdir(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
sys.path.insert(0, "tools")
from help_topics import TOPICS, EXAMPLES, ON_WEB

SITE = "https://txcommands.org/"
# the numbers and titles of the tutorials, as the website has them
web = {t.targets[0].id: ast.literal_eval(t.value) for t in ast.parse(open("website/build.py", encoding="utf-8").read()).body
       if isinstance(t, ast.Assign) and getattr(t.targets[0], "id", "") in ("SERIES", "TUTORIALS", "OTHER")}
NUMBER = {slug: i for i, slug in enumerate((s for _, pages in web["SERIES"] for s in pages), 1)}
TITLE = dict([("tutorial-" + s, t) for s, t, _ in web["TUTORIALS"]], **{s: v[0] for s, v in web["OTHER"].items()})


def on_web(command):
    """The paragraph at the top of a help file that leads to the website."""
    link = lambda page, text: '{browse "%s%s":%s}' % (SITE, page, text)
    said = [link(p + ".html", "Tutorial %d, %s" % (NUMBER[p], TITLE[p].replace(":", ","))) for p in ON_WEB.get(command, [])]
    text = "{pstd}{* txweb}On the web: " + link("reference/%s.html" % command, "this command")
    if command == "view":
        text += "; " + link("tx-view-demo.html", "try the viewer")
    if said:
        text += ". Worked examples with results: " + "; ".join(said)
    return text + ".{p_end}\n\n"

ver, date = open("VERSION").read().split()[:2]
longdate = datetime.datetime.strptime(date, "%d%b%Y").strftime("%-d %B %Y")
FOOT = "{hline}\n{pstd}{it:tx version %s, %s} ({help tx_version:check your installed version}){p_end}{* txfooter}\n" % (ver, longdate)
OVERVIEW = [("txintro", "[TX-1]", "Introduction", "what text analysis does, the words used, how tx works"),
            ("txinstall", "[TX-2]", "Installation", "packages, requirements, files"),
            ("txstart", "[TX-3]", "Getting started", "a first session you can click through"),
            ("txtopical", "[TX-4]", "Commands by topic", ""),
            ("txalphabetical", "[TX-5]", "Commands in alphabetical order", "")]
missing = sorted(os.path.basename(p)[3:-6] for p in glob.glob("ado/tx_*.sthlp"))
listed = sorted(c for _, _, cs in TOPICS for c in cs)
if missing != listed:
    sys.exit(f"commands and topics differ: {sorted(set(missing) ^ set(listed))}")


def title_of(command):
    text = open(f"ado/tx_{command}.sthlp", encoding="utf-8").read()
    m = re.search(r"\{title:Title\}.*?\{hline 2\}(?:\})?\s*(.*?)(?:\{p_end\})?\n", text, re.S)
    return re.sub(r"\{cmd:([^}]*)\}", r"\1", m.group(1).strip())


def name(command):
    return "tx llm" if command == "llm" else f"tx {command}"


def example(line):
    if line.startswith("!"):
        return "{p 8 12 2}{cmd:. %s}{p_end}" % line[1:]
    quoted = '`"%s"\'' % line if '"' in line else '"%s"' % line
    return "{p 8 12 2}{stata %s:. %s}{p_end}" % (quoted, line)


# Options that take a name the user makes up, or one made up in an earlier command: every help file that has one in its
# syntax explains it. (placeholder shown, explanation)
MADE = {"matrix": "the name you gave a word matrix with {cmd:tx dtm, name()}",
        "tokens": "the name you gave the tokens with {cmd:tx token, name()}",
        "vectors": "the name you gave document vectors with {cmd:tx embed, name()}"}
NEW = "a name you choose. It is not a variable or a file: later commands use it to refer to %s. It is kept until Stata closes ({helpb tx_save:tx save} keeps it on disk, {helpb tx_dir:tx dir} lists the names in use)"


def names(command, text):
    """The syntax with meaningful placeholders, and the paragraph that explains them."""
    for option, word in (("dtm", "matrix"), ("tok:ens", "tokens"), ("emb", "vectors"), ("learn", "matrix")):
        text = text.replace("{opt %s(object)}" % option, "{opt %s(%s)}" % (option, word))
    made = {"dtm": "matrix", "token": "tokens", "embed": "vectors"}.get(command)
    if made:
        text = text.replace("{opt name(object)}", "{opt name(%s)}" % made)
    syntax = text[:text.find("{title:Description}")]
    said = []
    if made and "{opt name(%s)}" % made in syntax:
        thing, then = {"matrix": ("the matrix", "{cmd:tx dtm, name(m)} and then {cmd:tx lda, dtm(m) k(6)}"),
                       "tokens": ("the tokens", "{cmd:tx token, name(w)} and then {cmd:tx dtm, name(m) tokens(w)}"),
                       "vectors": ("the vectors", "{cmd:tx embed, model(minilm) name(v)} and then {cmd:tx sim, emb(v) frame(near)}")}[made]
        said.append(("name(%s)" % made, NEW % thing + ". For example " + then))
    if "{opt name(model)}" in syntax:
        said.append(("name(model)", NEW % "the fitted model, as model(name)"))
    for option, word in (("dtm", "matrix"), ("tok:ens", "tokens"), ("emb", "vectors"), ("learn", "matrix")):
        if "{opt %s(%s)}" % (option, word) in syntax:
            said.append(("%s(%s)" % (option.replace(":", ""), word), MADE[word]))
    if "{opt mod:el(model)}" in syntax or "{opt mod:el(name)}" in syntax:
        how = {"predict": "{cmd:tx train, name()}", "effect": "{cmd:tx stm, name()}",
               "newdocs": "{cmd:tx stm, name()} or {cmd:tx lda, name()}"}.get(command)
        if how:
            said.append(("model()", "the name you gave the fitted model with " + how))
    if re.search(r"\{opt (noun:phrases|frame)\(name\)\}", syntax):
        if command == "plot":
            said.append(("frame(name)", "the frame an earlier command filled through its own {opt frame()} option"))
        else:
            what = "frame(name)" if "{opt frame(name)}" in syntax else "nounphrases(name)"
            said.append((what, "a name you choose for a new Stata frame, a second dataset in memory, that receives the results; "
                         "look at it with {cmd:frame} {it:name}{cmd:: list}. Your data stay as they are. {opt replace} overwrites a frame of that name"))
    if "{opt vec:tors(frame)}" in syntax:
        said.append(("vectors(frame)", "the frame of word vectors made by {cmd:tx vectors, frame()}"))
    if not said:
        return text
    block = "{title:Names in the syntax}{* txnames}\n\n" + "\n".join("{phang}{cmd:%s} is %s.{p_end}\n" % pair for pair in said) + "\n"
    return text.replace("{title:Description}", block + "{title:Description}", 1)


for number, (key, topic, commands) in enumerate(TOPICS, 1):
    for command in commands:
        path = f"ado/tx_{command}.sthlp"
        text = open(path, encoding="utf-8").read()
        text = re.sub(r"\{hline\}\n\{pstd\}\{it:tx version [^\n]*\{\* txfooter\}\n?", "", text)
        parts = re.split(r"(?=\{title:)", text)
        parts = [p for p in parts if not re.match(r"\{title:(Examples?|Also see|Names in the syntax)\}", p)]
        head = "{smcl}\n{* *! version %s  %s}{...}\n{helpb txtopical##%s:[TX-4.%d] %s}\n\n" % (ver, date, key, number, topic)
        body = head + on_web(command) + names(command, "".join(parts[1:]).rstrip() + "\n")
        lines = EXAMPLES[command]
        body += "\n\n{title:Examples}\n\n"
        if any(l.startswith("!") for l in lines):
            body += "{pstd}Click a command to run it. Those that are not underlined need a file, model or package of your own.{p_end}\n\n"
        else:
            body += "{pstd}Click the commands in turn to run them.{p_end}\n\n"
        body += "\n".join(example(l) for l in lines) + "\n"
        others = ", ".join("{helpb tx_%s:%s}" % (c, name(c)) for c in commands if c != command)
        body += "\n\n{title:Also see}\n\n{pstd}\n%s; {helpb txtopical:all commands by topic}\n\n%s" % (others, FOOT)
        open(path, "w", encoding="utf-8").write(body)


def page(filename, number, heading, body):
    text = ("{smcl}\n{* *! version %s  %s}{...}\n\n{phang}\n{help tx:%s} {hline 2} %s\n\n" % (ver, date, number[1:-1], heading)) + body
    open(f"ado/{filename}.sthlp", "w", encoding="utf-8").write(text.rstrip() + "\n\n" + FOOT)


topical = "\n{title:Contents}\n\n{col 14}Section{col 31}Topic\n{col 14}{hline 56}\n"
for number, (key, topic, _) in enumerate(TOPICS, 1):
    topical += "{help txtopical##%s:{col 14}{bf:[TX-4.%d]}{col 31}{bf:%s}}\n" % (key, number, topic)
for number, (key, topic, commands) in enumerate(TOPICS, 1):
    topical += "\n\n{marker %s}{...}\n{title:%s}\n\n{p2colset 5 24 26 2}{...}\n" % (key, topic)
    topical += "".join("{p2col:{helpb tx_%s:%s}}%s{p_end}\n" % (c, name(c), title_of(c)) for c in commands)
    topical += "{p2colreset}{...}\n"
page("txtopical", "[TX-4]", "Commands by topic", topical)
alpha = "\n{p2colset 5 24 26 2}{...}\n" + "".join(
    "{p2col:{helpb tx_%s:%s}}%s{p_end}\n" % (c, name(c), title_of(c)) for c in listed) + "{p2colreset}{...}\n"
page("txalphabetical", "[TX-5]", "Commands in alphabetical order", alpha)

# every example that needs nothing but tx runs in the tests
do = ["* every example of the help files that needs nothing but tx and txdata; written by tools/make_help.py",
      "args repo", "clear all", "set more off", 'sysdir set PLUS "`c(pwd)\'/plus"',
      'net install tx, from("`repo\'") replace', 'net install txdata, from("`repo\'/txdata") replace', "local failed"]
for command in listed:
    lines = [l for l in EXAMPLES[command] if not l.startswith("!")]
    do += ["", f"* {command}", "frame reset", "capture tx drop _all", "clear all"]
    for l in lines:
        do += [f"capture noisily {l}", f"if _rc local failed `failed' {command}"]
do += ["", "local failed : list uniq failed", 'display "failed: `failed\'"', 'assert "`failed\'" == ""',
       'display "PASS test_examples"']
open("tests/stata/test_examples.do", "w", encoding="utf-8").write("\n".join(do) + "\n")
print(len(listed), "help files laid out; overview pages and tests/stata/test_examples.do written")
