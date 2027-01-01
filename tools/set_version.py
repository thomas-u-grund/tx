#!/usr/bin/env python3
"""set_version.py X.Y.Z [ddmonyyyy]: write the version into VERSION and every place that shows it."""
import datetime, glob, os, re, sys
os.chdir(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
if len(sys.argv) < 2 or not re.fullmatch(r"\d+\.\d+\.\d+", sys.argv[1]):
    sys.exit(__doc__)
new = sys.argv[1]
date = sys.argv[2] if len(sys.argv) > 2 else datetime.date.today().strftime("%d%b%Y").lower()


def change(path, pattern, repl):
    text = open(path, encoding="utf-8", newline="").read()
    out, n = re.subn(pattern, repl, text, count=1, flags=re.M)
    if not n:
        sys.exit(f"{path}: nothing matches {pattern}")
    open(path, "w", encoding="utf-8", newline="").write(out)


open("VERSION", "w").write(f"{new}\n{date}\n")
for path in glob.glob("ado/*.ado"):
    change(path, r"^\*! version \d+\.\d+\.\d+", f"*! version {new}")
change("tools/make_dialogs.py", r"^HEAD = r'''\*! version \d+\.\d+\.\d+", f"HEAD = r'''*! version {new}")
change("engine/include/tx/version.hpp", r'kVersion = "[^"]*"', f'kVersion = "{new}"')
change("tests/stata/test_install.do", r'"`r\(version\)\'" == "[^"]*"', f'"`r(version)\'" == "{new}"')
for path in glob.glob("*.pkg"):
    text = open(path, encoding="utf-8").read()
    text = re.sub(r"^d Version: .*\n|^d Distribution-Date: .*\n", "", text, flags=re.M)
    head, rest = text.split("\n", 2)[:2], text.split("\n", 2)[2]
    open(path, "w", encoding="utf-8").write("\n".join(head) + f"\nd Version: {new}\nd Distribution-Date: {date}\n" + rest)
print("version", new, date, "- now add the CHANGELOG entry and run tools/check_version.py")
