# test/test-api.janet - tests: the library's API, its caches and
# versions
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

# The library as an app sees it: the cursor, loaded tables shared by
# every fiber and forgotten on request, word sources, the grade 1
# indicator's numeric sign, and the version.
(import ../braille :as b)
(import ../braille/compat)
(import ../braille/modules/numbers)
(import ../braille/modules/grade-1)

(var failures 0)
(defn check [what got want]
  (unless (deep= got want) (++ failures) (eprintf "FAIL %s\n  want %q\n  got  %q" what want got)))

(def path "braille/tables/ueb-g2.janet")
(def t (b/load-table path))

# A cursor past the last character is past the last cell, as in
# translate-text.
(check "cursor inside" ((b/translate t "cat" 2) :cursor) 2)
(check "cursor at the end" ((b/translate t "cat" 3) :cursor) 3)
(check "cursor, empty text" ((b/translate t "" 0) :cursor) 0)
(check "translate-text agrees" ((b/translate-text t "cat" :cursor 3) :cursor) 3)

# Every fiber sees the same loaded tables, whatever its environment.
(check "a fiber shares tables" (resume (fiber/new (fn [] (b/load-table path)))) t)

# forget-tables (and Dot's louis-free) load them afresh.
(b/forget-tables)
(def t2 (b/load-table path))
(check "forgotten" (= t t2) false)
(compat/louis-free)
(check "louis-free forgets" (= t2 (b/load-table path)) false)

# A word source asks about each word once, unknown words included.
(def asked @{})
(def ws (b/word-source :known? (fn [w] (put asked w (inc (get asked w 0))) (= w "cat"))))
(def g (b/load-table "braille/tables/g3m.janet"))
(b/back-search g ((b/translate g "cat zqx") :braille) :lexicon ws)
(b/back-search g ((b/translate g "cat zqx") :braille) :lexicon ws :index false)
(check "known word asked once" (asked "cat") 1)
(check "unknown words asked once" (all |(= 1 $) (values asked)) true)

# The grade 1 indicator after a number: the numbers module's sign, or
# none at all.
(defn letter-of [c] (when (= c "⠁") "a"))
(defn number-rules [m] (length (filter |(= 1 ($ :priority)) (m :back-rules))))
(check "UEB's numeric sign" (number-rules (grade-1/module letter-of)) 1)
(check "no numeric sign" (number-rules (grade-1/module letter-of {:number-sign false})) 0)
(def other (b/table :modules [(numbers/module {:sign "3456-3456"})
                              (grade-1/module letter-of {:number-sign "3456-3456"})]
                    :rules [(b/char-map {"a" "1"})]))
(check "another numeric sign, back" ((b/back-translate other ((b/translate other "3a") :braille)) :text) "3a")

# The version is the package's.
(def project (find |(and (tuple? $) (= (first $) 'declare-project))
                   (parse-all (slurp "project.janet"))))
(check "version" b/version ((struct ;(slice project 1)) :version))
(check "louis-version" (compat/louis-version) (string "janet-braille " b/version))

(if (zero? failures) (print "api: all passed") (do (eprint failures " failed") (os/exit 1)))
