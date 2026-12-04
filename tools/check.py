#!/usr/bin/env python3
# tools/check.py - check a table against a liblouis table and for round
# trips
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

"""Check a table module against a reference and for round trips.

usage: check.py TABLE.janet LIBLOUIS-TABLE CORPUS [-v N] [-b]
  LIBLOUIS-TABLE is a name on liblouis's path, or a path to one
  -v N  show N lines that differ from the reference
  -b    also show round-trip failures

The reference translations are cached beside the corpus as
CORPUS.<table>.ref, so liblouis is needed only the first time.
"""
import os, subprocess, sys
table, ref, corpus = sys.argv[1:4]
show = int(sys.argv[sys.argv.index('-v') + 1]) if '-v' in sys.argv else 0
lines = [l for l in open(corpus, encoding='utf8').read().split('\n') if l]
cache = f'{corpus}.{os.path.basename(ref)}.ref'
if os.path.exists(cache):
    want = open(cache, encoding='utf8').read().split('\n')[:len(lines)]
else:
    import louis
    want = [louis.translate([ref], l, mode=louis.dotsIO | louis.ucBrl)[0] for l in lines]
    open(cache, 'w', encoding='utf8').write('\n'.join(want))
p = subprocess.run(['janet', 'tools/run-corpus.janet', table, corpus],
                   capture_output=True, text=True)
if p.stderr.strip():
    print(p.stderr.strip()[:2000])
out = p.stdout.rstrip('\n').split('\n')
def plain(t):
    # Braille can't tell curly quotes from straight ones.
    return t.translate(str.maketrans('“”‘’', '""\'\''))
same = trip = 0
shown = 0
for line, w, got in zip(lines, want, out):
    braille, back = (got.split('\t') + [''])[:2]
    same += braille == w
    trip += plain(back) == plain(line)
    if braille != w and shown < show:
        shown += 1
        print(f'{line}\n  ref {w}\n  got {braille}')
    if '-b' in sys.argv and plain(back) != plain(line):
        print(f'  round trip {line!r} -> {back!r}')
n = len(lines)
print(f'{os.path.basename(corpus)}: {n} lines  same as {os.path.basename(ref)} {same} ({100*same/n:.1f}%)'
      f'  round trip {trip} ({100*trip/n:.1f}%)')
