#!/usr/bin/env python3
# tools/backdiff.py - words that don't survive a round trip, most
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

"""Words that don't survive a round trip, most frequent first.
usage: backdiff.py TABLE.janet CORPUS [N]"""
import collections, subprocess, sys
table, corpus = sys.argv[1:3]
n = int(sys.argv[3]) if len(sys.argv) > 3 else 60
lines = [l for l in open(corpus, encoding='utf8').read().split('\n') if l]
out = subprocess.run(['janet', 'tools/run-corpus.janet', table, corpus],
                     capture_output=True, text=True).stdout.rstrip('\n').split('\n')
def plain(t):
    return t.translate(str.maketrans('“”‘’', '""\'\''))
c = collections.Counter()
for line, g in zip(lines, out):
    br, back = (g.split('\t') + [''])[:2]
    line, back = plain(line), plain(back)
    pw, bw, brw = line.split(' '), back.split(' '), br.split('⠀')
    if len(pw) == len(bw) == len(brw):
        for p, b, x in zip(pw, bw, brw):
            if p != b: c[(p, b, x)] += 1
    elif back != line:
        c[('(line)', '', '')] += 1
for (p, b, x), k in c.most_common(n):
    print(f'{k:4} {p:20} -> {b:20} {x}')
print(sum(c.values()), 'words')
