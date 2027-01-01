# Writes engine/src/wordnet_en.inc from the dict folder of Princeton WordNet 3.0 (see third_party/wordnet/LICENSE):
#   python3 make_lemmas.py <WordNet-3.0/dict> <wordnet_en.inc>
import re
import sys

source, target = sys.argv[1], sys.argv[2]
POS = ["noun", "verb", "adj", "adv"]
plain = re.compile(r"[a-z]+(?:-[a-z]+)*\Z")

mask, count = {}, {}
for p, pos in enumerate(POS):
    with open(f"{source}/index.{pos}", encoding="latin-1") as f:
        for line in f:
            word = line.split(" ", 1)[0]
            if not line.startswith(" ") and plain.match(word):
                mask[word] = mask.get(word, 0) | 1 << p
# sense key lemma%ss_type:..., ss_type 1 noun, 2 verb, 3 adjective, 4 adverb, 5 adjective satellite
with open(f"{source}/cntlist.rev", encoding="latin-1") as f:
    for line in f:
        key, _, n = line.split()
        lemma, rest = key.split("%", 1)
        p = {"1": 0, "2": 1, "3": 2, "4": 3, "5": 2}[rest[0]]
        if lemma in mask:
            count.setdefault(lemma, [0, 0, 0, 0])[p] += int(n)
exceptions = []
for p, pos in enumerate(POS):
    with open(f"{source}/{pos}.exc", encoding="latin-1") as f:
        for line in f:
            form, *bases = line.split()
            if plain.match(form):
                exceptions.extend((form, p, b) for b in bases if plain.match(b))

with open(target, "w", encoding="ascii") as f:
    f.write("// Made by tools/make_lemmas.py from WordNet 3.0, Copyright 2006 by Princeton University.\n")
    f.write("// Licence: third_party/wordnet/LICENSE. Do not edit.\n")
    f.write("static const WordnetWord kWords[] = {\n")
    for word in sorted(mask):
        c = [min(x, 65535) for x in count.get(word, [0, 0, 0, 0])]
        f.write(f'{{"{word}",{mask[word]},{{{c[0]},{c[1]},{c[2]},{c[3]}}}}},\n')
    f.write("};\nstatic const WordnetException kExceptions[] = {\n")
    for form, p, base in sorted(exceptions):
        f.write(f'{{"{form}","{base}",{p}}},\n')
    f.write("};\n")
