# Data

`words-en-au.tsv`: Australian English words with a cost each (0 for the
commonest), for back-translation by search to prefer real words where
the braille allows several readings. It is the G3M table's default
(`:lexicon-file`); `b/use-lexicon`, the command's `-w` or the
`BRAILLE_WORDS` environment variable set another.

It is made from SCOWL / the English Speller Database
(https://github.com/en-wl/wordlist) by `make-words.py`, which says how
the costs are given. The copyright notices it carries are at the top of
the file; the list may be copied and redistributed under them.

A word list of your own can be words alone, one a line, most common
first, or `word<TAB>cost` lines; lines starting with # are skipped.
