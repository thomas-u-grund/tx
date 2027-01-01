#!/usr/bin/env python3
"""check_version.py: every display of the version agrees with VERSION, and every packaged file exists (exit 1 if not).
--binaries also requires the plugins, which only the GitHub build puts there for all platforms."""
import glob, os, re, sys
os.chdir(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
ver, date = open("VERSION").read().split()[:2]
bad = []


def need(path, pattern, what):
    if not re.search(pattern, open(path, encoding="utf-8").read(), flags=re.M):
        bad.append(f"{path}: {what}")


for path in glob.glob("ado/*.ado"):
    need(path, r"\A\*! version %s\b" % re.escape(ver), "first line")
need("engine/include/tx/version.hpp", r'kVersion = "%s"' % re.escape(ver), "kVersion")
need("tests/stata/test_install.do", r'== "%s"' % re.escape(ver), "test_install")
for path in glob.glob("*.pkg"):
    need(path, r"^d Version: %s$" % re.escape(ver), "Version")
    need(path, r"^d Distribution-Date: %s$" % date, "Distribution-Date")
    for line in open(path, encoding="utf-8"):
        part = line.split()
        if not part or part[0] not in ("f", "F", "g", "G"):
            continue
        name = part[2] if part[0] in ("g", "G") else part[1]
        binary = name.startswith("plugins/")
        if not os.path.exists(name) and (not binary or "--binaries" in sys.argv):
            bad.append(f"{path}: missing file {name}")
need("CHANGELOG.md", r"^## \[%s\]" % re.escape(ver), "CHANGELOG entry")
if bad:
    print("\n".join(bad))
    sys.exit(1)
print("version display consistent:", ver, date)
