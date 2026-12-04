# G3M in janet-braille: notes

## Forward translation

The signs are in `braille/tables/g3m/signs.janet`: 1,065 of them, one struct
each, alphabetical by print, with 25 named word lists they refer to.
The header of that file explains every key. `braille/tables/g3m.janet` turns
each sign into a rule and holds the mechanisms: capitals, joining, the
silent-e flag and the letter sign. `braille/tables/g3m/predicates.janet` has the
two `:when` predicates.

Joining (§3) is said by each sign: `:joins :next` (the space after it
goes when a word follows), `:previous` or `:both`, with `:join-only`
and `:join-except` listing next words or tagged signs. One hook does all
of it. `:join-except` also stops the next sign joining back, so
`{:here "in" ... :join-except ["to"]}` keeps "in to" apart.

### How the signs came from the ctb

The table was converted once from en-g3m.ctb and is now edited directly.
liblouis's opcodes became positions and word lists: a `joinword` and its
`word` twin are one sign with `:joins :next`; a `match` became `:at`,
`:before`/`:after`, `:word-starts`/`:word-ends` or
`:previous-word`/`:next-word`; the virtual dots became `:joins`,
`:join-only` and three tags. Entries the ctb wrote with a space in them
became joining facts:

- `among ` before "still" (5-1-0): among's `:join-except ["still"]`;
  likewise here, there, where (after, in, under, upon) and how (ever)
- ` of`, ` it`, ` not` after their lists: signs with `:previous-word`
  that join backwards. Words that join the next word anyway are left
  out of those lists, as in the ctb their joinword took the space first.
- `are `, `is `, `was ` before the pronouns: signs with
  `:next-word pronouns`

Forward output is identical to the converted table on all the test
text (68,000 lines: the word list and prose as written, capitalised,
in capitals and in lower case).

Things the conversion brought to light in the ctb, kept as they are
for now:

- `in` joins "theese" and "theose": the ctb's `the[eo]se` in that list
  was surely meant as `th[eo]se`.
- The aux lists for IT over-generate "donen't" and "needsn't" (harmless).
- After THE or INTO, a written-out ARE, BE or IS now always stands apart
  (§3.3a). The ctb joined THE to it when no word followed ("the are.").

The reference for agreement is the corrected en-g3m.ctb (below), run by
liblouis 3.29:

| test set | same as liblouis |
| --- | --- |
| 20,000 most common English words | 100% |
| *Pride and Prejudice* + *Alice* (2,200 lines, tuned on) | 99.3% |
| *Sherlock Holmes* (1,500 lines, held out) | 99.1% |
| the reference's worked examples (§3, 24) | 100% |
| the corrections below (27) | 100% |

Every line that differs has a capital phrase in it, which only this
table writes (see below).

About 4 ms a line of prose.

## Corrections to v0.90

Made in both en-g3m.ctb and the Janet table (tested in
`test/data/g3m-corrections.txt`):

- **friend** contracts except before ed or ing. liblouis reads
  `!(ed|ing)` as two characters, not-e then not-d, so the ctb now lists
  the cases.
- **’ between letters** is the apostrophe ⠄; anywhere else it is the
  closing single quote ⣠. The ctb's `correct $a[’]$a` used `$a`, which in
  liblouis passes means any character; it is now `$l`, a letter.
- **No letter sign** on a letter that an apostrophe joins to a word
  (you'd, y'all, rock'n'roll, THAT'S). `noletsignafter` has no effect
  in liblouis, so the ctb has a rule per letter, plus a pass for
  capitals.
- **Contexts take either case**: `[dlst] ure` now fires in "Sure". The
  ctb's 257 match rules spell out both cases.
- **pro + cess**: `[PP]r[eo]` was meant to be `[Pp]r[eo]`, so process,
  processor and the rest now contract.
- **I am** alone is ⡊⠂.
- **-ural** is -ure then -al, ⠗⠇ (§4.3, §4.5): cultural ⠉⠥⠇⠞⠗⠇. It was
  ⠗ alone, so cultural and culture were written alike.
- **-ologies** is ⠨⠛⠎ (it was ⠨⠛, the same as -ology).
- **groom, broom and pointe are written out** (they were ⠛⠗⠍, ⠃⠗⠍ and
  ⠏⠞⠑, which read as gram, bram and point-e).
- **-ure after l only in failure**: the general rule made letter and
  lure alike (§4.3: -ure after s and t; d is kept).
- **sgh alone takes the letter sign** (it read as sigh).
- **Capitals keep what lower case has**: the escape (O ⠠⡕, Q ⠰⠠⡟,
  Xylophone ⠠⡭), the lower prefix (Became ⡆⠸⠤), and the sequencing
  rules (For became, the Are good, and This).
- **Capital phrase (§1.2)**: two or more words in capitals are written
  ⠠⠠ ... ⠠⠄, without dot 7 and contracted as lower case. A one-letter
  word at either end stays outside it, so "I THINK" is I and one capital
  word, and "CHAPTER I." is a capital word and a capital letter. A single
  capital word is as before: dot 7 on every letter, uncontracted.
  **Janet table only**: liblouis can't contract inside a phrase while
  `capsnocont` keeps single capital words uncontracted, and its phrase
  indicators don't work with dot-7 capitals.

  In a phrase, IA (⠠) is spelt out where ⠄ or the close would follow
  it, so ⠠⠄ is only ever the close: BOHEMIA⠊⠁⠠⠄ at a phrase's end,
  AUSTRALIA'S ⠜⠇⠊⠁⠄⠎ inside one.

## Decided in v0.92

- **-ure after d** stays (endure, procedure).
- **IA in a capital phrase**, above.
- **Whatever print uses as an apostrophe is ⠄**: a ’ is ⣠ only where
  it closes a quote. Before a letter or digit or after a space it is an
  apostrophe (it’s, ’tis, ’90s). At a word's end it closes, even with no
  ‘ on the line, since quotes span lines, unless it follows s or in
  (dogs’, goin’), which close only an open ‘ with no later ’ to close
  it. **Janet table only.** `closing-quote?`.
- **No contractions in letters straight after a digit** (4chan
  ⢙⠉⠓⠁⠝, 15th ⢁⢑⠞⠓, 3more ⢉⠍⠕⠗⠑), so that 3m and 3more differ. Before
  a digit they stay (fish2 ⠋⠊⠩⢃). `after-digit-guard`.
- **Clusters of consonants standing alone take the letter sign**
  (no a, e, i, o, u or y): gh ⠰⠛⠓, bg ⠰⠃⠛, Lt ⠰⡇⠞, hmm, nth, and
  with 's (Lt's ⠰⡇⠞⠄⠎). Not after an apostrophe (they'll), nor in a
  word in capitals (TV ⡞⡧, uncontracted anyway), nor in the titles
  Mr, Mrs, Ms, Mx, St and Rt, which read as no sign (Mr. ⡍⠗⠲; `titles`;
  in the ctb, 28 `context` rules ahead of the cluster ones, any case
  for the first letter), nor Dr, too frequent for one: DURE alone is
  written out instead (⠙⠥⠗⠑). Fr, Sr, Lt and Cpl keep it (FRIEND,
  SURE, LET, COUPLE), as do Jr, Snr, Jnr, Sgt and Pvt.
- **Braille in the print is written as itself**, each run between
  full cells: see ⠞⠁⠃ here ⠎⠑⠑⠀⣿⠞⠁⠃⣿⠀⠐⠓ (§2). `verbatim-braille-rule`;
  in the ctb, a `noback sign` for each of the 256 characters and one
  `context` rule on a class of them. Back-search reads the cells
  between two ⣿ as they stand: a `:literal` entry in `:search-spans`
  (braille/search), which reads the rest with a symbol (#, | and so
  on, one not otherwise in the braille) in each span's place.
- **A slash typed as ⣌ between letters reads as ⠐⠂**, which is what
  G3M writes there (devic⣌⠰⠑ reads devic/e). `:search-inside` in the
  table: back-search tries a chunk that can't be read with those cells
  replaced, and accepts a span's reading against either form. Janet
  table only (reading). In this table it is
  one test (`consonant-cluster?`); the ctb has six `context` rules on
  a consonant class, which cover any cluster (it first listed the
  1,200 found in the test word lists). The other letter-sign strings
  (ag, abt) are `word` rules: as `contraction` rules they ignored
  `capsnocont`, so TV and AG had come out as Tv and Ag with the letter
  sign. The two tables agree on all the listed clusters (each alone,
  capitalised, in capitals, in a sentence, in brackets, with 's: 7,716
  forms) and on others never listed (xkcd, pfft, grr's).

## Settings

`short-signs-alone` (default true). Some two-cell word signs that join
the next word stand for two-letter words or for words that take two
cells anyway: all, he, her, if, my, no, our, she, then, up, when, who,
why. They are there to sequence; where they don't (before punctuation,
at the end of the text, before a word they don't join), the manual
leaves the sign to the writer. With the setting false they are written
as they would be without the sign there: "if he." ⠈⠊⠓⠑⠲, "Who?" ⡱⠕⠦.
The list is worked out when the table loads, by translating each such
word with all its signs declined (so liking, gave and similar, longer
without their signs, aren't on it). liblouis can't do this.

`ear-as-ea` (default true). EAR inside a word, not starting a
syllable, is the older grade 2 EA then R: pearl ⠏⠂⠗⠇, dear ⠙⠂⠗. With the
setting false it is always ⠑⠜, as in modern grade 2: pearl ⠏⠑⠜⠇, and the
signs that spell EA R themselves (beard, swear, rear, rehearse) follow.
Either way EAR starting a syllable (earn, unearned) or in a weak one
(linear, nuclear) is ⠑⠜. liblouis does the default only.

## Library features G3M needed (all general)

- **Contexts as words**: `:before`/`:after` as lists of strings,
  `:not-before`/`:not-after`, `:word-starts`/`:word-ends`,
  `:previous-word`/`:next-word`. Most of the ctb's match patterns were
  word lists in disguise.
- **`b/re`: backtracking patterns** written as PEG forms, for the few
  contexts words can't say. Janet's PEG commits to the first
  alternative that matches.
- **Hooks reading a rule's own keys** (`(seg :rule)`): the signs' `:joins`
  and lists drive the joining hook.
- **Span respellings** (`:respell` on a `:search-spans` entry): braille
  the table writes differently inside a span, read back as the span
  would have it (⠊⠁⠄ in a capital phrase as ⠠⠄). Search also reads
  punctuation touching a span with it (“THE BIG CAT,” and SEE JULIA.),
  where on its own it might be taken for a word.
- **Named markers** (`{name}` in dot notation) and `:length` are still
  in the library; the G3M table no longer needs them.
- **Output passes** (`:passes`, with virtual-dot markers) are still in
  the library, but G3M no longer uses them.
- **Search back-translation** (`b/back-search`), below.

## Back-translation

Rule-by-rule back-translation can't work for G3M: signs depend on
context, spaces vanish, and cells are reused by position.
`braille/search.janet` searches for readings and checks each one by
translating it forward: a reading is right exactly when the forward table
gives the braille back. The pieces come from the forward rules without
their contexts, so contexts, sequencing, the silent-e flag and capitals
need no back rules.

Where several readings give the same braille, the cheapest wins:

- **Words a lexicon knows** cost little (by frequency); a word made from
  a known one (dis+content+ed, love+able) a little more; an unknown word
  more again, plus its spelling's surprise under a letter model of the
  lexicon, charged letter by letter as soon as it can't become a known
  word. So lovable, not loveble; one of, not onemm; scolding, not
  socialolding.
- **Each word boundary** costs something, so fewer words win (she;
  rather than she be).
- **Punctuation where a mark makes sense**: ⠦ is “ only at the start of
  a word, ⠴ ” only at the end, and a word of nothing but marks is no
  word.

The table helps it with three options: `:search-space-ok` (where a space
may leave no blank, for G3M where one sign joins the other),
`:search-spans` (a capital phrase is read as lower case, then put in
capitals) and `:search-caps-skip` (dot 7 may follow the letter sign or
an escape).

The word list is `braille/data/words-en-au.tsv`: Australian English from SCOWL,
163,000 words with a cost by how common SCOWL rates them, names costing
more (so "in a" isn't read as Ina). Round trips of the table's own
braille:

| 300 lines | word list | lines exact | words | ms/line |
| --- | --- | --- | --- | --- |
| *Pride and Prejudice* (tuned on) | SCOWL en-AU | 98.7% | 98.6% | 72 |
| *Sherlock Holmes* (held out) | SCOWL en-AU | 98.3% | 98.1% | 55 |
| *Pride and Prejudice* | Google 20,000 | 97.7% | 98.7% | 78 |
| *Sherlock Holmes* | Google 20,000 | 97.0% | 97.0% | 75 |

Loading the list takes about a second and a half, once a session.
(Before the search was tuned: 45% of lines, at 1,450 ms/line. Without a
word list it reads about 58% of lines, and slowly.)

What is left is mostly not the search's to fix:

- **Words the code writes alike.** `tools/collisions.janet` lists them:
  35 groups among the 20,000 words (58 before v0.92). Most are
  -ize/-ise and US/UK spellings (favor/favour, judgment/judgement), which the Australian word list settles. The
  word-and-letters pairs (begin/bg, little/ll, them/gh, sure/sr) are
  gone now that consonant clusters take the letter sign.
- **Readings the code allows on purpose**: necessitate/necitate,
  treachery/teachery, "be disappointed"/"be are appointed" (§3.3b).
  The braille is right for the word meant; an author who wants the
  other print back must spell it out, as with onemm.
- **Straight single quotes** used as quotation marks: ' is ⠄, which is
  also AT, so 'and half... reads as "at and half". These are all the
  held-out lines still wrong.
- **The word list**: words it lacks lose to ones it has. The SCOWL list
  replaced the Google one used at first, which had web junk (tx, gh, sr)
  and US spelling.
