import csv, random, re, sys
rng = random.Random(5)
rows = list(csv.DictReader(open(sys.argv[1], encoding="utf-8")))
sents = [s.strip() for r in rows for s in re.split(r"(?<=[.!?])\s+", r["speech"].replace("\n", " ")) if 3 < len(s.split()) < 60]
with open(sys.argv[2], "w", newline="", encoding="utf-8") as f:
    w = csv.writer(f)
    w.writerow(["docid", "grp", "body"])
    for i in range(100000):
        parts, n = [], 0
        while n < 90:
            s = rng.choice(sents)
            parts.append(s)
            n += len(s.split())
        w.writerow([f"d{i + 1}", i % 2, " ".join(parts)])
