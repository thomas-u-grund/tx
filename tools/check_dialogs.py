#!/usr/bin/env python3
"""check_dialogs.py: every option a dialog writes must be one its command knows (exit 1 if not)."""
import glob, os, re, sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import make_dialogs as m

ADO = m.ADO


def read(name):
    path = os.path.join(ADO, name)
    return open(path, encoding="utf-8").read() if os.path.exists(path) else ""


def syntax_options(source):
    """The option names of every syntax line: what follows the comma, without the arguments."""
    source = re.sub(r"///.*\n\s*", " ", source)
    names = set()
    for line in re.findall(r"^\s*syntax\b(.*)$", source, re.M):
        depth, rest = 0, None
        for i, c in enumerate(line):
            depth += c in "(["
            depth -= c in ")]"
            if c == "," and (depth == 0 or (depth == 1 and line[:i].rstrip().endswith("["))):
                rest = line[i + 1:]
                break
        if rest is None:
            continue
        while re.search(r"\([^()]*\)", rest):
            rest = re.sub(r"\([^()]*\)", " ", rest)
        names |= {w.lower() for w in re.findall(r"\*|[A-Za-z_]+", rest)}
    return names


strict = []
for x in m.D:
    base = x["command"].split()[1]
    names = syntax_options(read("tx_%s.ado" % base) + "\n" + read("_tx_%s.ado" % base) + "\n" + (read("_tx_discourse_page.ado") if base == "discourse" else ""))
    if "*" in names:
        for extra in ("_tx_options.ado", "tx_token.ado", "_tx_stm.ado", "_tx_lda.ado", "tx_stm.ado"):
            names |= syntax_options(read(extra))
    for field in x["fields"] + x["more"]:
        option = m.parse(field)[1]
        if option and option != "using" and option.lower() not in names and names:
            strict.append("%s: %s" % (x["name"], option))

bad = []
shared = read("_tx_options.ado")
for x in m.D:
    base = x["command"].split()[1]
    source = read("tx_%s.ado" % base) + read("_tx_%s.ado" % base) + read("tx_%s.sthlp" % base) + shared + read("tx_token.sthlp")
    if base in ("lda", "stm", "ppi", "dsl"):
        source += read("_tx_stm.ado") + read("_tx_lda.ado") + read("tx_%s.ado" % ("ppi" if base == "dsl" else base))
    known = {w.lower() for w in re.findall(r"[A-Za-z_]+", source.replace("{opt ", " ").replace(":", ""))}
    for field in x["fields"] + x["more"]:
        option = m.parse(field)[1]
        if option and option != "using" and option.lower() not in known:
            bad.append("%s: %s" % (x["name"], option))
    if not os.path.exists(os.path.join(ADO, "tx_%s.ado" % base)):
        bad.append("%s: no command %s" % (x["name"], base))
have = {os.path.basename(p)[3:-4] for p in glob.glob(os.path.join(ADO, "tx_*.ado"))}
missing = have - {x["command"].split()[1] for x in m.D} - {"gleanly", "menu", "version"}
bad += ["no dialog for tx " + c for c in sorted(missing)]
bad += ["not in a syntax line: " + s for s in strict]
# every list of choices holds exactly the values its command accepts, read from the command's own checks
def accepted(file, pattern):
    found = re.search(pattern, read(file), re.M)
    if not found:
        return None
    text = found.group(1)
    if "\x60languages'" in text or not text:
        return None
    return set(re.findall(r"[A-Za-z0-9_-]+", text))


LANGUAGES = accepted("_tx_options.ado", r"local languages (.*)$")
INLIST = lambda option: r'!inlist\("\x60%s\'", (.*)\)\s*[{&|]' % option
CHOICES = {
    ("setup", ""): lambda: {row["name"] for row in m.MODELS},
    ("webuse", ""): lambda: accepted("tx_webuse.ado", r"local names (.*)$"),
    ("reshape", "unit"): lambda: accepted("tx_reshape.ado", r"local units (.*)$"),
    ("exercise", "type"): lambda: accepted("tx_exercise.ado", INLIST("type")),
    ("freq", "sort"): lambda: accepted("tx_freq.ado", INLIST("sort")),
    ("keyness", "measure"): lambda: accepted("tx_keyness.ado", INLIST("measure")),
    ("sim", "weighting"): lambda: accepted("tx_sim.ado", r"weighting\(\) takes (.*)\"$") - {"or"},
    ("sim", "measure"): lambda: accepted("tx_sim.ado", r"!\x60distance' & " + INLIST("measure")) | accepted("tx_sim.ado", r'local distance = inlist\("\x60measure\'", (.*)\)$'),
    ("strdist", "method"): lambda: accepted("tx_strdist.ado", r"local methods (.*)$"),
    ("lda", "method"): lambda: accepted("_tx_stm.ado", INLIST("method")) | {"biterm", "seeded", "keyword"},
    ("stm", "gammaprior"): lambda: accepted("_tx_stm.ado", INLIST("gammaprior")),
    ("stm", "init"): lambda: accepted("_tx_stm.ado", r"local inits (.*)$"),
    ("stm", "kappa"): lambda: accepted("_tx_stm.ado", INLIST("kappa")),
    ("lsa", "weighting"): lambda: accepted("tx_lsa.ado", INLIST("weighting")),
    ("train", "method"): lambda: accepted("tx_train.ado", INLIST("method")),
    ("train", "weighting"): lambda: accepted("tx_train.ado", INLIST("weighting")),
    ("map", "method"): lambda: accepted("tx_map.ado", INLIST("method")),
    ("discourse", "network"): lambda: accepted("tx_discourse.ado", INLIST("network")),
    ("discourse", "nodes"): lambda: accepted("tx_discourse.ado", INLIST("nodes")),
    ("discourse", "normalize"): lambda: accepted("tx_discourse.ado", INLIST("normalize")),
    ("embed", "truncation"): lambda: accepted("tx_embed.ado", INLIST("truncation")),
    ("classify", "truncation"): lambda: accepted("tx_classify.ado", INLIST("truncation")),
    ("plot_wordtree", "side"): lambda: accepted("tx_plot.ado", INLIST("side")),
    ("explain", "method"): lambda: accepted("tx_explain.ado", INLIST("method")),
    ("topics", "truncation"): lambda: accepted("tx_topics.ado", INLIST("truncation")),
    ("llm_code", "provider"): lambda: accepted("tx_llm.ado", INLIST("provider")),
    ("llm_extract", "provider"): lambda: accepted("tx_llm.ado", INLIST("provider")),
}
for x in m.D:
    for field in x["fields"] + x["more"]:
        label, option, kind, need = m.parse(field)
        if not kind.startswith("c:"):
            continue
        offered = set(kind[2:].split(","))
        if option in ("numbers", "urls"):
            allowed = {"keep", "drop"}
        elif option == "hyphens":
            allowed = accepted("_tx_options.ado", INLIST("hyphens"))
        elif option == "language":
            allowed = LANGUAGES
        elif option == "stopwords":
            allowed = LANGUAGES | {"none"}
        elif (x["name"], option) in CHOICES:
            allowed = CHOICES[(x["name"], option)]()
        else:
            bad.append("%s: %s() has no check of its values" % (x["name"], option or "the argument"))
            continue
        if offered != allowed:
            bad.append("%s: %s() offers %s but not %s" % (x["name"], option or "the argument",
                                                           sorted(offered - allowed), sorted(allowed - offered)))

print("\n".join(bad) if bad else "every dialog option is known to its command")
sys.exit(1 if bad else 0)
