"""Prepares the training data of the English name recogniser (see models/tx_en_names_credit.txt).
Usage: python3 -I make_names_data.py UNER_DIR FEWNERD_TRAIN.parquet GEONAMES_DIR OUT_DIR      (needs pyarrow)
Writes OUT_DIR/train.iob2 (UNER four times, so that web text keeps its weight, and every fourth sentence of Few-NERD's
training set) and OUT_DIR/lists.tsv (names from the other three quarters of Few-NERD, so that the recogniser learns how
far a list can be trusted, and places from GeoNames)."""
import collections, sys, zipfile
import pyarrow.parquet as pq

uner, few, geo, out = sys.argv[1:5]
KINDS = {4: "LOC", 5: "ORG", 7: "PER"}  # Few-NERD's coarse tags
rows = pq.read_table(few, columns=["tokens", "ner_tags"]).to_pylist()
lists = collections.defaultdict(set)


def add(kind, words):
    if 0 < len(words) <= 8 and any(c.isupper() for c in words[0]):
        lists[kind].add(" ".join(words))


with open(out + "/train.iob2", "w", encoding="utf-8") as f:
    web = open(uner + "/en_ewt-ud-train.iob2", encoding="utf-8").read()
    f.write(web * 4)
    for number, s in enumerate(rows):
        words, tags = s["tokens"], s["ner_tags"]
        if number % 4 == 0:
            f.write("# text = " + " ".join(words) + "\n")
            before = 0
            for i, (w, g) in enumerate(zip(words, tags)):
                kind = KINDS.get(g)
                f.write("%d\t%s\t%s\n" % (i + 1, w, ("I-" if g == before else "B-") + kind if kind else "O"))
                before = g
            f.write("\n")
            continue
        i = 0
        while i < len(words):
            j = i + 1
            while j < len(words) and tags[j] == tags[i]:
                j += 1
            kind = KINDS.get(tags[i])
            if kind:
                add(kind, words[i:j])
                if kind == "PER" and j - i > 1:
                    add("FIRST", words[i:i + 1])
                    add("LAST", words[j - 1:j])
            i = j

with zipfile.ZipFile(geo + "/cities15000.zip") as z:
    for line in z.read("cities15000.txt").decode("utf-8").splitlines():
        add("PLACE", line.split("\t")[1].split())
for name, column in (("countryInfo.txt", 4), ("admin1.txt", 1)):
    for line in open(geo + "/" + name, encoding="utf-8"):
        if not line.startswith("#"):
            add("PLACE", line.split("\t")[column].split())
with open(out + "/lists.tsv", "w", encoding="utf-8") as f:
    for k in sorted(lists):
        f.write("".join(k + "\t" + e + "\n" for e in sorted(lists[k])))
print({k: len(v) for k, v in lists.items()})
