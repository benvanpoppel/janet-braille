# braille/tables/g3m/make-endings.janet - mine the lists of word endings in
# endings.janet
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

# Mine the closed lists of word endings for G3M's suffix and infix
# signs (braille/tables/g3m/endings.janet) from the word list.
#
#   janet braille/tables/g3m/make-endings.janet [OUT] [MISSED]
#
# For each target sign, translates every word in braille/data/words-en-au.tsv
# and records what follows the sign to the end of the word wherever it
# contracts: those endings are the sign's list. MISSED (a TSV) gets the
# endings where the sign's letters stand after the start of a word but
# it doesn't contract, commonest words first: candidates for the list.
#
# Run it on the table as it stands; the lists keep today's contractions
# for every word in the word list, and can then be edited by hand.

(import ../../../braille :as b)
(import ./signs :as s)

(def [_ out missed-out] (dyn :args))
(def t (b/load-table "braille/tables/g3m.janet"))
(def lex (b/load-lexicon "braille/data/words-en-au.tsv"))

# The targets: the signs that have a list in endings.janet (run on the
# table as it stands, this refreshes them); the first time, the suffix
# and infix signs with a list of what may follow, and the at- series.
(import ./endings)
(def at-series ["ate" "ated" "ater" "ating" "ation" "ational" "ator"])
(defn target? [sn]
  (and (string? (sn :to))
       (or (endings/endings (string (sn :here) " " (sn :to)))
           (and (indexed? (sn :after)) (all string? (sn :after))
                (index-of (sn :at) [:not-start :ends :inside]))
           (and (index-of (sn :here) at-series) (= (sn :at) :not-start))
           (and (= (sn :here) "it") (= (sn :to) "56")))))
(defn key-of [sn] (string (sn :here) " " (sn :to)))
# Every rule of a target sign counts (it has an -ies rule of its own).
(def target-names (tabseq [sn :in s/signs :when (target? sn)] (key-of sn) true))
(def targets (filter |(and (string? ($ :to)) (target-names (key-of $))) s/signs))
(def target-keys (tabseq [sn :in targets] sn (key-of sn)))

(def found @{})    # key -> @{ending cost}
(def missed @{})   # key -> @{ending [cost word]}
(defn note [tbl k ending v]
  (def m (or (tbl k) (let [m @{}] (put tbl k m) m)))
  (def old (m ending))
  (when (or (nil? old) (< (if (indexed? v) (v 0) v) (if (indexed? old) (old 0) old)))
    (put m ending v)))

# The word list is Australian. A regional spelling mustn't stop a suffix
# contracting, so each -is- form (organisation, organising) brings its
# -iz- form with it, and each -our- word its -or- form.
(def words (table/clone lex))
(eachp [w cost] lex
  (when (string? w)
    # the stem (three letters or more), then -is- and a suffix
    (when-let [m (peg/match '(* (<- (* 3 (any (if-not (* "is" (+ "e" "ing" "ation" "ab")) 1))))
                                "is" (<- (* (+ "e" "ing" "ation" "ab") (any 1))) -1) w)]
      (def z (string (m 0) "iz" (m 1)))
      (unless (words z) (put words z cost)))
    ))

# -our- words: where a sign contracts before the -our- stem (water-
# colour), its ending with -or- (watercolor) is in the list too. Worked
# out from the -our- word, since with closed lists the -or- word can't
# contract until its ending is there.
(def our-stems
  ["ardour" "armour" "behaviour" "candour" "clamour" "colour" "demeanour"
   "endeavour" "favour" "fervour" "flavour" "glamour" "harbour" "honour"
   "humour" "labour" "neighbour" "odour" "parlour" "rancour" "rigour"
   "rumour" "saviour" "savour" "splendour" "succour" "tumour" "valour"
   "vapour" "vigour"])
(defn or-forms
  "[position or-word] for each -our- stem in w."
  [w]
  (seq [stem :in our-stems :let [i (string/find stem w)] :when i]
    [i (string (string/slice w 0 i) (string/slice stem 0 -3) "r"
               (string/slice w (+ i (length stem))))]))

(var n 0)
(eachp [w cost] words
  # Plain words only: lower-case letters, no apostrophes or hyphens.
  (when (and (string? w) (peg/match '(* (some (range "az")) -1) w))
    (++ n)
    (when (zero? (% n 5000)) (eprin "\r" n " words"))
    (def segs ((b/translate t w) :segments))
    (def used @{})
    (each seg segs
      (when-let [sn (get-in seg [:rule :sign])
                 k (target-keys sn)]
        (put used [k (seg :start)] true)
        (note found k (string (sn :here) (string/slice w (seg :end))) cost)
        (each [i o] (or-forms w)
          (when (<= (seg :end) i)
            (note found k (string (sn :here) (string/slice o (seg :end))) cost)))))
    # Where the letters stand after the start but the sign wasn't used
    (each sn targets
      (def k (key-of sn))
      (each i (string/find-all (sn :here) w)
        (when (and (> i 0) (not (used [k i])))
          (note missed k (string (sn :here) (string/slice w (+ i (length (sn :here))))) [cost w]))))))
(eprint "\r" n " words")

(def f (file/open (or out "braille/tables/g3m/endings.janet") :w))
(file/write f ``# braille/tables/g3m/endings.janet - closed lists of word endings for G3M's
# suffix and infix signs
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

# Closed lists of word endings for G3M's suffix and infix signs: a
# sign contracts only where the rest of the word, from the sign on, is
# one of its endings. Made by make-endings.janet from the word list
# (every ending the sign contracted then), and editable by hand.

(def endings
  {``)
(each k (sort (keys found))
  (file/write f (string/format "\n   %j\n   [" k))
  (var col 4)
  (each e (sort (keys (found k)))
    (def item (string/format "%j " e))
    (when (> (+ col (length item)) 76) (file/write f "\n    ") (set col 4))
    (file/write f item)
    (+= col (length item)))
  (file/write f "]"))
(file/write f "})\n")
(file/close f)

(when missed-out
  (def g (file/open missed-out :w))
  (each k (sort (keys missed))
    (each [e [c w]] (sort-by |(get-in $ [1 0]) (pairs (missed k)))
      (file/write g (string k "\t" e "\t" c "\t" w "\n"))))
  (file/close g))
(eprint (length found) " signs, " (sum (map length (values found))) " endings")
