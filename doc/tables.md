# The tables

The tables that come with janet-braille, in `braille/tables/`: what
each writes, how it was made, and how it compares with liblouis's.


## UEB grade 2: `braille/tables/ueb-g2.janet`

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
  e-f-for, t-o-n-er, busi-ness), using the lookahead described in `doc/reference.md` (Asking the matcher)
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

## G3M: `braille/tables/g3m.janet`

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

## G3M variants and UEB with G3M's characters

- `braille/tables/g3m-verbatim.janet`: G3M's verbatim layer, for source code,
  web addresses and anything else best read character by character.
  One cell per character, from G3M's own letters (dot-7 capitals),
  digits (dot 8) and §2 symbols; no contractions or indicators. ? is
  plain ⠦ only after a letter or digit and ⢦ elsewhere, so ⠦ starting a
  word is “. Back-translation is one-to-one and ASCII reads back
  exactly. `braille/tables/g3m/make-verbatim-ctb.janet` writes its liblouis
  twin, `en-g3m-verbatim.ctb`, from the same definitions, and with it
  `en-g3m-chars.uti`, the characters all three G3M liblouis tables
  include: small letters, digits, punctuation and symbols.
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
  own `able-rules`, so the two tables agree. Which short forms take
  -able or -ible, and with which vowel, is the hand-editable list in
  `braille/tables/g3m/able-vowels.janet`.

## Others

- `examples/computer.janet`: US computer braille as one char-map rule.
