# Writes engine/src/words_en.inc from SCOWL (Spell Checker Oriented Word Lists, see third_party/scowl/Copyright): the
# English, American, British and Canadian words up to size 60, each with the smallest size that lists it.
#   python3 make_spelling.py <scowl/final> <words_en.inc>
import os
import re
import sys

source, target = sys.argv[1], sys.argv[2]
name = re.compile(r"(english|american|british|british_z|canadian)-(words|upper|proper-names|contractions)\.(\d+)\Z")
plain = re.compile(r"[a-z]+(?:'[a-z]+)?\Z")
size = {}
for f in sorted(os.listdir(source)):
    m = name.match(f)
    if not m or int(m.group(3)) > 60:
        continue
    with open(os.path.join(source, f), encoding="latin-1") as words:
        for line in words:
            w = line.strip().lower()
            if plain.match(w):
                size[w] = min(size.get(w, 99), int(m.group(3)))
with open(target, "w", encoding="ascii") as f:
    f.write("// Made by tools/make_spelling.py from SCOWL 2020.12.07, Copyright 2000-2018 by Kevin Atkinson.\n")
    f.write("// Licence: third_party/scowl/Copyright. Do not edit.\n")
    f.write("static const std::pair<const char*, unsigned char> kListed[] = {\n")
    for w in sorted(size):
        f.write(f'{{"{w}",{size[w]}}},\n')
    f.write("};\n")
