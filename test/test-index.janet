# test/test-index.janet - tests: the word index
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

# The word index (build-word-index): known words read back by lookup,
# with capitals and punctuation, in a table that doesn't join words.
(import ../braille :as b)
(def dir (string (os/cwd) "/test/.cache-" (os/time)))
(os/setenv "BRAILLE_CACHE" dir)
(def t (b/load-table "braille/tables/g3m-flat.janet"))
(def lex (b/load-lexicon "test/data/index-words.tsv"))
(var failures 0)
(defn check [what got want]
  (unless (= got want) (++ failures) (eprintf "%s: want %j got %j" what want got)))

(check "no index yet" (b/word-index-for t lex) nil)
# Building removes only this table's older indexes: not other files, nor
# other tables' indexes, in either naming.
(os/mkdir dir)
(def others ["notes.txt" "g3m.1n2n3.idx" "g3m-4n5n6.idx"])
(each f others (spit (string dir "/" f) "x"))
(spit (string dir "/g3m-flat-7n8n9.idx") "old")
(def r (b/build-word-index t :lexicon lex))
(check "others kept" (all |(os/stat (string dir "/" $)) others) true)
(check "own old index gone" (os/stat (string dir "/g3m-flat-7n8n9.idx")) nil)
(each f others (when (os/stat (string dir "/" f)) (os/rm (string dir "/" f))))
(check "words indexed" (r :entries) 9)
(check "kept on disk" (truthy? (os/stat (r :path))) true)
(each text ["Hello, world!" "It is faced." "\"Facing\" hello" "I wouldn't."]
  (def br ((b/translate t text) :braille))
  (check text ((b/back-search t br :lexicon lex) :text) text))
# Cells taken off a word are only punctuation: SUCH AS (⠎⠡⠵) is not
# the indexed sch with ⠵ read as letters.
(let [br ((b/translate t "such as it") :braille)]
  (check "such as" ((b/back-search t br :lexicon lex) :text)
         ((b/back-search t br :lexicon lex :index false) :text)))
# A second build replaces the first; a changed setting means another key.
(b/build-word-index t :lexicon lex)
(check "one index kept" (length (os/dir dir)) 1)
(b/set-table-setting "braille/tables/g3m-flat.janet" "ear-as-ea" false)
(check "a setting changes the key" (b/word-index-for t lex) nil)
(b/set-table-setting "braille/tables/g3m-flat.janet" "ear-as-ea" true)
(check "back to the first" (truthy? (b/word-index-for t lex)) true)
(each f (os/dir dir) (os/rm (string dir "/" f)))
(os/rmdir dir)
(if (zero? failures) (print "index: all passed") (do (eprint failures " failed") (os/exit 1)))
