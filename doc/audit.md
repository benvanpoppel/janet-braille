---
title: janet-braille code audit, December 2026
---

An audit of janet-braille at commit 76e1685: about 3,500 lines of
library (`braille.janet`, `braille/`, `braille/modules/`), 4,700 of
tables (`tables/`, half of it G3M's sign data), the command
(`bin/braille`), and the tests. It looks at bugs and hazards, naming,
the API a table writer or Dot sees, duplication, documentation, tests
and speed. Nothing in the code was changed while auditing. Every bug
below was reproduced; the commands are given where they are short.

Findings are numbered so they can be referred to. Section 10 puts them
in an order to work through.

# Summary

- The design holds together. Rules as data, every rule tried and the
  longest match winning, tags plus hooks, modules as bundles of the same
  keys, and search checked by translating forward: each idea is used
  consistently, and nothing needs rethinking.
- **Three real bugs, two of them serious.** A non-breaking space hangs
  UEB translation for good (1.1). Building a word index deletes every
  other file in the cache folder (1.2). G3M can't read back its own
  escape for characters it doesn't know, which by default includes
  every accented letter (1.3).
- `tables/g3m-flat.janet` is a hand copy of `g3m.janet` and has fallen
  well behind it: 271 lines differ, and four settings and several rules
  are missing (5.1).
- The library has no licence file, so the GitHub repository is, in
  law, all rights reserved (6.1).
- Speed is fine forward (4 to 7 ms a line). G3M back-search averages
  87 ms a line with a long tail (2 s for the worst of 150), which
  matches TODO.md. Section 8 has the numbers.
- The public surface is about right. Section 9 lists about thirty names
  that could be private.

# 1. Bugs and hazards

## 1.1 A non-breaking space hangs translation (UEB, UEB with G3M's characters)

`tables/ueb-g2.janet:193` writes other spaces with
`{:here ~(set "\t ") ...}`, where the second character is U+00A0.
PEG's `set` works on bytes, so the set holds `\t`, `0xC2` and `0xA0`.
On a real non-breaking space it matches the byte `0xC2` alone. That
match ends inside the character, so in code points it covers nothing:
`:start` equals `:end`. `run`'s main loop in `braille/translate.janet`
then sets `pos` to `(m :end)`, which is where it already was, and loops
for ever.

    (b/translate ueb "a b")   # never returns

`ueb-g2-g3m` inherits the rule and hangs too; G3M and verbatim don't.
In Dot this freezes the editor on any pasted web text or document with
a non-breaking space.

Two fixes, and both are worth doing:

- In the table: `~(+ "\t" " ")`.
- In the engine: `make-check` should refuse a match whose end isn't on
  a character boundary, or whose code-point length is 0. Then a
  mistake like this in any table becomes a missed rule, not a hang.

`(set ...)` and `(range ...)` with non-ASCII characters are the same
trap everywhere, including G3M's grammar `:space`
(`(set " \t\n\r ")`, used only in contexts, so it matches wrongly
but doesn't hang) and `b/re`'s `set` and `range`, which are byte-based
too (`braille/regex.janet:67-73`). The README and `regex.janet` should
say so, or `b/re`'s `set` could decode UTF-8 and compare code points.

## 1.2 Building a word index deletes everything else in the cache folder

`build-word-index` (`braille.janet:224-235`) means to delete only the
same table's older indexes. It finds the table's name in a file name
by splitting at dashes and dropping the last three parts. But
`word-index-path` replaces *every* dash in the key with `n` (line 181),
separators included, so a key has no dashes, and `table-of` returns nil
for every file. `(= (table-of f) (table-of name))` is then
`(= nil nil)`, true for every file, and each one is removed.

Reproduced in a temporary folder: with `my-notes.txt` and another
table's `.idx` beside it, building G3M-flat's index left only its own
file.

With the default folder that only costs the other tables' indexes.
With `BRAILLE_CACHE` pointed at a folder that holds anything else, it
deletes those files. Fix: keep the dashes between the three numbers
and write a negative number's sign as `n` (`(string/format "%s"
...)` per part), or better, give the name a separator that can't occur
in a table name (`g3m-flat.KEY.idx`) and delete only `.idx` files whose
table part matches.

## 1.3 G3M can't read back its own escapes

A character G3M doesn't define is written as liblouis writes it,
`'\xhhhh'` (`tables/g3m.janet:623`). Nothing reads that back:

    é  ->  ⠄⣡⠭⢚⢚⠑⢊⠄  ->  '\it00e9'
    😀 ->  ⠄⣡⠭⢁⠋⢋⢚⢚⠄ ->  '\it1f600'

The default for `accented-letters` is `"escape"`, so every é, ü and ñ
in G3M text (café, naïve, Zoë) comes back from Dot as junk. Suggest a
`:back-pieces` entry, or better a `:search-spans` entry like the
verbatim one, that reads `⠄⣡⠭` + hex digits + `⠄` as the character.
That belongs in the library, since every table that copies liblouis's
escape will want it.

UEB has a back rule for its escape, but it reads exactly four hex
digits (`tables/ueb-g2.janet:277`), while the forward side writes five
for code points above U+FFFF. So 😀 comes back as `ὠa`. Read
`(between 4 6 ...)`, or end the escape with a terminator.

## 1.4 `translate`'s cursor at the end of the text

`translate` maps a cursor at the end of the text (cursor = length) to
the last character's cell, not past it (`translate.janet:354`):
"cat" with cursor 3 gives 2. `translate-text` gives 3. Dot goes
through `translate` (via `compat/louis-translate`), so its cursor at
the end of a line sits on the last cell. If that copies liblouis on
purpose, say so in the docstring. Otherwise use `(get out-pos cursor
(length out))`.

## 1.5 Table caches live in dynamic bindings

`load-table` keeps its cache in `(dyn :braille/tables)` and
`(dyn :braille/table-envs)`. A fiber made without `:i` or `:p` has an
environment of its own, so it loads every table afresh (G3M takes
280 ms). Worse, `set-table-setting` called there sets the setting on
that fiber's copy, not on the table the rest of the program uses.
Reproduced with a plain `fiber/new`. Dot is safe today: its one
`fiber/new` passes `:yei`. Suggest ordinary module-level tables, like
the lexicon cache beside them.

## 1.6 Caches that only grow

`memo-cache` (spelling costs per lexicon, `search.janet:285`), a word
source's `:answers`, and `word-indexes` and `chunk-memos` (keyed by
table, `braille.janet:183,198`) are never emptied. `louis-free` makes
new table objects, so the old tables' memos stay reachable through
these tables. A day of editing in Dot with G3M grows without bound.
Bound `memo-cache` as `chunk-memo` is (50,000 entries), and have
`louis-free` clear the per-table caches.

## 1.7 The grade 1 back rule hard-codes UEB's numeric sign

`indicators/grade-1`'s second back rule looks for dots 3456
(`braille/modules/indicators.janet:593-595`) instead of the numbers
module's `:sign`. A table that uses another numeric indicator gets the
wrong reading after a number. It also imports the whole library
(`../../braille`) only for `b/cells/dots`, which `../cells` already
gives.

## 1.8 Minor

- `read-spans` checks a reading against the braille with only the
  *last* `:back-inside` pair applied (`(last (inside-variants t $))`,
  `search.janet:865`), not all of them. Harmless while G3M has one
  pair.
- `compat/louis-back-translate` for a table read back by search ignores
  `cursor` and returns empty position maps. Dot copes, but it's worth a
  docstring.
- `compat/louis-version` says `"janet-braille 0.3"`, written by hand;
  `project.janet` says 0.3.0. Read one from the other.
- `bin/braille` loses the reason when a word list can't be read
  (`(die "can't read " words)` drops `e`).

# 2. Naming

## 2.1 Module constructors

`capitals/module`, `dot-capitals/module`, `emphasis/module` and
`joining/module` make modules. `indicators/numbers` and
`indicators/grade-1` also make modules, under other names, and
`accents/chars` makes a character map, though the README lists it among
the modules. Suggest `module` throughout: split `indicators` into
`numbers` and `grade-1` files, each with a `module`, and describe
`accents` as a character set, not a module.

## 2.2 Tags

The capitals module tags `:capital-letter`, `:capital-word`,
`:capital-passage` and `:capital-end`. Dot-capitals tags
`:caps-phrase` and `:caps-phrase-end`. Emphasis tags `:emphasis-word`,
`:emphasis-passage` and `:emphasis-end`. Suggest `:capital-phrase` and
`:capital-phrase-end`. Tags are API, since hooks in other tables test
them, so rename early.

## 2.3 One name, different meanings

- `alone?`: in `braille/words` and UEB's predicates it means standing
  alone as UEB §2.6 has it (punctuation and 's allowed). In
  `tables/g3m.janet:64` it is a private function meaning "no letter on
  either side", which is `(not (words/part? m))`. Rename G3M's to
  `not-part?` or `letter-free?`.
- `respell`: in `braille.janet` it applies a table's `:back-respell` to
  a reading; in `search.janet` it rewrites braille inside a span
  (`:respell` pairs). Suggest `respell-span` for the second.
- `read-chunk` is a public function in `search.janet`, and
  `read-plain` defines a local `read-chunk` that shadows it; inside
  `read-literals` a local `pieces` shadows the function `pieces`. Both
  work, but they make the code harder to follow.
- `table` (the builder) shadows Janet's `table` inside
  `braille/table.janet` from line 338 on, and in `braille.janet`.
  It's fine as API (`b/table`), but within the file anything below
  the definition that means Janet's `table` silently gets the builder.
  The code is correct today because `compile-dir` comes first. Worth
  a comment.
- `words` is a module, `capitals` has `words-of`, `dot-capitals` has
  `words`, `search` has `words-of`, and they differ (apostrophes,
  spaces). See 5.2.

## 2.4 Search options

The table keys for back-search are named four ways: `:back-by-search`,
`:back-pieces`, `:back-variants`, `:back-respell` and `:back-inside`;
`:search-space-ok`, `:search-spans`, `:search-caps-dot` and
`:search-caps-skip`; `:lexicon-file`; and `:respell` and `:stand-ins`
inside a span. Suggest `:search-*` for everything only search reads
(`:search-pieces` is taken by the cache, so rename that `:cache/pieces`
or keep caches off the table altogether), keeping `:back-` for what
rule-by-rule back-translation also reads.

## 2.5 Settings

G3M's settings mix three kinds of value: booleans
(`short-signs-alone`, `ear-as-ea`), strings naming a choice
(`accented-letters`, `dash-are`, `dropped-e`, `ise-ize`), and
`"word-list"` as a choice meaning "leave it to search". That's fine,
but `table-settings` reports no allowed values, so `-S` can't say what
`-s` accepts beyond the doc. A setting could be `(var x "doc" value)`
plus an optional `:choices` in its metadata.

# 3. The API

## 3.1 Table options are documented in three places, none complete

Of the options `b/table` and back-search read, `:reach`,
`:word-cp?`, `:back-word-cp?`, `:back-inside`, `:emphasis` and
`:stand-ins` are documented nowhere. `:max-depth`, `:back-respell`,
`:search-spans` and `:lexicon-file` are in the README but not in
`braille/table.janet`'s header, and `:keep-markers` and `:literal` are
the other way round. Suggest one list, the docstring of `b/table`,
which the README points to. The header comment of
`braille/translate.janet` still says "tries its rules in order; the
first whose :here matches ... makes a segment", which has been wrong
since longest-match.

## 3.2 Two ways to back-translate, chosen by the caller

`translate-text`, `bin/braille` and `compat` each check
`(t :back-by-search)` and call `back-search` or `back-translate`.
Suggest `back-translate` make that choice itself (with
`:by-search false` to force rules), so a new caller can't get it
wrong. The results differ in shape too: search returns no position
maps. Saying so in one docstring would help.

## 3.3 What the matcher API hands out

`candidates`, `match-at` and friends return match tables that are
cached per position and mutated by `realise` (`:out`, `:tags`). A
`:when` that keeps a match and changes it changes the cache. Either
document "read only", or copy before realising.

## 3.4 `compat`

The header still tells Dot to `(import braille/compat :prefix "")`
after the native shim, and to `register` tables by name. Dot now
`require`s it and names `.janet` files, and nothing calls `register`.
Suggest dropping `registry` and `register`, or keeping them with an
up-to-date header. `louis-list-tables` returns only registered names,
so it is empty in practice.

# 4. Internal conventions

## 4.1 Installation layout

`project.janet` installs `tables` and `data` at the top of Janet's
syspath (`/usr/local/lib/janet/tables`, `.../data`), beside every other
package. Those are generic names: another package with a `tables`
folder would collide, and `(import tables/g3m)` becomes a global module
name. Dot then looks in both `syspath/braille/tables` and
`syspath/tables` to cover it. Suggest `declare-source :prefix
"braille"` for `tables` and `data`, and keep the `braille.janet` entry
point where it is.

## 4.2 Paths found from `dyn :current-file`

`braille.janet` (`lib-root`), `bin/braille`, `g3m.janet` and
`ueb-g2.janet` each work out their own folder from `:current-file`,
with the same five-line `last (string/find-all "/" ...)` dance and
`dir-of` written twice in `braille.janet`. One `dir-of` helper in
`cells` or a new `braille/paths` would do.

## 4.3 Forward references by mutation

`ueb-g2.janet` sets `table-ref` and `closing-cps` with `set` after the
table is built, so predicates defined earlier can use them. G3M fills
`short-plain` after its table exists. Both work. A short comment at
each `var` saying "set below" (there is one for `closing-cps`) would
make the pattern clear.

## 4.4 Small things

- `tables/ueb-g2.janet:286` has a stray leading space.
- `tables/ueb-g2.janet:309`: "§6.?" is an unfinished reference.
- UEB is cited as the 2nd edition (2013) in `ueb-g2.janet` and the
  README, and as the 3rd (2024) in `modules/accents.janet`.
- `tables/g3m.janet:602-603` repeats one comment twice.
- `table` computes the fold twice (`braille/table.janet:344` and 356).
- `(get-in ctx [:table :reach] 64)` is looked up three times per check
  in `make-check`; put it on the direction table once.

# 5. Duplication

## 5.1 `g3m-flat.janet` is a copy of `g3m.janet`

Its header says "Rebuild it from g3m.janet when that changes". It
hasn't been: 271 lines differ, and it lacks `accented-letters`,
`dash-are`, `dropped-e` and `ise-ize`, the quote rules, verbatim braille,
`:back-inside` and `:back-respell`. Its test still passes because it has
only nine cases. TODO.md already suggests "a proper table or a
`sequencing` setting". A setting is the smaller change: the
experimental block becomes a guard and a hook gated on
`(var sequencing true)`, and the word index (which the README sells on
G3M-flat) works whenever it is false. Until then, the README should
say that G3M-flat lags.

## 5.2 Words, spaces and letters, defined many times

- What a space is: `words/space?` (adds nil, `\n`, `\r`),
  `emphasis`'s `space?` (no `\n`/`\r`), `grammar`'s `:space`, G3M's
  `:space`, `g3m/predicates`'s `gap?`, and literal lists
  `[32 9 10 13 0xA0]` in at least six places in `g3m.janet` and its
  predicates.
- Runs of letters: `segments/runs`, `capitals`'s `words-of`,
  `dot-capitals`'s `words`, `emphasis`'s `tokens`, and the loop in
  `braille.janet`'s `respell`.
- Upper case: `dot-capitals` and `g3m` each define `upper?` as
  `(and (letter-cp? c) (upper-cp? c))`. That could be `grammar/upper?`.
- `(cells/utf8-encode (tb/units dots :forward))`, braille from dot
  notation, appears as `braille` in `capitals` and `indicators`,
  `ubr` in two tables, and inline three times in `emphasis-marks` and
  twice in `dot-capitals`. One `cells/braille` would do.

## 5.3 Guards the two tables share

`after-digit-guard` exists in UEB and G3M with slightly different tests
(UEB: tagged `:contraction`; G3M: tagged `:sign` or `:able-stem`,
longer than one character). "No contractions straight after a digit"
is general enough for the library: a guard in `modules/indicators` that
takes the tags to look for.

## 5.4 The undefined-character escape

G3M, G3M verbatim and UEB with G3M's characters each have the same
seven-line `:undefined` that writes liblouis's `'\xhhhh'`, and none
reads it back (1.3). One library function,
`(escape/module letters digits symbols)`, for both directions.

## 5.5 Forward translation "as it stands between blanks"

`read-chunk`'s local `forward` and `forward-in` both translate with a
space on either side and strip the blanks. One function with the
`plain` option.

# 6. Documentation and packaging

## 6.1 No licence

There is no `COPYING` or `LICENSE`, and no header in any file. On
GitHub that means nobody else may use, copy or change the code. Dot is
GPL 3 or later. If janet-braille is meant to be used by other apps (the
README says it is), it needs a licence chosen on purpose: GPL 3+ to
match Dot, or something laxer (MIT, LGPL) if non-GPL programs should be
able to use it. The word list carries SCOWL's notices already.

## 6.2 README

- Line 237 starts mid-sentence ("reads braille that rules alone
  can't"): the subject (probably "Back-search") was lost in an edit.
- Building the index takes "about four minutes" (README) and "about a
  minute" (`braille.janet` comment, `bin/braille -h`). Measure once
  and say it in one place.
- "Speed: about 4 ms a line of prose forward and 2 ms back" for UEB: it
  measures 5.5 and 2.8 here (section 8). Fine, but date the numbers or
  say on what machine.
- The README is 550 lines and mixes reference (rule keys, table
  options) with guides (writing a table, the command, tests). As with
  Dot, `doc/reference.md` and a shorter README would serve better once
  3.1 is done.

## 6.3 TODO.md

It's current and specific. Two things from this audit belong there:
G3M-flat's drift (5.1) and G3M's escapes (1.3).

# 7. Tests

## 7.1 No single way to run them

Ten `test-*.janet` files, run one by one; `jpm test` would also run
`bench.janet`, `scale.janet`, `collisions.janet`, `run-corpus.janet`
and `run-search.janet`, which need arguments and would fail. Suggest
moving the tools to `tools/` (or `test/tools/`), so that `jpm test`
runs exactly the tests. All ten pass at 76e1685.

## 7.2 Gaps found by this audit

None of these is tested: non-ASCII spaces (1.1), a cache folder with
other files in it (1.2), round trips of characters a table escapes
(1.3), a cursor at the end of the text (1.4), or `g3m-flat` against
G3M's own cases (5.1). Each is a few lines. A general one is worth
adding too: translate every character of Latin-1 and a few astral ones
through every table, with a time limit, both ways.

## 7.3 Python helpers

`check.py`, `linediff.py`, `worddiff.py`, `backdiff.py` and
`check-search.py` need liblouis's Python module, which isn't installed
here (it is in `~/src/liblouis/python`). Say so in the README's
Tests section, with how to point `sys.path` at it.

# 8. Speed

Measured on this machine (the Pi 5):

| Operation | Time |
| --- | --- |
| Load UEB grade 2 | 40 ms |
| Load G3M (or G3M verbatim, which loads G3M) | 280 ms |
| UEB, a line of prose forward / back | 5.5 / 2.8 ms |
| G3M, a line forward | 7.4 ms |
| G3M verbatim, a line forward / back | 3.8 / 3.7 ms |
| G3M back-search, first reading (150 held-out lines) | mean 87 ms, median 25, 90th percentile 173, worst 2.0 s |
| The same lines again (chunks remembered) | 0.9 ms |
| `translate-text`, 150 lines of G3M at once | 1.5 s |

`test/bench.janet`'s "back" column for G3M times rule-by-rule
back-translation, which G3M doesn't use. It should time `back-search`
for a table with `:back-by-search`.

Forward is fine. Back-search is where the time goes, as TODO.md says.
Likely causes, not yet profiled:

- `lookup` is called once per state expanded, and rebuilds and hashes
  every slice of up to `:search-max` cells each time, though many
  states share a position. A per-chunk cache of `lookup` by position is
  cheap to try.
- Every finished word and every final reading is translated forward
  in full. The `fwd-cache` helps within a chunk only.
- `before-ok?` and `regex/ends-at?` try every start up to `:reach`
  (64) bytes back, for every candidate with a `:before` pattern. A
  pattern that can only be a few characters long could say so.

The `capitals` module's guard recomputes `words-of` for the whole text
on every capital inside a match. That is quadratic in a long line of
capitals; cache it in `ctx` as `dot-capitals` does.

Opening a document in Dot runs `translate-text` on every line: 1.5 s
for 150 lines of G3M is fine. A 2,000-line book would take about 15 s
before the cache helps, so Dot should show the first screen first, as
it does for documents.

# 9. Public names used only in their own file

Candidates to make private. Some are deliberate API for table writers
(marked *); the list is where to decide.

- braille: lexicon-for, ranked-lexicon*, read-lexicon*
- cells: cells->string*, marker-base, real, unicode->cells*, utf8-push
- grammar: cp-at*, cp-before*, word-cp?* (documented for `check`
  predicates)
- table: context-keys, lexical-contexts, word-list?
- segments: index-at
- search: lookup, pieces, read-chunk, spelling-cost, word-cost
- words: alone-before?*, alone-settings
- joining: names?
- indicators: ueb-digits
- accents: letters-with-modifiers*, ligatures*, modifiers*, others*
- compat: registry, register (see 3.4)

`braille.janet` also re-exports `regex` whole and `re` from it;
`b/regex/re` and `b/re` are the same function. Export one.

# 10. A suggested order

1. **The bugs**: 1.1 (the hang, in the table and in the engine), 1.2
   (the cache deletion), 1.3 (G3M's escapes), with the tests from 7.2.
   1.1 and 1.2 can lose a user's work or freeze Dot, so do them before
   anything else and `sudo jpm install` straight after.
2. **Licence** (6.1): a decision, then one file.
3. **The smaller hazards**: 1.4 to 1.8.
4. **Renames that table writers would see**, in one go: module
   constructors (2.1), tags (2.2), search options (2.4), with
   2.3's internal names alongside.
5. **Install layout** (4.1), together with the matching change in
   Dot's `janet-table-dirs`.
6. **G3M-flat** (5.1): a `sequencing` setting in `g3m.janet`, then
   delete the copy.
7. **Duplication** (5.2 to 5.5): the escape module, shared space and
   word helpers, the after-digit guard.
8. **Documentation** (3.1, 6.2) and **tests** (7.1, 7.3): one list of
   table options, the README split, `jpm test` running the tests.
9. **Speed** (section 8): profile back-search before changing it.

# 11. Status, 5 December 2026

Done, with the commit that did it:

- 1.1 the no-break space hang (8cc592b); 1.2 the index clean-up
  (8bad6fa); 1.3 escapes read back, and 5.4 the escape module
  (3a3c2b3); 1.4 to 1.8 (25501e8).
- 6.1 the licence: GPL 3 or later (b89b59e).
- 2.1 to 2.4 the renames (6f24976).
- 4.1 the install layout: tables and data inside braille/ (ab4e95a;
  Dot 7e7dd9d).
- 5.1 G3M without sequencing built from G3M (a36caac).
- 5.2, 5.3, 5.5 shared helpers (0926c14).
- 3.1 to 3.4 and 6.2 the API and README (643d3a3).
- 4.2 to 4.4 and section 9, private names (646a72f).
- 4.4 UEB's edition: the 3rd (2024) throughout, with the section
  numbers checked against it and five corrected.
- 6.2's README split: a short README, with doc/reference.md,
  doc/tables.md and doc/testing.md.
- 7.1 and 7.3 tools apart from tests (acb3ee9); 7.2's tests
  (test-api, test-escape, test-characters and additions to the others).

Not done:

- 2.5 settings declaring their choices: -S's descriptions already list
  them.
- Section 8, speed: back-search's lookup cache and the rest, only if
  the Pi asks for it.
