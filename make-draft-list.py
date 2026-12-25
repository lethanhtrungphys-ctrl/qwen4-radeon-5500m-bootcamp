"""Token ids to draft first, for a language the built-in list leaves out.
python make-draft-list.py tokenizer.json big-text.txt > mtp-list.txt"""
import collections
import sys

from tokenizers import Tokenizer

tok = Tokenizer.from_file(sys.argv[1])
uses = collections.Counter()
with open(sys.argv[2], encoding="utf-8") as f:
    for line in f:
        uses.update(tok.encode(line).ids)
for i, _ in uses.most_common(10000):
    print(i)
