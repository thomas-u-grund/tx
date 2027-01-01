# NLTK's averaged perceptron trained and tested on the same files as tx tagger.
import random, sys
from nltk.tag.perceptron import PerceptronTagger


def read(path):
    sentences, s = [], []
    with open(path, encoding="utf-8") as f:
        for line in f:
            p = line.rstrip("\n").split("\t")
            if len(p) == 10 and p[0].isdigit():
                s.append((p[1], p[3]))
            elif not line.strip() and s:
                sentences.append(s)
                s = []
    return sentences + ([s] if s else [])


random.seed(1)
tagger = PerceptronTagger(load=False)
tagger.train(read(sys.argv[1] + "/train.conllu"), nr_iter=8)
right = total = 0
for s in read(sys.argv[1] + "/test.conllu"):
    for (_, gold), (_, said) in zip(s, tagger.tag([w for w, _ in s])):
        right += gold == said
        total += 1
print(f"{right / total:.4f}")
