# Example data of the website. Everything except the inaugural addresses is invented or simulated.
#   python make_data.py <output folder>
import csv, os, random, sys

out = sys.argv[1]
os.makedirs(out + "/letters", exist_ok=True)


def save(name, header, rows):
    with open(f"{out}/{name}", "w", newline="", encoding="utf-8") as f:
        w = csv.writer(f)
        w.writerow(header)
        w.writerows(rows)


# 1. invented product reviews
reviews = [
    ("Kettle", 5, "Absolutely wonderful kettle. It boils fast and looks great on the counter!"),
    ("Kettle", 1, "Stopped working after two weeks. A complete waste of money."),
    ("Kettle", 3, "The box contains the kettle, a manual and a spare filter."),
    ("Kettle", 4, "Good value and the delivery was quick."),
    ("Kettle", 2, "Not very happy. The lid is loose and the handle gets hot."),
    ("Lamp", 5, "I love this lamp. The light is warm and soft."),
    ("Lamp", 4, "Not bad at all, rather pleased with it."),
    ("Lamp", 1, "Terrible. It arrived broken and nobody answered my emails."),
    ("Lamp", 2, "I expected more; the switch feels cheap."),
    ("Lamp", 3, "It arrived on Tuesday. I have not used it yet."),
    ("Chair", 5, "Very comfortable chair, the best purchase I made this year."),
    ("Chair", 1, "The screws were missing and support was rude. Awful experience."),
    ("Chair", 4, "Sturdy and easy to assemble. Happy with it."),
    ("Chair", 2, "It squeaks constantly. Annoying!"),
    ("Chair", 3, "The seat is 45 cm high and the fabric is grey."),
]
save("reviews.csv", ["id", "product", "stars", "review"], [(i + 1,) + r for i, r in enumerate(reviews)])

# 2. invented public comments, some copied from a campaign template
template = ("I am writing to oppose the plan to close the public library on Mill Street. The library is the only "
            "quiet place where children in our neighbourhood can study after school and I urge the council to keep it open.")
own = [
    "Please keep the library. My daughter learned to read there and the staff know every child by name.",
    "Closing the branch saves very little money. Cut the consultancy budget first.",
    "I support the closure. Very few people use the building and the money is better spent on road repairs.",
    "The nearest other library is two bus rides away, which is too far for older residents like me.",
    "Sell the building and put the money into the new sports centre, which far more people would use.",
    "A library is more than books. It is heating, internet and help with forms for people who have neither.",
    "Road repairs matter more to me than a half empty reading room.",
    "Could the council share the building with the health clinic instead of closing it?",
]
rows = [template, template.replace("I urge", "I strongly urge"), template, template + " Thank you for reading this."] + own
rows.insert(6, template.replace("children", "young people"))
rows.insert(9, template)
save("comments.csv", ["id", "comment"], [(i + 1, t) for i, t in enumerate(rows)])

# 3. simulated customer messages: premium customers word their complaints politely
rng = random.Random(20261226)
blunt = ["The app keeps crashing.", "My order arrived broken.", "I want a refund.", "This is terrible service.",
         "The update is useless.", "I was charged twice and I am angry.", "Nothing works since Monday."]
polite = ["I had hoped the sync would work by now.", "Could you look at why my invoice shows two payments?",
          "The export has not finished since Monday.", "I am still waiting for the replacement.",
          "It would be lovely if the app stayed open for more than a minute.", "This is not quite what was promised.",
          "My order has not reached me yet."]
fine = ["How do I change my address?", "Thanks for the quick reply.", "Please send me a copy of last month's invoice.",
        "Can I add a second user to my account?", "The new design looks nice.", "What are your opening hours?"]
tricky = ["No problem at all, the broken link is fixed now, thank you.", "I asked for a refund by mistake, please ignore it.",
          "My old phone is useless but your app runs well on the new one."]
opening = ["Hello.", "Hi there.", "Good morning.", "Dear team,", "Hi,", "Good evening."]
closing = ["Regards.", "Thanks.", "Best wishes.", "Kind regards.", "Cheers.", ""]
rows = []
for i in range(1, 2001):
    premium = rng.random() < 0.4
    complaint = rng.random() < (0.50 if premium else 0.35)
    if complaint:
        pool = polite if rng.random() < (0.75 if premium else 0.15) else blunt
    else:
        pool = tricky if rng.random() < 0.08 else fine
    text = " ".join(x for x in (rng.choice(opening), rng.choice(pool), rng.choice(closing)) if x)
    rows.append((i, int(premium), rng.randint(1, 60), text, int(complaint)))
save("messages.csv", ["id", "premium", "months", "message", "truth"], rows)

words = ["refund", "broken", "crash*", "terrible", "useless", "angry", "nothing works", "charged twice"]
# 5. invented statements in a debate on energy policy
positions = {"Greens": (1, 0, 1), "Climate Alliance": (1, 0, 1), "Science Council": (1, 1, 1),
             "Miners' Union": (0, 1, 0), "Coal Lobby": (0, 1, 0), "Liberals": (1, 1, 0)}
claims = ("carbon price", "coal jobs first", "faster wind expansion")
talk = random.Random(5)
statements = []
for k in range(90):
    who = talk.choice(sorted(positions))
    what = talk.randrange(3)
    statements.append((who, claims[what], positions[who][what], 2020 + k // 45))
save("statements.csv", ["actor", "claim", "agrees", "year"], statements)

# 4. two invented answers in JSON lines
with open(f"{out}/answers.jsonl", "w", encoding="utf-8") as f:
    f.write('{"id": 1, "group": "control", "answer": "I \\"mostly\\" agree."}\n')
    f.write('{"id": 2, "group": "treated", "answer": "Not at all.\\nIt went too far."}\n')

with open(f"{out}/complaint.csv", "w") as f:
    f.write("".join(f"complaint,{w}\n" for w in words))
with open(f"{out}/topics.csv", "w") as f:
    for cat, ws in {"economy": "tax* econom* job* trade debt budget*", "war": "war wars armed army military enemy enem*",
                    "freedom": "freedom free liberty liberties"}.items():
        f.write("".join(f"{cat},{w}\n" for w in ws.split()))
with open(f"{out}/tone.txt", "w") as f:
    f.write("""Code the overall tone of a short product review.

positive: the writer is satisfied with the product overall.
negative: the writer is dissatisfied overall.
neutral: the writer only states facts and gives no judgement.

Judge what the writer thinks of the product, not of the delivery alone.
""")
for name, text in {"anna": "Dear council,\nthe park lights have been off for a month.\nPlease repair them.",
                   "ben": "To whom it may concern: the new bus timetable is a real improvement. Thank you.",
                   "chris": "Hello, when will the swimming pool reopen? My children ask every day."}.items():
    with open(f"{out}/letters/{name}.txt", "w") as f:
        f.write(text + "\n")

# two short PDF files, made with macOS's cupsfilter
if os.path.exists("/usr/sbin/cupsfilter"):
    import subprocess
    os.makedirs(f"{out}/minutes", exist_ok=True)
    for name, text in {"march": "Minutes of the March meeting.\nThe council voted to keep the library open on Saturdays.",
                       "april": "Minutes of the April meeting.\nThe park lights will be repaired before the summer."}.items():
        with open(f"{out}/minutes/{name}.txt", "w") as f:
            f.write(text + "\n")
        with open(f"{out}/minutes/{name}.pdf", "wb") as f:
            subprocess.run(["/usr/sbin/cupsfilter", f"{out}/minutes/{name}.txt"], stdout=f, stderr=subprocess.DEVNULL, check=True)

# residents' comments on four subjects, for tx topics
subjects = [
    (["The road outside our house", "The junction by the school", "The pavement on our street", "The cycle lane", "The car park entrance"],
     ["is full of potholes", "floods after every rain", "has a broken surface", "is dangerous for drivers", "still has not been repaired"]),
    (["The library", "The reading room", "Our local library branch", "The book lending desk", "The library website"],
     ["closes far too early", "has very few new books", "is a wonderful place to study", "needs more computers", "should open on Sundays"]),
    (["The park", "The playground", "The green by the river", "The dog walking area", "The football pitch"],
     ["is covered in litter", "has lovely new trees", "needs more benches", "has broken swings", "is badly lit at night"]),
    (["The bus", "The number 12 service", "The bus stop", "The new timetable", "The evening bus"],
     ["never arrives on time", "is always overcrowded", "has been cut back", "costs too much", "does not reach the hospital"]),
]
ends = ["", " and nobody answers our letters", " and it has been like this for months", " which the council should look at",
        " especially for older people", " as my neighbours also say"]
comments = []
for who, what in subjects:
    pairs = [(a, b) for a in who for b in what]
    rng.shuffle(pairs)
    comments += [f"{a} {b}{ends[k % len(ends)]}." for k, (a, b) in enumerate((pairs + pairs)[:30])]
comments = list(dict.fromkeys(comments))
rng.shuffle(comments)
save("residents.csv", ["id", "comment"], [(i, c) for i, c in enumerate(comments, 1)])
