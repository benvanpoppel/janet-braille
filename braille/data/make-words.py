#!/usr/bin/env python3
# braille/data/make-words.py - make the default word list from SCOWL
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

"""Make words-en-au.tsv, the word list back-search uses by default, from
SCOWL / the English Speller Database (https://github.com/en-wl/wordlist).

usage: make-words.py SCOWL-DIR > words-en-au.tsv

SCOWL-DIR is a checkout with scowl.db built (run make there). Each word
gets a cost by the smallest SCOWL size that has it: 35 -> 0, 50 -> 1,
60 -> 2, 70 -> 3. A name (a word SCOWL only has capitalised) costs at
least 4, so that "in a" isn't read as Ina. Australian spelling,
abbreviations left out, accents removed.
"""
import subprocess, sys
scowl = sys.argv[1]
costs = {}
for size, cost in [(35, 0), (50, 1), (60, 2), (70, 3)]:
    out = subprocess.run(['./scowl', 'word-list', str(size), 'D', '1', '--regions', 'AU',
                          '--wo-poses=abbr', '--categories=', '--deaccent'],
                         cwd=scowl, capture_output=True, text=True, check=True).stdout
    for w in out.split('\n'):
        w = w.strip()
        if not w or ' ' in w:
            continue
        k = w.lower()
        c = cost if w == k else max(cost, 2) + 2
        if k not in costs or c < costs[k]:
            costs[k] = c
# The notices: the general one, and the one for Australian English.
sections, name = {'': []}, ''
for line in open(f'{scowl}/Copyright').read().split('\n'):
    if line.startswith('==='):
        name = line[3:].strip() or 'notes'
        sections[name] = []
    else:
        sections[name].append(line)
head, au = '\n'.join(sections['']), '\n'.join(sections['AU'])
print('# Australian English words for janet-braille back-translation, with a')
print('# cost each (0 the commonest), made by braille/data/make-words.py from SCOWL /')
print('# the English Speller Database, whose notices follow.')
print('#')
for line in (head.strip() + '\n\n' + au.strip()).split('\n'):
    print(('# ' + line).rstrip())
for w, c in sorted(costs.items(), key=lambda x: (x[1], x[0])):
    print(f'{w}\t{c}')
