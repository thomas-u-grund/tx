"""Writes engine/src/emoji_en.inc from Unicode's emoji-test.txt (Unicode License v3).
    python3 -I tools/make_emoji.py path/to/emoji-test.txt
Emoji that differ only in skin tone get the plain name."""
import os
import re
import sys

names = {}
version = ""
for line in open(sys.argv[1], encoding="utf-8"):
    if line.startswith("# Version:"):
        version = line.split(":")[1].strip()
    m = re.match(r"([0-9A-F ]+); (fully-qualified|minimally-qualified|unqualified|component)\s*# \S+ E[0-9.]+ (.+)", line)
    if not m or m.group(2) == "component":
        continue
    text = "".join(chr(int(c, 16)) for c in m.group(1).split() if c != "FE0F")
    name = m.group(3).strip()
    if ": " in name:
        head, tail = name.split(": ", 1)
        kept = [t for t in tail.split(", ") if not t.endswith("skin tone")]
        name = head + (" " + " ".join(kept) if kept else "")
    name = re.sub(r"[^A-Za-z0-9 '\-]", " ", name)
    names.setdefault(text, " ".join(name.split()))

out = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "engine", "src", "emoji_en.inc")
with open(out, "w", encoding="ascii") as f:
    f.write(f"// Emoji and their names, Unicode {version} emoji-test.txt. Copyright Unicode, Inc., Unicode License v3.\n")
    f.write("// Made by tools/make_emoji.py; the variation selector U+FE0F is left out of the sequences.\n")
    for text in sorted(names):
        esc = "".join("\\%03o" % b for b in text.encode("utf-8"))
        f.write('{"%s", "%s"},\n' % (esc, names[text].replace('"', "")))
print(len(names), "emoji")
