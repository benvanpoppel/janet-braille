# janet-braille

Braille translation library and CLI front-end in Janet.

A table is Janet data: a list of rules, each matched with Janet's PEG,
with Janet functions wherever a rule needs further verification. Output
carries tags saying which kinds of rule made it, and hooks rework the
result with those tags before it is concatenated. The same engine runs
both directions, and braille that rules alone can't read (such as G3M)
is read back by search, checked by translating each reading forward
again.

Janet-braille began life primarily because liblouis currently has
limitations that prevent it from back-translating
[G3M](https://github.com/benvanpoppel/g3m/). My main use case for
back-translating G3M was inside the
[Dot](https://github.com/benvanpoppel/dot/) ecosystem, so writing it in
Janet was the obvious choice. It is alpha: it was thrown together so
quickly I haven't had a chance to cast a thorough human eye over it.
That said, the tables bundled with it thus far are complete, well tested
and have withstood daily use for a number of weeks, but the API may
still change.

## Installing

```
jpm install          # as root if need be: sudo jpm install
```

installs the library for every Janet program, as `braille`, with its
tables and word list (in Janet's module folder, under `braille/`), and
the command `braille`. It builds one small module in C
(`braille/native.c`, word lists kept out of the garbage collector's
way), so it needs a C compiler and Janet's headers, as jpm does for any
native module.

To use it from a copy of the source instead, build that module there
first: `jpm run native` puts it at `braille/native.so`.

## Running from the command line

`braille` (`bin/braille` in a copy of the source) translates a file or a
pipe, line by line:

```
braille -i story.txt -o story.brl            # UEB grade 2
braille -t g3m < story.txt > story.brl       # in a pipe
braille -b -i story.brl                      # back to text
braille -b -t g3m < story.brl                # G3M reads back by search
braille -t mine.janet -i story.txt           # any table file
braille -t g3m -s short-signs-alone=false    # a table setting
braille -t g3m -S                            # the table's settings
braille -t g3m-flat --build-index            # known words read back by lookup
braille -l                                   # the tables
```

`-i`/`--input` and `-o`/`--output` default to standard input and output;
`-t`/`--table` is a table name or file (default ueb-g2); `-b`/`--back`
reads braille back. A table read back by search (G3M) prefers readings
made of real words, from its own word list; `-w`/`--words FILE` (or
`BRAILLE_WORDS` in the environment) sets another, and `-w none` none.

## From Janet

```janet
(import braille :as b)

(def t (b/load-table "/usr/local/lib/janet/braille/tables/ueb-g2.janet"))
(b/translate t "The cat sat.")        # -> @{:braille "⠠⠮⠀⠉⠁⠞⠀⠎⠁⠞⠲" ...}
(b/back-translate t "⠠⠮⠀⠉⠁⠞⠲")         # -> @{:text "The cat." ...}
```

A table of your own is a Janet file that defines `table`, often a few
rules on top of one of these (`examples/ueb-mine.janet`). How to write
one, and the rest of the API, is in `doc/reference.md`.

## The tables

- UEB grade 2 (`ueb-g2`), from *The Rules of Unified English Braille*.
- G3M (`g3m`), Grade 3 Modern, a highly contracted 8-dot English code,
  read back by search; with its verbatim layer (`g3m-verbatim`), a
  variant without sequencing (`g3m-flat`), and UEB's contractions with
  G3M's characters (`ueb-g2-g3m`).

`doc/tables.md` describes each, with how it compares with liblouis.

## With Dot

Dot uses janet-braille for any table whose name ends in `.janet`, and
liblouis for the rest: set a mode's table to `g3m.janet`, say. Its
`braille/compat` module gives Dot's liblouis-shaped functions.

## Documents

| | |
| --- | --- |
| `doc/reference.md` | rules, tables, patterns, hooks, modules, settings, back-translation by search, and the API |
| `doc/tables.md` | the tables that come with it |
| `doc/testing.md` | the tests, and the tools that compare tables with liblouis |
| `doc/audit.md` | an audit of the code (December 2026), and what was done about it |
| `braille/tables/g3m/NOTES.md` | notes on the G3M table and the corrections made to the code |
| `braille/data/README.md` | the word list back-translation prefers |

## Licence

janet-braille is free software: you may copy and change it under the
GNU General Public License, version 3 or (at your option) any later
version; see `COPYING`. Assistive software should ideally never be sealed
behind a vendor's wall, so whatever is built from this stays as open
as it is. The word list in `braille/data/` carries SCOWL's own notices.
