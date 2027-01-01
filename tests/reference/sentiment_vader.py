# tx sentiment, whole, against vaderSentiment.   python sentiment_vader.py <repo> <stata> <work folder> <texts file>
# tx differs on purpose for drawn-out words, some emoji and some emoticons (see help tx sentiment): leave those out
# of the texts file.
# <texts file>: one text per line. Needs vaderSentiment 3.3.2 (MIT).
import random, subprocess, sys
from vaderSentiment.vaderSentiment import SentimentIntensityAnalyzer, BOOSTER_DICT, NEGATE, SPECIAL_CASES

repo, stata, work, source = sys.argv[1:5]
an = SentimentIntensityAnalyzer()
texts = [l.rstrip("\n") for l in open(source, encoding="utf-8") if l.strip()]
# random word strings that exercise the rules far more often than real text does
rng = random.Random(3)
pool = (list(an.lexicon)[::40] + list(BOOSTER_DICT) + NEGATE + " ".join(SPECIAL_CASES).split() + ["broken", "heart", "beating"] +
        ["but", "least", "at", "very", "no", "or", "nor", "so", "this", "without", "doubt", "never", "kind", "of",
         "!", "?", ":)", ":(", "the", "a", "GOOD", "BAD", "VERY", "good", "bad", chr(0x1F600), chr(0x1F602)] * 6)
for i in range(20000):
    words = [rng.choice(pool) for _ in range(rng.randint(1, 14))]
    words = [w.upper() if rng.random() < 0.08 else w for w in words]
    texts.append(" ".join(words) + rng.choice(["", ".", "!", "!!!", "??", "?!"]))
texts = [t.replace(chr(0x2019), "'").replace('"', "'").replace("\t", " ") for t in texts]
texts = [t for t in texts if len(t.encode()) <= 2045]

with open(work + "/texts.tsv", "w", encoding="utf-8") as f:
    f.write("body\n" + "\n".join(texts) + "\n")
do = ["clear all", "set more off", f'adopath ++ "{repo}/ado"', f'adopath ++ "{repo}/plugins/macos"',
      f'import delimited using "{work}/texts.tsv", delimiter(tab) varnames(1) stringcols(1) bindquote(nobind) stripquotes(no) encoding(utf-8) clear',
      "tx sentiment body, whole", "format sent_* %24.17g",
      f'export delimited sent_* using "{work}/out.csv", replace datafmt', "exit, clear STATA"]
open(work + "/run.do", "w").write("\n".join(do) + "\n")
subprocess.run([stata, "-b", "do", "run.do"], cwd=work, check=False)
rows = [l.strip().split(",") for l in open(work + "/out.csv")][1:]
assert len(rows) == len(texts), (len(rows), len(texts))
bad = []
for t, r in zip(texts, rows):
    want = an.polarity_scores(t)
    got = dict(zip(["compound", "pos", "neu", "neg"], (float(x) if x not in ("", ".") else 0.0 for x in r)))
    tolerance = {"compound": 5.0001e-5, "pos": 5.0001e-4, "neu": 5.0001e-4, "neg": 5.0001e-4}
    if any(abs(got[k] - want[k]) > tolerance[k] for k in tolerance):
        bad.append((t, want, got))
print(f"texts {len(texts)}, differing beyond vaderSentiment's rounding: {len(bad)}")
for b in bad[:8]:
    print(repr(b[0]), b[1], {k: round(v, 4) for k, v in b[2].items()})
