#!/usr/bin/env python3
# tools/worddiff.py - words that differ from a liblouis table's, most
# frequent first
#
# This file is part of janet-braille.
#
# janet-braille is free software; you are free to copy and/or modify
# it under the terms of the GNU General Public License (GPL) as
# published by the Free Software Foundation - version 3 or, at your
# option, any later version.
#
# janet-braille is distributed in the hope that it will be useful, but
# without any warranty; without even the implied warranty of
# merchantability or fitness for a particular purpose. See the file
# COPYING for further details.

"""Words that differ between a table and the reference in a corpus,
most frequent first. usage: worddiff.py TABLE.janet REF CORPUS [N]"""
import collections, os, subprocess, sys
table, ref, corpus = sys.argv[1:4]
n = int(sys.argv[4]) if len(sys.argv) > 4 else 60
lines = [l for l in open(corpus, encoding='utf8').read().split('\n') if l]
want = open(f'{corpus}.{os.path.basename(ref)}.ref', encoding='utf8').read().split('\n')
out = subprocess.run(['janet', 'tools/run-corpus.janet', table, corpus],
                     capture_output=True, text=True).stdout.rstrip('\n').split('\n')
c = collections.Counter()
for line, w, g in zip(lines, want, out):
    g = g.split('\t')[0]
    pw, ww, gw = line.split(' '), w.split('⠀'), g.split('⠀')
    if len(pw) == len(ww) == len(gw):
        for p, a, b in zip(pw, ww, gw):
            if a != b: c[(p, a, b)] += 1
    elif w != g:
        c[('(line)', '', '')] += 1
for (p, a, b), k in c.most_common(n):
    print(f'{k:4} {p:22} ref {a:16} got {b}')
print(sum(c.values()), 'differing words')
