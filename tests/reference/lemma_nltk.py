# Base forms against NLTK's morphy on WordNet 3.0, per part of speech, for every word of a list.
#   python3 lemma_nltk.py <WordNet-3.0/dict> <dump_lemmas binary> <words.txt>
import os, shutil, subprocess, sys, tempfile
import nltk
from nltk.corpus.reader.wordnet import WordNetCorpusReader

source, dump, words = sys.argv[1:]
root = tempfile.mkdtemp()
shutil.copytree(source, root + "/wordnet")
class Reader(WordNetCorpusReader):
    def map_wn(self, *args):  # a mapping between WordNet versions, not needed here
        return None


wn = Reader(root + "/wordnet", None)
forms = [w for w in open(words).read().split()]
mine = subprocess.run([dump], input="\n".join(forms), capture_output=True, text=True, check=True).stdout.split("\n")
differ = []
for word, line in zip(forms, mine):
    got = [set(x.split()) for x in line.split("|")]
    for i, pos in enumerate("nvar"):
        ref = {f for f in wn._morphy(word, pos) if f.replace("-", "").isalpha()}
        if got[i] != ref:
            differ.append((word, pos, sorted(got[i]), sorted(ref)))
print(f"{len(forms)} words, {4 * len(forms)} word and part of speech pairs, {len(differ)} differ (NLTK {nltk.__version__})")
for d in differ[:15]:
    print("  ", d)
shutil.rmtree(root)
