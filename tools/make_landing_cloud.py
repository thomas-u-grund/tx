#!/usr/bin/env python3
"""The comparison cloud of the landing page: the tutorial's graph in green and grey, without the boxes round the two
names (they would stand still while the words fly into place). Writes website/output/land-cloud.svg."""
import os, re

out = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "website", "output")
svg = open(os.path.join(out, "t16-cloud.svg"), encoding="utf-8").read()
svg = re.sub(r'[ \t]*<use [^>]*style="fill:none;stroke:#(3B5BDB|D6336C)[^>]*/>\n', "", svg, flags=re.I)
svg = re.sub("#3B5BDB", "#0B5D1E", svg, flags=re.I)
svg = re.sub("#D6336C", "#74747E", svg, flags=re.I)
open(os.path.join(out, "land-cloud.svg"), "w", encoding="utf-8").write(svg)
