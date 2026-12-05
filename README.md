# braille

Braille translation in Janet. A table is Janet data: a list of rules,
each matched with Janet's PEG, with Janet functions wherever a rule
needs judgement. Output carries tags saying which kinds of rule made
it, and hooks rework the result with those tags before it is joined
up. The same engine runs both directions.

It was started as a second engine for Dot, and is meant for anyone
writing apps on Dot to extend or hook into.

Early draft, with full tables for UEB grade 2 and for G3M, a highly
contracted 8-dot code.

## A rule

```janet
{:here   "the"         # what to match: a string, or any PEG
 :before ~(set " (")   # optional: a PEG that must end where :here starts
 :after  :eow          # optional: a PEG that must match where :here ends
 :at     :word         # optional word position, the common cases of the two above
 :when   (fn [m] ...)  # optional check in Janet
 :to     "2346"        # output: dots, Unicode braille, cells, true (written
                       # out uncontracted), nil (nothing), or (fn [m] ...)
                       # dots may name markers: "{joins}2346" (see Hooks and tags)
 :tags   [:wordsign :contraction]
 :priority 5           # optional; see Order
 :back   {...}}        # optional: this rule's back-translation, or false
```

`m`, the match, is a table: `:text` (the whole input), `:match` (what
`:here` matched, in its original case), `:start` and `:end` (code point
indices), `:captures` (from `:here`'s PEG), `:rule`, `:tags` and `:ctx`.
`:to true` writes the match out character by character through the
table's character maps (`b/char-map`), with no contractions: a word a
contraction mustn't touch, such as `{:here "groom" :to true}`. A `:to`
function may return any value `:to` takes, or `false` to decline, and
the next best match is used.

`:at` is one of `:word`, `:word-start`, `:word-end`, `:begins` (starts
a word, more follows), `:ends`, `:inside`, `:not-start`, `:not-end` or
`:anywhere`. What counts as a word comes from the grammar's `:bow` and
`:eow`, which a table can redefine for each direction. Three more have
tests of their own (`braille/words`):

- `:alone`: standing alone, a word on its own, perhaps with punctuation
  around it or 's, 'd, 'll after it (UEB §2.6). The punctuation is
  English's by default; a table may give its own as `:alone`
  (`{:opening :closing :dashes :endings}`).
- `:part`: part of a longer word, a letter just before or after it.
- `:spaced`: a space or the edge of the text on both sides, not
  punctuation.

Context can also be given as words, which is how most of a contracted
code's conditions read:

```janet
{:here "be" :to "23" :word-starts ["" "un"] :after ["calm" "cloud" "friend"]}
{:here "among" :to "5-1" :next-word ["still"]}
{:here "not" :to "1345" :previous-word ["could" "did" "do"]}
```

- `:before` / `:after` as a list of strings: one of them comes just
  before or after the match.
- `:not-before` / `:not-after`: none of them does.
- `:word-starts`: the word starts with one of these, then the match
  (`""` for the start itself); `:word-ends`: after the match the word
  ends with one of these.
- `:previous-word` / `:next-word`: the word before or after, past
  spaces, is one of these.

Any of them may be a pattern instead, for what a list can't say; they
are matched with backtracking (see below).

Helpers: `(b/rule "the" "2346" :at :word)` makes one rule,
`(b/rules {:at :word :tags [:wordsign]} "but" "12" "can" "14" ...)`
many sharing options, and `(b/char-map {"a" "1" ...})` a whole alphabet
as one fast rule.

## A table

```janet
(import braille :as b)

(def t (b/table
         :fold :lower                  # rules match lower case
         :modules [(capitals/module)]  # bundles of the keys below
         :rules [(b/char-map letters)
                 (b/rule "the" "2346" :at :word :tags [:contraction])]
         :guards [(fn [m] ...)]        # every match must pass these
         :hooks [(fn [segments ctx] ...)]
         :grammar {:bow ... :eow ...}  # PEG rules all patterns can use
         :undefined (fn [m] ...)))     # output when no rule matches

(b/translate t "The cat")      # -> @{:braille "⠠⠮⠀⠉⠁⠞" :cells ... :segments ...}
(b/back-translate t "⠠⠮⠀⠉⠁⠞")  # -> @{:text "The cat" ...}
```

Every table option, with what it does, is listed at the top of
`braille/table.janet`.

Back-translation uses `:back-rules`, `:back-guards`, `:back-hooks` and
`:back-grammar`. A rule with a string `:here`, a fixed `:to` and no
context reverses itself, keeping its `:at`; give a rule `:back false`
to stop that, or `:back {...}` to say what its reverse is.

A module is a struct of the same keys, so a feature such as capitals
is a reusable bundle of rules, guards and hooks for both directions.

### Patterns

Every pattern can use Janet's PEG built-ins and these, from
`braille/grammar`: `:char` (one UTF-8 code point), `:letter`, `:upper`,
`:lower`, `:cell` (one braille cell), `:blank`, `:wordc`, `:bow`,
`:eow`, `:bot` and `:eot`. `(b/check (fn [ctx pos] ...))` turns any
Janet predicate into a pattern that takes nothing, which is how to look
behind or ahead in ways PEG can't.

### Order

At each position every rule is tried, and the longest match wins,
whatever order rules are written in and whether they are strings or
patterns. Among matches of the same length, a rule with conditions
(`:at`, `:before`, `:after`, `:when`) beats one without, then the rule
written first wins. `:priority` (default 0) is compared before length,
for the rare rule that must beat longer ones.

Literal rules are grouped by their first byte, so only those that could
match are tried; pattern rules are tried everywhere.

### Asking the matcher

Rules, `:to` functions and hooks can call the matcher themselves:

- `(b/candidates m pos)`: every match at a position, best first.
- `(b/match-at m pos)`: the one that would win there.
- `(b/next-match m)`: what would win straight after `m`, if `m` won.
- `(b/following m n)`: the next `n` winners in turn.
- `(b/sub m start end)`: translate part of the text as its own run, in
  the full text's context. A `:to` can return its `{:segments ...}`
  (with indicators around it) and every part keeps its position.

For example, using a contraction only when it doesn't block a better
one after it:

```janet
{:here "ea" :to "2" :tags [:groupsign]
 :when (fn [m]
         (def alt (b/match-at m (inc (m :start))))   # if only "e" were taken
         (not (and alt (b/segments/tagged? alt :groupsign)
                   (> (alt :end) (m :end)))))}
```

The matches they give are shared (remembered for their position), so
read them but don't change them.

Lookahead runs other rules' `:when`s, which may look ahead too; it
nests up to the table's `:max-depth` (default 4), past which
`candidates` returns nothing.

### Hooks and tags

Matching makes a list of segments, one per rule that fired:
`@{:start :end :out :tags :rule :m}`. Hooks get that list and the
context, and may change it. An indicator is a segment covering nothing,
inserted before what it marks; `braille/segments` has the helpers
(`tagged?`, `tag!`, `indicator`, `insert-before`, `insert-after`,
`runs`). Hooks run in order, so one hook can tag a segment for another
to act on: the numbers module tags a letter after a number
`:needs-grade-1`, and the grade 1 module puts the indicator there,
alongside letters that a rule tagged for standing alone.

A rule can also tag its segment through its dots: `{name}` in dot
notation outputs nothing and adds the tag `:name`, so `"{joins}2346"`
writes ⠮ tagged `:joins`. A hook can look at a segment's rule too
(`(seg :rule)`), so a table's rules can carry keys of its own for its
hooks: the G3M table's signs say how they join, and its joining hook
reads that.

Then the segments are joined, with position maps in Dot's shape:
`:input-pos` gives each cell's source character, `:output-pos` each
character's first cell (or the indicator before it), plus `:cursor`.

Modes `:no-contractions` and `:compbrl-at-cursor` skip rules tagged
`:contraction`; any other mode is there in `(ctx :modes)` for your own
guards.

### Backtracking patterns

Janet's PEG commits to the first alternative that matches, so
`(+ :bot (* (! :letter) :char))` as a lookbehind never gets past `:bot`,
and `(* (+ "e" "es") :eot)` fails on "es". Wrap a form in `b/re` to
match it like a regular expression, with backtracking:

```janet
{:here "let" :before (b/re '(+ :bot (* (! :letter) :char)))}
```

It takes the same forms (strings, `set`, `range`, `*`, `+`, `?`, `any`,
`some`, `!`, `if`, grammar keywords). With `:contexts :original` on the
table, these patterns see the text's case as written (by default they
see it folded, like `:here`).

### Output passes and markers

Named markers and hooks (above) are usually simpler, but a table can
also rewrite its output in passes, as liblouis does. Dot notation may
use the virtual dots 9 and a-f. A cell with any becomes
a marker in the output (a private-use code point), which passes can
match and rewrite, and which is removed before the result is returned.
`:passes` is a list of rule lists, run in turn over the output; their
`:here` sees braille and markers, their `:to` is literal, and position
maps follow every change.

```janet
# a sign that may join the next word marks itself with dot 9 ...
{:here "the" :at :word :to "2346-9"}
# ... and a pass removes the space after the mark
:passes [[{:here (string (b/cells/utf8-encode (b/cells/units-of "9")) "⠀") :to ""}]]
```

`:length` on a rule gives the length it ranks by, when that isn't what
`:here` matches (a rule that also takes the spaces after a word).

### Back-translation by search

```janet
(b/back-search t braille)                       # with the table's word list
(b/back-search t braille :lexicon (b/load-lexicon "mine.tsv"))
(b/use-lexicon "mine.tsv")                      # from now on, for every table
(b/use-lexicon false)                           # no word list
(b/use-lexicon nil)                             # each table's own again
(b/use-lexicon (b/word-source :known? spell-ok?))  # a spellchecker's words
```

A word source asks functions instead of a list: `:known?` (a word in,
true or false out) or `:cost` (a number, 0 for the commonest, or nil),
so a spellchecker's dictionary, with the user's own words, decides what
is a word. The table's word list still supplies what a checker can't:
which letters could start a word, and how English spells, for words
nobody knows. Answers are remembered.

Back-search reads braille that rules alone can't: it proposes readings from the
forward rules without their contexts and keeps the cheapest one whose
forward translation gives the braille back. Where several do, it prefers
known words (and words made from them), fewer words, ordinary spelling,
and punctuation only where a mark makes sense. Braille that spells out
what the code would contract (⠏⠇⠑⠁⠎⠑ for please, ⠹⠔⠅ for think, where
G3M writes ⠏⠇⠂⠵ and ⠹⠅) is read too, since a writer may decline any
contraction: where no reading gives the braille back as the code writes
it, one is accepted if it does with its letters read one by one written
uncontracted (`translate`'s `{:uncontracted spans}` mode). Only braille
that still can't be read is left as it is. A word list is a file of
`word<TAB>cost` lines (0 for the commonest), or of words alone, most
common first; `braille/data/words-en-au.tsv`, Australian English from SCOWL, is
G3M's (see `braille/data/README.md`). A table can help it:

- `:back-by-search true`: its braille reads back by search
  (`b/back-translate`, and so the command and Dot, then use it), and
  `:lexicon-file`, its word list.

- `:search-space-ok (fn [left right] ...)`: may a space between these
  two pieces leave no blank? Each piece has `:rules`, the rules it reads
  back. Without it no space vanishes: every space in the print is a
  blank in the braille. The joining module supplies one from the signs'
  `:joins`; with it, words joined that way aren't checked one by one.
- `:search-spans [{:open "⠠⠠" :close "⠠⠄" :print string/ascii-upper}]`:
  read what lies between as its own text, then transform it.
  Punctuation touching the span is read with it. `:respell [["⠊⠁⠄"
  "⠠⠄"] ["⠊⠁$" "⠠"]]`: braille written differently inside the span
  (anywhere, or with `$` at its end), read as what it stands for.
- `:search-caps-dot 0x40` and `:search-caps-skip [0x2830]`: capitals are
  a dot on the sign's first cell, perhaps after these cells.
- `:search-pieces` and `:search-variants`: more readings for cells.
  `:search-pieces-at` (fn [cells i]) reads pieces of any length itself
  (the escape module's). `:search-inside [["⣌" "⠐⠂"]]`: braille a writer
  may type between cells for what the table writes there.

See `braille/tables/g3m/NOTES.md` for how it does on G3M.

#### The word index

```janet
(b/build-word-index t)        # about four minutes for 160,000 words
(b/back-search t braille)     # known words now read by lookup
```

`build-word-index` translates every word in the table's word list (or
`:lexicon`) once and keeps braille → word on disk, in `$BRAILLE_CACHE`,
else `$XDG_CACHE_HOME/janet-braille`, else `~/.cache/janet-braille`.
Back-search then reads a chunk of braille between blanks by lookup:

- the whole chunk;
- else a word inside it, with up to three cells of punctuation taken
  off each end;
- else the search as before.

A word found with punctuation or a capital added is used only if it
translates back to the chunk. Cells taken off the ends are read only
as punctuation, never as letters.

The index is named for everything its braille depends on: the
library's and the table's sources, the word list and the table's
settings. Change any of them and back-search goes back to searching
until the index is built again. Building again replaces the table's
older indexes. An editor can build it in the background with the
command below.

It isn't used for a table that joins words (`:search-space-ok`, as in
full G3M), since there a chunk may be two words that read the same as
one rare word (in a, ina). For G3M without sequencing
(`braille/tables/g3m-flat.janet`) it cuts back-translation of prose from about
11 to 4 ms a line.

Back-search also remembers each chunk it has read, unread ones
included, so text read again (an editor's unchanged lines) costs
almost nothing. The memory is per table, emptied when a setting
changes or after 50,000 chunks.

## Writing a table

A table relies on the library for what it does, and holds only the
code's own data and judgement. When a table seems to need something
new, decide first whether it is general enough for the library (a rule
key, a module, a search option) and add it there if so; only what is
truly one code's own stays in the table. The two tables here are
written that way: their signs are data in alphabetical order, each
saying where it applies, with the few predicates that need judgement
named in a file beside them.

## Table modules

A table is a plain Janet source module that defines `table`, so it can
define helper functions for its `:when`s and import other tables.
`(b/load-table "path/to/mine.janet")` loads one (cached by path). A
built table also works as a module of another:

```janet
(import ./ueb)

(defn- at-line-start? [m] ...)

(def table
  (b/table :modules [ueb/table]
           :rules [{:here "- " :when at-line-start? :to "456-256-0"
                    :back {:here "⠸⠲⠀" :to "- "}}]))
```

A table module's public `var`s are its settings, for choices a code
leaves to the writer. `(b/table-settings path)` lists them with their
docs, and `(b/set-table-setting path name value)` changes one for the
loaded table. G3M's are `short-signs-alone` (see
`braille/tables/g3m/NOTES.md`), `ear-as-ea`, `accented-letters` and `dash-are`
for writing, and `dropped-e` and `ise-ize` for back-translation's
spelling where the braille allows either (knowledgeably or
knowledgably, realise or realize); `bin/braille -t g3m -S` lists them
with what they do.

A table's `:search-respell` (fn [word helpers]) gives back-search a word's
preferred spelling; a change is kept only where the braille stays the
same.

## Editors

`(b/translate-text t text :cache c)` translates a document line by line
for an editor that shows print and braille side by side. Each line is
translated on its own (nothing joins across a line break, and line
breaks come out as they went in), and with the same `:cache` table on
every call only the lines that changed are translated again: on a
document of 800 lines a one-character edit costs about 8 ms, against two
seconds for the whole. `:back true` reads braille back; `:cursor` and
`:modes` work as for `translate`. `b/output-pos-of` and `b/input-pos-of`
map positions between the two sides. A table setting change empties
the cache.

## Command line

`bin/braille` translates a file or a pipe, line by line:

```
bin/braille -i story.txt -o story.brl            # UEB grade 2
bin/braille -t g3m < story.txt > story.brl       # in a pipe
bin/braille -b -i story.brl                      # back to text
bin/braille -b -t g3m < story.brl                # G3M reads back by search
bin/braille -t mine.janet -i story.txt           # any table file
bin/braille -t g3m -s short-signs-alone=false    # a table setting
bin/braille -t g3m -S                            # the table's settings
bin/braille -t g3m-flat --build-index            # known words read back by lookup
bin/braille -l                                   # the tables
```

`-i`/`--input` and `-o`/`--output` default to standard input and output;
`-t`/`--table` is a table name or file (default ueb-g2); `-b`/`--back`
reads braille back. A table read back by search (G3M) prefers readings
made of real words, from its own word list; `-w`/`--words FILE` (or
`BRAILLE_WORDS` in the environment) sets another, and `-w none` none.

`jpm install` (as root if need be) installs it for every Janet program,
as `braille`, with the tables.

## Tables

### UEB grade 2: `braille/tables/ueb-g2.janet`

Unified English Braille, contracted, modelled on liblouis's
en-ueb-g2.ctb and kept to *The Rules of Unified English Braille* (ICEB,
3rd edition 2024): every contraction with its
placement rules, capitals, numbers, grade 1 indicators, punctuation and
accented letters, in both directions.

The contractions are in `braille/tables/ueb-g2/signs.janet`, one struct each in
alphabetical order, saying where each applies:

```janet
{:here "be" :to "23" :at :alone :when lower-strict?
 :tags [:wordsign :lower :strict] :back {:when back-contact-strict?}}
{:here "be" :to "23" :at :begins :when be-syllable? :tags [:groupsign :lower]}
```

The predicates they name are in `braille/tables/ueb-g2/predicates.janet`, with
the sections they implement:

- `alone?`: standing alone (§2.6), with 's, 'd, n't and the like
- `lower-strict?`, `lower-loose?`: the contact rule for be, were, his,
  was, in, enough (§10.5), and `back-contact-strict?` and
  `back-contact-loose?` for the same in braille
- `be-syllable?`, `con-syllable?`, `dis-syllable?`: lower groupsigns
  only as syllables (§10.6)
- `no-sign-lost?` and its kin, built on `overlapped?`: a contraction
  gives way when it would cost a longer one starting inside it (e-ar,
  e-f-for, t-o-n-er, busi-ness), using the lookahead described above
- `shortform-in-word?`: shortforms in longer words (§10.9.2-3); in
  back-translation only before known suffixes, as braille alone can't
  tell al-l (all) from also-l
- in `ueb-g2.janet`, with letters, punctuation and the rules that aren't
  one sign: a guard keeping letters after digits uncontracted (15th)

Checked against liblouis's en-ueb-g2.ctb:

| test set | same as liblouis | round trip |
| --- | --- | --- |
| 20,000 most common English words | 99.7% | 99.8% |
| *Pride and Prejudice* and *Alice* (2,200 lines, tuned on) | 98.4% | 99.5% |
| *Sherlock Holmes* (1,500 lines, held out) | 99.3% | 99.9% |
| Dot's README (technical text) | 92.4% | 96.8% |

Most of what's left needs knowledge of words rather than rules:
compounds whose parts shouldn't be bridged (south-east, light-house),
prefixes (re-act), and names (Indonesia, Colonel). A list of such words
would be the next step.

Speed, on a Raspberry Pi 5: about 5.5 ms a line of prose forward and
3 ms back; the table loads in 40 ms.

`examples/ueb-mine.janet` shows a personal table built on it.

### G3M: `braille/tables/g3m.janet`

Grade 3 Modern, Ben van Poppel's highly contracted 8-dot English code.
Its signs are in `braille/tables/g3m/signs.janet`: one struct per sign, in
alphabetical order, each saying in words where it applies and how it
joins its neighbours, for example

```janet
{:here "among" :to "5-1" :at :word :joins :next
 :join-except ["still" :lower-prefix]}
```

The mechanisms (joining, the silent-e flag, dot-7 capitals and the
capital phrase, the letter sign) are in `braille/tables/g3m.janet`. Against the
corrected en-g3m.ctb it matches all 20,000 test words and every test
line without a capital phrase, which only this table writes.
Back-translation is by search: 96% of held-out lines come back exactly,
at about 90 ms a line (a Raspberry Pi 5).
`braille/tables/g3m/NOTES.md` has the details and the corrections made to v0.90.

### G3M variants and UEB with G3M's characters

- `braille/tables/g3m-verbatim.janet`: G3M's verbatim layer, for source code,
  web addresses and anything else best read character by character.
  One cell per character, from G3M's own letters (dot-7 capitals),
  digits (dot 8) and §2 symbols; no contractions or indicators. ? is
  plain ⠦ only after a letter or digit and ⢦ elsewhere, so ⠦ starting a
  word is “. Back-translation is one-to-one and ASCII reads back
  exactly. `braille/tables/g3m/make-verbatim-ctb.janet` writes its liblouis
  twin, `en-g3m-verbatim.ctb`, from the same definitions.
- `braille/tables/ueb-g2-g3m.janet`: UEB grade 2's contractions with G3M's
  8-dot characters: dot-7 capitals, capital words spelt out and capital
  phrases (§1.2), dot-8 digits with no numeric indicator, G3M's
  punctuation and symbols, and dot 8 on a mark wherever it could be
  misread (google⢲com, 5⢒15, a straight quote that doesn't open or
  close a quote ⢶, ./ ⢲⣌). Read back rule by rule.
- `braille/tables/g3m-flat.janet`: G3M without sequencing (experimental),
  built by `g3m.janet`'s `make-table` with `:sequencing false`, so it is
  G3M in everything else, settings included.
- `braille/tables/g3m/make-able-ctb.janet`: writes en-g3m.ctb's rules for short
  forms before -able/-ible (they drop that a or i) from the G3M table's
  own `able-rules`, so the two tables agree.

### Others

- `examples/computer.janet`: US computer braille as one char-map rule.

## Modules

Each is made by its file's `module`, with options over its defaults,
and goes in a table's `:modules`: `(capitals/module)`,
`(numbers/module {:sign "3456"})`.

- `braille/modules/capitals`: capital letter, word and passage
  indicators and the terminator, both ways. Defaults are UEB's.
- `braille/modules/dot-capitals`: capitals as a dot on a sign's first
  cell (G3M §1.2): capital words spelt out letter by letter, capital
  phrases between indicators, and back, cells matched with the dot off
  (the table option `:back-fold`, the braille counterpart of `:fold`)
  and the capitals put back by a hook. Defaults are G3M's.
- `braille/modules/numbers`: whole numbers with a numeric indicator,
  both ways, and a tag on a letter after a number that could be read
  as a digit. Defaults are UEB's.
- `braille/modules/grade-1`: the grade 1 indicator before whatever is
  tagged `:needs-grade-1`, and back; `(grade-1/module letter-of)`,
  where `letter-of` reads an indicated cell. Defaults are UEB's.
- `braille/modules/emphasis`: one indicator for bold, italic and
  underline alike, from the spans passed to `translate`, and back by
  search. Defaults are G3M's.
- `braille/modules/joining`: signs written joined to the word before
  or after them (G3M's sequencing): rule keys `:joins`, `:join-only`,
  `:join-except`, with `:needs-next-word` and `:between-words` for where
  they apply, and the matching option for back-search.
- `braille/modules/escape`: a character no rule writes, as liblouis
  writes it (`'\xhhhh'`, through the table's own signs), and back, rule
  by rule and by search; `(escape/module dots-of)`.

Not modules:

- `braille/modules/accents`: a character set:
  `(accents/chars letters)` gives accented and other modified Latin
  letters as UEB writes them (§4.2–4.6), the modifier then the plain
  letter (é ⠘⠌⠑, ø ⠈⠡⠕, æ ⠁⠘⠖⠑, ß ⠨⠮), for a `char-map` of any table's
  letters. UEB uses it; G3M does with its `accented-letters` setting.
- `braille/compat`: Dot's `louis-*` functions. A table name ending in
  `.janet` is loaded as a table module, so a Dot mode can name its
  table file directly. Not from liblouis: `braille-use-words` (a
  word-list file) and `braille-use-spellchecker` (a function saying
  whether a word is known), for Dot's settings for back-translation by
  search.

## Tests

`jpm test` runs every test, `test/test-*.janet`; each can also be run on
its own (`janet test/test-g3m.janet`). They cover the rule model, the
API, the command, translate-text, emphasis, escapes, the word index,
and UEB, G3M and its variants both ways.

The tools in `tools/` measure a table against liblouis, a corpus or
itself:

```
python3 tools/check.py braille/tables/g3m.janet path/to/en-g3m.ctb test/data/prose-held.txt
python3 tools/linediff.py braille/tables/g3m.janet path/to/en-g3m.ctb test/data/prose-dev.txt
python3 tools/check-search.py braille/tables/g3m.janet CORPUS test/data/words-20k.txt
janet tools/collisions.janet braille/tables/g3m.janet test/data/words-20k.txt
python3 tools/make-liblouis-yaml.py path/to/en-g3m.ctb en-g3m.yaml
python3 tools/check.py braille/tables/ueb-g2.janet en-ueb-g2.ctb test/data/prose-held.txt -v 20
python3 tools/worddiff.py braille/tables/ueb-g2.janet en-ueb-g2.ctb test/data/prose-dev.txt
python3 tools/backdiff.py braille/tables/ueb-g2.janet test/data/prose-dev.txt
janet tools/bench.janet braille/tables/ueb-g2.janet test/data/prose-held.txt
```

`check.py` compares a table with a liblouis table (a name on liblouis's
path, or a path) and checks round trips. liblouis's translations are
cached beside each corpus, so liblouis is only needed to make new ones;
then the scripts need its Python module, `louis`, which liblouis's
`python` folder holds if it isn't installed (put that folder on
`PYTHONPATH`). `worddiff.py` and `backdiff.py` list the words that
differ, most frequent first. `check-search.py` round-trips a corpus
through back-translation by search, and `collisions.janet` lists words
a table writes alike. `make-liblouis-yaml.py` writes liblouis's own
YAML tests for en-g3m.ctb from the G3M test data. `bench.janet` times a
table both ways (by search, for a table read back so).

The test texts are from Project Gutenberg (public domain); the word
lists are from github.com/first20hours/google-10000-english.

## Licence

janet-braille is free software: you may copy and change it under the
GNU General Public License, version 3 or (at your option) any later
version; see `COPYING`. Assistive software should never be sealed
behind a vendor's wall, so whatever is built from this stays as open
as it is. The word list in `braille/data/` carries SCOWL's own notices.
