#!/usr/bin/env python3
"""For lines that differ from the reference, show where they first diverge,
grouped by the braille around that point. usage: linediff.py TABLE REF CORPUS [N]"""
import collections, os, subprocess, sys
table, ref, corpus = sys.argv[1:4]
n = int(sys.argv[4]) if len(sys.argv) > 4 else 40
lines = [l for l in open(corpus, encoding='utf8').read().split('\n') if l]
want = open(f'{corpus}.{os.path.basename(ref)}.ref', encoding='utf8').read().split('\n')
out = subprocess.run(['janet', 'test/run-corpus.janet', table, corpus],
                     capture_output=True, text=True).stdout.rstrip('\n').split('\n')
c = collections.Counter(); ex = {}
for line, w, g in zip(lines, want, out):
    g = g.split('\t')[0]
    if w == g: continue
    i = 0
    while i < min(len(w), len(g)) and w[i] == g[i]: i += 1
    key = (w[max(0, i-3):i+4], g[max(0, i-3):i+4])
    c[key] += 1; ex.setdefault(key, line)
for (a, b), k in c.most_common(n):
    print(f'{k:4} ref {a:8} got {b:8}  {ex[(a, b)][:90]}')
