#!/usr/bin/env python3
# tools/check-search.py - round trips of a corpus by back-search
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

"""Round trips by search: back-translate each reference line and compare
with the print. usage: check-search.py TABLE CORPUS [LEXICON] [-v N]
The braille is the table's own forward translation."""
import subprocess, sys, time
args = [a for a in sys.argv[1:] if not a.startswith('-')]
table, corpus = args[:2]
lex = args[2] if len(args) > 2 and not args[2].isdigit() else None
show = int(sys.argv[sys.argv.index('-v') + 1]) if '-v' in sys.argv else 0
lines = [l for l in open(corpus, encoding='utf8').read().split('\n') if l]
# Braille can't tell curly quotes from straight ones, nor -- from —.
plain = lambda t: t.translate(str.maketrans('“”‘’', '""\'\'')).replace('—', '--')
t0 = time.time()
cmd = ['janet', 'tools/run-search.janet', table, corpus] + ([lex] if lex else [])
p = subprocess.run(cmd, capture_output=True, text=True)
if p.stderr.strip(): print(p.stderr[-1500:])
out = p.stdout.rstrip('\n').split('\n')
ok = 0; shown = 0; words = wok = 0
for line, got in zip(lines, out):
    good = plain(got) == plain(line)
    ok += good
    a, b = plain(line).split(' '), plain(got).split(' ')
    words += len(a); wok += sum(1 for x, y in zip(a, b) if x == y) if len(a) == len(b) else 0
    if not good and shown < show:
        shown += 1; print(f'  {line}\n  -> {got}')
n = len(lines)
print(f'{corpus.split("/")[-1]}: {n} lines, lexicon {"yes" if lex else "no"}: '
      f'{ok} lines exact ({100*ok/n:.1f}%), words {100*wok/words:.1f}%, {1000*(time.time()-t0)/n:.0f} ms/line')
