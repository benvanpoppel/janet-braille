# Testing janet-braille

`jpm test` runs every test, `test/test-*.janet`; each can also be run on
its own (`janet test/test-g3m.janet`), once `jpm run native` has built
the C module into the source tree (`braille/native.so`). They cover the rule model, the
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
