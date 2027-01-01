#!/usr/bin/env python3
"""Builds the website (Jekyll with the theme Just the Docs).

  python3 build.py                              pages from the saved outputs, then the site in website/site
  python3 build.py --serve                      the same, and serve it at http://127.0.0.1:4000
  python3 build.py --no-jekyll                  only write the Jekyll sources into website/src
  python3 build.py --stata STATA --only PAGE    run the examples of one page that needs no models first
  python3 build.py --stata STATA --models DIR   run every example again in Stata first (DIR holds minilm.gguf and sst2.gguf;
                                                the language model examples need a running ollama with llama3.1)

Hand-written pages are in pages/, the theme settings in jekyll/, and the command reference is made from the help files.
The first time: cd website; BUNDLE_GEMFILE=jekyll/Gemfile BUNDLE_PATH="$PWD/vendor" bundle install
"""
import argparse, csv, glob, html, os, re, shutil, subprocess, sys, tempfile, zipfile

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(HERE)
sys.path.insert(0, os.path.join(REPO, "tools"))
from help_topics import TOPICS  # noqa: E402

# file, title, place in the menu, parent
TUTORIALS = [  # slug, title, blurb; the pages are in tutorials/
    ("first-session", "Your first session", "Load a corpus, look at it, get a first result."),
    ("your-texts", "Bring in your own texts", "Spreadsheets, files, PDFs, sentences, saving your work."),
    ("words", "From text to words", "Tokens, stopwords, stemming, word pairs, word matrices."),
    ("counting", "Describe, count and compare", "Readability, frequencies, word clouds, keyness."),
    ("kwic", "Words and phrases in context", "Keyword lists, collocations, key phrases, dispersion."),
    ("dictionaries", "Dictionaries and sentiment", "Count your own concepts, score tone."),
    ("similar-texts", "Similar and copied texts", "Form letters, borrowed passages, closest documents, maps."),
    ("scaling", "Placing documents on a line", "Wordfish, Wordscores, seed words, dimensions."),
    ("topics", "Topic models", "Themes, their number, differences between groups."),
    ("topics-over-time", "More on topic models", "Topics you name, order and time, new documents."),
    ("classify", "Code by hand, train a classifier", "Code a sample, let the computer code the rest."),
    ("trust", "Can the machine be trusted?", "Validate, and correct a regression."),
    ("vectors", "Word vectors", "Which words are used alike."),
    ("discourse", "Text networks and discourse networks", "Words that go together, and who agrees with whom."),
    ("exercises", "Language exercises", "Cloze tests, C-tests, jumbled words."),
    ("study", "A whole study, start to finish", "One question about real speeches, every step, and what can be said."),
    ("petitions", "From a website to results", "Collect with tx gleanly, check what came back, analyse it."),
    ("local-models", "Local AI models, step by step", "Your own categories, explanations, training, places on a map."),
]

# The one numbered series, in reading order: "tutorial-..." are the pages of TUTORIALS, the others are in pages/.
SERIES = [
    ("Start", ["tutorial-first-session", "tutorial-your-texts", "tutorial-words"]),
    ("Collecting texts", ["collect", "collect-social", "collect-examples", "tutorial-petitions"]),
    ("Describe and measure", ["tutorial-counting", "tutorial-kwic", "tutorial-dictionaries", "tutorial-similar-texts"]),
    ("Scaling and topics", ["tutorial-scaling", "tutorial-topics", "tutorial-topics-over-time"]),
    ("Coding", ["tutorial-classify", "models", "tutorial-local-models", "llm", "tutorial-trust"]),
    ("Words, networks and languages", ["tutorial-vectors", "tutorial-discourse", "annotate"]),
    ("Putting it to use", ["workflows", "tutorial-exercises", "tutorial-study"]),
]
OTHER = {  # title and blurb of the series pages that are not in TUTORIALS
    "collect": ("Collect texts: sources and keys", "All sources, and how to get each key."),
    "collect-social": ("Social media and reviews", "Collect, clean and read posts and reviews; limits, biases, terms."),
    "collect-examples": ("Parliaments, news and research", "A worked example for each of these sources."),
    "models": ("Local AI models", "Embeddings and classifiers on your computer."),
    "llm": ("Coding with AI models", "A codebook, a model, a column of codes."),
    "annotate": ("Lemmas, tagging, names and other languages", "Look closer at the words."),
    "workflows": ("Workflows, start to finish", "Whole projects from raw text to result."),
}
ORDER = [page for _, pages in SERIES for page in pages]
NUMBER = {page: n for n, page in enumerate(ORDER, 1)}
TITLE = dict([("tutorial-" + s, (t, u)) for s, t, u in TUTORIALS], **OTHER)
assert sorted(ORDER) == sorted(TITLE)

# file, title, place in the menu, parent, tab of the top bar
PAGES = [
    ("index", "Home", 1, None, ""),
    ("install", "Start here", 2, None, "install.html"),
    ("basics", "Text analysis from zero", 1, "Start here", "install.html"),
    ("tutorials", "Tutorials", 3, None, "tutorials.html"),
] + [(page, f"{NUMBER[page]}. {TITLE[page][0]}", NUMBER[page], "Tutorials", "tutorials.html") for page in ORDER] + [
    ("cheatsheet", "Cheat sheet", 2, "Start here", "install.html"),
    ("datasets", "Example datasets", 3, "Start here", "install.html"),
    ("r", "Coming from R", 4, "Start here", "install.html"),
    ("reference", "Command reference", 6, None, "reference.html"),
    ("glossary", "Glossary", 1, "Command reference", "reference.html"),
    ("materials", "Teaching", 7, None, "materials.html"),
    ("teaching", "Exercises", 1, "Teaching", "materials.html"),
    ("try", "Browser exercises", 2, "Teaching", "materials.html"),
    ("try-coder", "Be the coder", 1, "Browser exercises", "materials.html"),
    ("try-words", "What is a word?", 2, "Browser exercises", "materials.html"),
    ("try-parties", "Who said it?", 3, "Browser exercises", "materials.html"),
    ("try-topics", "Name that topic", 4, "Browser exercises", "materials.html"),
    ("help", "Help and about", 9, None, "help.html"),
    ("news", "News", 1, "Help and about", "help.html"),
    ("releases", "Release notes", 1, "News", "help.html"),
    ("whats-new", "What's new", 2, "Help and about", "whats-new.html"),
    ("about", "About", 3, "Help and about", "help.html"),
    ("licences", "Licences and citing", 4, "Help and about", "help.html"),
]
COMMANDS = sorted(c for _, _, commands in TOPICS for c in commands)


def run_examples(stata, models, only=None):
    work = tempfile.mkdtemp()
    run = os.path.join(work, "run")
    for d in ("run", "plus", "personal"):
        os.makedirs(os.path.join(work, d))
    subprocess.run([sys.executable, "-I", os.path.join(HERE, "data", "make_data.py"), run], check=True)
    subprocess.run(["Rscript", os.path.join(HERE, "data", "inaugural.R"), run], check=True)
    for m in ("minilm.gguf", "sst2.gguf"):
        if models and os.path.exists(os.path.join(models, m)):
            shutil.copy(os.path.join(models, m), run)
    for path in sorted(glob.glob(os.path.join(HERE, "examples", "*.do"))):
        page = os.path.splitext(os.path.basename(path))[0]
        if only and not re.fullmatch(only, page):
            continue
        blocks = re.split(r"^\*@ ", open(path, encoding="utf-8").read(), flags=re.M)[1:]
        do = ["clear all", "set more off", "set linesize 100", f'sysdir set PLUS "{work}/plus"',
              f'sysdir set PERSONAL "{work}/personal/"']
        do += [f'quietly net install {p}, from("{REPO}")' for p in ("tx", "txhelp", "txnn", "txllm", "txen", "txde", "txfr", "txpdf", "txocr")]
        do += [f'quietly net install txdata, from("{os.path.join(REPO, "txdata")}")']
        if page == "t21":  # the collector is a package of its own
            do += ['quietly net install gleanly, from("https://raw.githubusercontent.com/thomas-u-grund/gleanly/main/stata") replace']
        ids = []
        for block in blocks:
            name, body = block.split("\n", 1)
            ids.append(f"{page}-{name.strip()}")
            do += [f'quietly log using "{work}/{ids[-1]}.log", text replace name(b)', body.rstrip(), "quietly log close b"]
        do += ['display "STATA FINISHED"', "exit, clear STATA"]
        open(os.path.join(run, page + ".do"), "w", encoding="utf-8").write("\n".join(do) + "\n")
        subprocess.run([stata, "-b", "do", page + ".do"], cwd=run, check=True)
        if "\nSTATA FINISHED" not in open(os.path.join(run, page + ".log"), errors="replace").read():
            sys.exit(f"{page}.do failed; see {run}/{page}.log")
        for i in ids:
            text = open(os.path.join(work, i + ".log"), encoding="utf-8", errors="replace").read()
            text = re.sub(r"\n\. quietly log close b\s*$", "", text.rstrip()).strip("\n")
            text = text.replace(work + "/personal", "~/Documents/Stata/ado/personal").replace(run, "~/project")
            open(os.path.join(HERE, "output", i + ".txt"), "w", encoding="utf-8").write(text + "\n")
    for made in glob.glob(os.path.join(run, "*.svg")) + glob.glob(os.path.join(run, "topicbrowser.html")):
        shutil.copy(made, os.path.join(HERE, "output"))


def inline_svg(name, label):
    """A Stata graph written into the page, so that assets/js/live.js can move its parts."""
    with open(os.path.join(HERE, "output", name), encoding="utf-8") as f:
        svg = f.read()
    svg = svg[svg.index("<svg"):]
    top = svg[:svg.index(">") + 1]
    new = re.sub(r'\s(width|height)="[^"]*"', "", top)
    new = new[:-1] + ' role="img" aria-label="%s">' % label
    return new + svg[len(top):]


def stata_block(name, used):
    used.add(name)
    lines = open(os.path.join(HERE, "output", name + ".txt"), encoding="utf-8").read().rstrip().split("\n")
    out, commands, in_command = [], [], False
    for line in lines:
        is_command = line.startswith(". ") or line == "." or (in_command and line.startswith("> "))
        in_command = is_command
        if line.startswith(". "):
            commands.append(line[2:])
        elif is_command and line.startswith("> "):
            # Stata wraps long commands; a line that ended in /// is a real break, anything else is rejoined
            if commands and commands[-1].endswith("///"):
                commands.append(line[2:])
            elif commands:
                commands[-1] += line[2:]
        cls = "cmd" if is_command else "out"
        out.append(f'<span class="{cls}">{html.escape(line)}</span>')
    return ('<div class="stata"><button class="copy" data-copy="' + html.escape("\n".join(commands), quote=True)
            + '">Copy commands</button><pre>' + "\n".join(out) + "</pre></div>")


def command_name(c):
    return "tx llm code" if c == "llm" else "tx " + c


def link(target, label):
    """A link, from a command page, for a help topic of tx; anything else (twoway, import excel) is shown as code."""
    name = target.split("#")[0].strip().replace(" ", "_")
    if name.startswith("tx_") and name[3:] in COMMANDS:
        return f'<a href="{name[3:]}.html"><code>{label}</code></a>'
    pages = {"tx": "index", "txintro": "basics", "txtopical": "reference", "txalphabetical": "reference",
             "txstart": "install", "txinstall": "install"}
    if name in pages:
        return f'<a href="../{pages[name]}.html">{label}</a>'
    return f"<code>{label}</code>"


def smcl_inline(s):
    s = s.replace("{ifin}", "[{it:if}] [{it:in}]").replace("{c -(}", "\x01").replace("{c )-}", "\x02")  # literal braces
    s = html.escape(s, quote=False)
    s = re.sub(r"\{space (\d+)\}", lambda m: "&nbsp;" * int(m.group(1)), s)
    s = re.sub(r'\{browse "([^"]*)"(?::([^{}]*))?\}', lambda m: f'<a href="{m.group(1)}">{m.group(2) or m.group(1)}</a>', s)
    for _ in range(4):
        s = re.sub(r"\{opth? ([^{}]*)\}", lambda m: "<code>" + m.group(1).replace(":", "", 1) + "</code>", s)
        s = re.sub(r"\{cmdab:([^{}]*)\}", lambda m: "<code>" + m.group(1).replace(":", "") + "</code>", s)
        s = re.sub(r"\{cmd:([^{}]*)\}", r"<code>\1</code>", s)
        s = re.sub(r"\{it:([^{}]*)\}", r"<i>\1</i>", s)
        s = re.sub(r"\{bf:([^{}]*)\}", r"<b>\1</b>", s)
        s = re.sub(r"\{helpb? ([^{}:]*)(?::([^{}]*))?\}", lambda m: link(m.group(1), m.group(2) or m.group(1)), s)
    return s.replace("\x01", "{").replace("\x02", "}")


def first_column(row):
    """Splits "{p2col:left}right" after the brace that closes the first column."""
    depth = 0
    for i, ch in enumerate(row):
        if ch == "{":
            depth += 1
        elif ch == "}":
            if not depth:
                return row[:i], row[i + 1:]
            depth -= 1
    return row, ""


def command_page(c):
    text = open(os.path.join(REPO, "ado", f"tx_{c}.sthlp"), encoding="utf-8").read()
    text = text.split("{hline}\n{pstd}{it:tx version")[0]
    text = re.sub(r"\{smcl\}|\{\*[^\n]*\n|\{p2colset[^}]*\}|\{p2colreset\}|\{\.\.\.\}|\{marker [^}]*\}|\{synoptline\}|\{p2line\}", "", text)
    parts = re.split(r"\{title:([^}]*)\}", text)
    out = [f"<h1>{command_name(c)}</h1>"]
    for title, body in zip(parts[1::2], parts[2::2]):
        if title == "Title":
            body = body.split("{hline 2}")[-1].replace("{p_end}", "")
            out.append("<p class='lead'>" + smcl_inline(body.strip()) + "</p>")
            if c == "view":  # the page the command makes, to try in the browser
                out.append('<p><a class="btn btn-primary" href="../tx-view-demo.html">Try the demo</a> '
                           'A <code>tx view</code> page with the US inaugural addresses. Nothing to install.</p>')
            continue
        ident = re.sub(r"[^a-z0-9]+", "-", title.lower()).strip("-")
        out.append(f'<h2 id="{ident}">{html.escape(title)}</h2>')
        if title.startswith("Example"):
            commands = []
            for line in body.split("\n"):
                m = re.search(r"\{stata .*?:\. (.*)\}\{p_end\}", line) or re.search(r"\{cmd:\. (.*)\}\{p_end\}", line)
                if m:
                    commands.append(m.group(1))
            if commands:
                out.append('<div class="stata"><button class="copy" data-copy="' + html.escape("\n".join(commands), quote=True)
                           + '">Copy commands</button><pre>' + "\n".join(
                               f'<span class="cmd">. {html.escape(x)}</span>' for x in commands) + "</pre></div>")
                continue
        for para in re.split(r"\n\s*\n", body.strip()):
            if "{p2col" in para or "{synopt:" in para:
                rows = [first_column(r) for r in re.findall(r"\{(?:p2col|synopt):(.*?)\{p_end\}", para, re.S)]
                out.append("<table class='opts'>" + "".join(
                    f"<tr><td>{smcl_inline(a)}</td><td>{smcl_inline(b)}</td></tr>" for a, b in rows) + "</table>")
                continue
            if "{p 8 16 2}" in para or "{phang2}" in para or "{p 8 12 2}" in para:
                for line in para.split("\n"):
                    line = re.sub(r"\{p 8 1[26] 2\}|\{phang2\}|\{p_end\}", "", line)
                    line = line.replace("{cmd:. ", "{cmd:")
                    if line.strip():
                        out.append("<p class='syntax'>" + smcl_inline(line) + "</p>")
                continue
            para = re.sub(r"\{pstd\}|\{pmore\}|\{phang\}|\{p \d+ \d+ \d+\}|\{p_end\}", "", para)
            if para.strip():
                out.append("<p>" + smcl_inline(para.strip()) + "</p>")
    body = "\n".join(out)
    bare = re.sub(r'<pre>.*?</pre>|<code>.*?</code>|data-copy="[^"]*"', "", body, flags=re.S)
    left = re.findall(r"\{[a-z0-9_]+[ :}][^<]{0,40}", bare)
    if left:
        sys.exit(f"{c}: unconverted help markup: {left[:5]}")
    return body


def title_of(c):
    text = open(os.path.join(REPO, "ado", f"tx_{c}.sthlp"), encoding="utf-8").read()
    m = re.search(r"\{title:Title\}.*?\{hline 2\}\}?\s*(.*?)(?:\{p_end\})?\n", text, re.S)
    return smcl_inline(m.group(1).strip())


def reference_index():
    out = ["<h1>Command reference</h1>",
           "<p class='lead'>All commands by topic, as in <code>help txtopical</code>. Each page is made from the help file of the command.</p>"]
    for key, topic, commands in TOPICS:
        out.append(f'<h2 id="{key}">{topic}</h2><table class="opts">' + "".join(
            f'<tr><td><a href="reference/{c}.html"><code>{command_name(c)}</code></a></td><td>{title_of(c)}</td></tr>'
            for c in commands) + "</table>")
    out.append('<h2 id="alphabetical">In alphabetical order</h2><p class="index">' + " ".join(
        f'<a href="reference/{c}.html">{command_name(c)}</a>' for c in COMMANDS) + "</p>")
    return "\n".join(out)


def tutorials_index():
    out = ["<h1>Tutorials</h1>",
           "<p>Each tutorial explains an idea in plain words, runs a real Stata command and shows the output. "
           "Each one also stands alone.</p>",
           "<p><b>New to text analysis in Stata?</b> Start with <a href='tutorial-first-session.html'>Tutorial 1: Your first "
           "session</a> and read on from there.</p>",
           "<p>Prefer to try first? <a href='try.html'>Short browser exercises</a> introduce one idea each, without Stata.</p>"]
    for group, pages in SERIES:
        out.append(f'<h2 id="{group.split()[0].lower()}">{group}</h2><table><tr><th>No.</th><th>Tutorial</th><th>What you learn</th></tr>'
                   + "".join(f'<tr><td>{NUMBER[p]}</td><td><a href="{p}.html">{TITLE[p][0]}</a></td><td>{TITLE[p][1]}</td></tr>'
                             for p in pages) + "</table>")
    return "\n".join(out)


def downloads(src):
    """The do-files behind the output shown in each tutorial, one folder per tutorial, in one zip file."""
    os.makedirs(os.path.join(src, "downloads"), exist_ok=True)
    with zipfile.ZipFile(os.path.join(src, "downloads", "tx-tutorials.zip"), "w", zipfile.ZIP_DEFLATED) as z:
        for name in ORDER:
            folder = "tutorials" if name.startswith("tutorial-") else "pages"
            body = open(os.path.join(HERE, folder, name + ".html"), encoding="utf-8").read()
            files = dict.fromkeys(re.findall(r"\{\{log:(\w+)-", body))  # in order of first use, each once
            for f in files:
                path = os.path.join(HERE, "examples", f + ".do")
                if not os.path.exists(path):
                    continue
                text = re.sub(r"^\*@ .*\n", "", open(path, encoding="utf-8").read(), flags=re.M)
                needs = "Needs tx and txdata." if re.fullmatch(r"t\d\d", f) else \
                    "Needs tx, and the data files written by make_data.py and inaugural.R."
                z.writestr(f"{NUMBER[name]:02d}-{name.removeprefix('tutorial-')}/{f}.do",
                           f"* Tutorial {NUMBER[name]}: {TITLE[name][0]}. {needs}\n" + text)
        for f in ("make_data.py", "inaugural.R"):
            z.write(os.path.join(HERE, "data", f), f)


def releases():
    out = ["<h1>Release notes</h1>",
           "<p class='lead'>Every version, newest first. Announcements are on the <a href='news.html'>News</a> page; "
           "the new features, grouped by what they do, are on <a href='whats-new.html'>What's new</a>.</p>"]
    for line in open(os.path.join(REPO, "CHANGELOG.md"), encoding="utf-8").read().split("\n")[1:]:
        text = re.sub("\x60([^\x60]*)\x60", r"<code>\1</code>", html.escape(line, quote=False))
        if line.startswith("## "):
            out.append("<h2>" + text[3:].replace("[", "").replace("]", "") + "</h2>")
        elif line.startswith("### "):
            out.append("<h3>" + text[4:] + "</h3>")
        elif line.startswith("- "):
            out.append("<ul><li>" + text[2:] + "</li></ul>")
        elif line.strip():
            out.append("<p>" + text + "</p>")
    return "\n".join(out).replace("</ul>\n<ul>", "\n")


def models_table():
    """The models tx setup can download, from the list the command itself reads."""
    with open(os.path.join(REPO, "ado", "tx_models.csv"), encoding="utf-8") as f:
        models = list(csv.DictReader(f))
    what = {"embedding": "<code>tx embed</code>", "zeroshot": "<code>tx classify, categories()</code>", "classify": "<code>tx classify</code>"}
    out = ['<table><tr><th>Name</th><th>For</th><th>Languages</th><th>Size</th><th>Licence</th><th>Source</th></tr>']
    for m in models:
        e = {k: html.escape(v) for k, v in m.items()}
        url = f"https://huggingface.co/{e['repo']}/tree/{e['revision']}"
        out.append(f"<tr><td><code>{e['name']}</code></td><td>{what[m['task']]}: {e['purpose']}. {e['note']}</td>"
                   f"<td>{e['languages']}</td><td>{round(int(m['size']) / 1e6)}&nbsp;MB</td><td>{e['licence']}</td>"
                   f'<td><a href="{url}">{e["repo"]}</a></td></tr>')
    return "\n".join(out) + "</table>"


def link_commands(body, prefix, own=None):
    """Every tx command written as code leads to its reference page: "tx dtm" in <code> or <pre> becomes a link.
    Left alone: headings, links, buttons, drawings, scripts, and a command page's own command."""
    def one(m):
        name = m.group(1).split()[0]
        if name not in COMMANDS or name == own:
            return m.group(0)
        return f'<a class="cmdlink" href="{prefix}{name}.html">{m.group(0)}</a>'

    out = []
    for block in re.split(r"(<(?:script|style|svg)\b.*?</(?:script|style|svg)>|<!--.*?-->)", body, flags=re.S):
        if re.match(r"<(script|style|svg|!--)", block):
            out.append(block)
            continue
        code = skip = 0
        for i, part in enumerate(re.split(r"(<[^<>]*>)", block)):
            if i % 2:
                m = re.match(r"<(/?)(\w+)", part)
                if m and not part.endswith("/>"):
                    step, tag = -1 if m.group(1) else 1, m.group(2).lower()
                    if tag in ("code", "pre"):
                        code += step
                    elif tag in ("a", "button", "textarea", "select", "h1", "h2", "h3", "h4"):
                        skip += step
            elif code and not skip:
                part = re.sub(r"\btx (llm (?:code|extract)|[a-z]+)\b", one, part)
            out.append(part)
    return "".join(out)


def front(title, permalink, **more):
    lines = ["---", "layout: default", f'title: "{title}"', f"permalink: {permalink}"]
    lines += [f"{k}: {v}" for k, v in more.items()]
    return "\n".join(lines) + "\n---\n{% raw %}\n"


def write_sources():
    src = os.path.join(HERE, "src")
    shutil.rmtree(src, ignore_errors=True)
    shutil.copytree(os.path.join(HERE, "jekyll"), src, ignore=shutil.ignore_patterns("Gemfile*", ".bundle", "vendor"))
    os.makedirs(os.path.join(src, "reference"))
    os.makedirs(os.path.join(src, "examples"))
    for f in (glob.glob(os.path.join(HERE, "output", "*.svg")) + glob.glob(os.path.join(HERE, "output", "topicbrowser.html"))
              + glob.glob(os.path.join(HERE, "images", "*.*"))):
        shutil.copy(f, src)
    os.makedirs(os.path.join(src, "downloads"), exist_ok=True)
    for f in glob.glob(os.path.join(HERE, "downloads", "*")):
        shutil.copy(f, os.path.join(src, "downloads"))
    for f in glob.glob(os.path.join(HERE, "examples", "[a-su-z]*.do")) + glob.glob(os.path.join(HERE, "data", "make_data.py")):
        shutil.copy(f, os.path.join(src, "examples"))
    used = set()
    parents = {page[3] for page in PAGES if page[3]}
    downloads(src)
    for i, (name, title, order, parent, tab) in enumerate(PAGES):
        if name == "reference":
            body = reference_index()
        elif name == "tutorials":
            body = tutorials_index()
        elif name == "releases":
            body = releases()
        else:
            folder = "tutorials" if name.startswith("tutorial-") else "pages"
            body = open(os.path.join(HERE, folder, name + ".html"), encoding="utf-8").read()
            body = re.sub(r"\{\{log:([\w-]+)\}\}", lambda m: stata_block(m.group(1), used), body)
            body = re.sub(r"\{\{tut:([a-z-]+)\}\}", lambda m: str(NUMBER[m.group(1) if m.group(1) in NUMBER else "tutorial-" + m.group(1)]), body)
            if name in OTHER:
                body = body.replace("<h1>", f"<h1>Tutorial {NUMBER[name]}: ", 1)
            body = body.replace("{{count}}", str(len(COMMANDS)))
            body = body.replace("{{models}}", models_table())
            body = re.sub(r"\{\{svg:([\w.-]+)\|([^}]*)\}\}", lambda m: inline_svg(m.group(1), m.group(2)), body)
            left = re.findall(r"\{\{[^}]*\}\}", body)
            if left:
                sys.exit(f"{name}: unresolved {left}")
        body = re.sub(r'href="reference\.html#tx-([a-z]+)"', r'href="reference/\1.html"', body)
        if name in NUMBER:
            i_ = NUMBER[name] - 1
            step = []
            if i_ + 1 < len(ORDER):
                after = ORDER[i_ + 1]
                body += (f'<p class="whatsnext"><b>Next:</b> <a href="{after}.html">Tutorial {i_ + 2}, {TITLE[after][0]}</a>. '
                         f'{TITLE[after][1]}</p>')
            if i_:
                step.append(f'<a href="{ORDER[i_ - 1]}.html">&larr; {i_}. {TITLE[ORDER[i_ - 1]][0]}</a>')
            if i_ + 1 < len(ORDER):
                step.append(f'<a class="next" href="{ORDER[i_ + 1]}.html">{i_ + 2}. {TITLE[ORDER[i_ + 1]][0]} &rarr;</a>')
            body += '<div class="pager">' + "".join(step) + "</div>"
        more = {"nav_order": order}
        if tab:
            more["tab"] = tab
        if name == "index":
            more["home"] = "true"
        if parent:
            more["parent"] = f'"{parent}"'
        if parent == "Browser exercises":
            more["grand_parent"] = '"Teaching"'
        if parent == "News":
            more["grand_parent"] = '"Help and about"'
        if title in parents:
            more["has_children"] = "true"
            more["has_toc"] = "false"
        permalink = "/" if name == "index" else f"/{name}.html"
        body = link_commands(body, "reference/")
        open(os.path.join(src, name + ".html"), "w", encoding="utf-8").write(front(title, permalink, **more) + body + "\n{% endraw %}\n")
    for c in COMMANDS:
        head = front(command_name(c), f"/reference/{c}.html", parent='"Command reference"', nav_exclude="true", tab="reference.html")
        open(os.path.join(src, "reference", c + ".html"), "w", encoding="utf-8").write(head + link_commands(command_page(c), "", own=c) + "\n{% endraw %}\n")
    check_links(src)
    spare = {os.path.basename(f)[:-4] for f in glob.glob(os.path.join(HERE, "output", "*.txt"))} - used
    print(f"{len(PAGES)} pages and {len(COMMANDS)} command pages; {len(used)} example outputs shown"
          + (f"; not shown: {sorted(spare)}" if spare else ""))


def check_links(src):
    """Every relative link and picture must lead somewhere, anchors included."""
    pages = {os.path.relpath(f, src): open(f, encoding="utf-8").read()
             for f in glob.glob(os.path.join(src, "**", "*.html"), recursive=True) if "_includes" not in f}
    bad = []
    for name, body in pages.items():
        body = re.sub(r"<pre.*?</pre>|<script.*?</script>", "", body, flags=re.S)
        for ref in re.findall(r'(?:href|src)="([^"]+)"', body):
            if re.match(r"[a-z]+:", ref):
                continue
            path, _, anchor = ref.partition("#")
            target = os.path.normpath(os.path.join(os.path.dirname(name), path)) if path else name
            if not os.path.exists(os.path.join(src, target)):
                bad.append(f"{name}: {ref}")
            elif anchor and target in pages and f'id="{anchor}"' not in pages[target]:
                bad.append(f"{name}: {ref} (no such anchor)")
    if bad:
        sys.exit("broken links:\n" + "\n".join(bad))


def net_site():
    """The packages, as net install reads them, in site/net: https://txcommands.org/net/. Copied after Jekyll has run,
    because Jekyll would leave out every file whose name begins with an underscore."""
    net = os.path.join(HERE, "site", "net")
    for folder, to in ((REPO, net), (os.path.join(REPO, "txdata"), os.path.join(net, "txdata"))):
        files = ["stata.toc"]
        for pkg in glob.glob(os.path.join(folder, "*.pkg")):
            files.append(os.path.basename(pkg))
            for line in open(pkg, encoding="utf-8"):
                words = line.split()
                if words and words[0] in ("f", "F"):
                    files.append(words[1])
                elif words and words[0] in ("g", "G"):
                    files.append(words[2])
        for name in sorted(set(files)):
            os.makedirs(os.path.dirname(os.path.join(to, name)), exist_ok=True)
            shutil.copy(os.path.join(folder, name), os.path.join(to, name))


def jekyll(serve):
    env = dict(os.environ, BUNDLE_GEMFILE=os.path.join(HERE, "jekyll", "Gemfile"))
    if os.path.isdir(os.path.join(HERE, "vendor")):
        env["BUNDLE_PATH"] = os.path.join(HERE, "vendor")
    what = ["serve"] if serve else ["build"]
    if os.environ.get("TX_BASEURL"):  # the published site lives below a folder, the local preview does not
        what += ["--baseurl", os.environ["TX_BASEURL"]]
    subprocess.run(["bundle", "exec", "jekyll", *what, "--source", os.path.join(HERE, "src"),
                    "--destination", os.path.join(HERE, "site")], env=env, cwd=HERE, check=True)


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("--stata")
    ap.add_argument("--models")
    ap.add_argument("--only", help="run the examples of one page")
    ap.add_argument("--serve", action="store_true")
    ap.add_argument("--no-jekyll", action="store_true")
    a = ap.parse_args()
    if a.stata:
        if not a.models and not a.only:
            ap.error("--stata needs --models")
        run_examples(a.stata, a.models, a.only)
    write_sources()
    if not a.no_jekyll:
        jekyll(a.serve)
        if not a.serve:
            net_site()
