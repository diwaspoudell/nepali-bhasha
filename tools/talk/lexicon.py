"""lexicon.py <corpus.parquet> <words.json>: counts the words of a Nepali text collection, for check.py to tell real words from invented ones.
Tried with the first file of IRIISNEPAL/Nepali-Text-Corpus (MIT). It's news, so spoken forms are rare in it: words.py makes those."""
import collections, json, re, sys, time
import pyarrow.parquet as pq

f = pq.ParquetFile(sys.argv[1]); c = collections.Counter(); t = time.time(); W = re.compile(r"[\u0900-\u0963\u0970-\u097f\u200d\u200c]+")
for b in f.iter_batches(2000):
    col = next(x for x in b.schema.names if "rticle" in x or "text" in x.lower())
    for s in b.column(col).to_pylist():
        if s: c.update(W.findall(s))
    if time.time() - t > 75: break
json.dump({w: v for w, v in c.items() if v >= 3}, open(sys.argv[2], "w"), ensure_ascii=False); print(len(c), "words")
