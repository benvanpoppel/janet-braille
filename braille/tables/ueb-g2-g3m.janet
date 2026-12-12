# braille/tables/ueb-g2-g3m.janet - UEB grade 2 with G3M's characters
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

# UEB grade 2 with G3M's characters: UEB's contractions as they are
# (braille/tables/ueb-g2.janet), with G3M's 8-dot way of writing everything
# else, for readers who don't mind UEB's contractions but would rather
# not read its symbols:
#
# - capitals with dot 7, capital words spelt out and capital phrases
#   between ⠠⠠ and ⠠⠄ (G3M §1.2), not UEB's indicators;
# - digits a-j with dot 8 (§1.3), with no numeric indicator;
# - punctuation and symbols as G3M writes them (§2), one cell each
#   (@ ⣁, & ⣯, ( ⢆), with dot 8 on a mark where it could be misread,
#   inside a word or spaced (google.com ⠛⠕⠕⠛⠇⠑⢲⠉⠕⠍), and the dot-6
#   escape for ; and >;
# - " is always ⠶; ‘ and ’ are ⣄ and ⣠.
#
# Letters standing alone take UEB's grade 1 indicator ⠰, and accented
# letters UEB's modifiers. A character neither defines is written as
# liblouis writes it, '\xhhhh'.

(import ../../braille :as b)
(import ../grammar :as g)
(import ../words)
(import ../modules/dot-capitals)
(import ../modules/grade-1)
(import ../modules/escape)
(import ./ueb-g2 :as ueb)
(import ./g3m :as g3m)
(import ./g3m/signs :as g3m-signs)
(use ./ueb-g2/predicates)

(def- ubr "Unicode braille for dot notation." b/cells/braille)

# ------------------------------------------------------------------
# Characters

(def digits g3m/digits)

(def symbols
  "G3M's punctuation and symbols (§2), less the letters, the other
  spaces (below) and ’ (a rule of its own)."
  (tabseq [[c d] :pairs g3m/symbols
           :unless (or (ueb/letters c) (and (= d "0") (not= c " ")) (= c "’"))]
    c d))

# Non-ASCII signs whose braille is ASCII's (— is --, → is ->): forward
# only, so code reads back exactly.
(def- ascii-shaped ["—" "←" "→" "⇐" "⇒"])

(def- digit-cell
  "A digit's cell, a-j with dot 8 (one cell is three bytes, so not a set)."
  ~(+ "⢁" "⢃" "⢉" "⢙" "⢑" "⢋" "⢛" "⢓" "⢊" "⢚"))

(def- g3m-punctuation
  "G3M's rules for punctuation in context: dot 8 where a mark could be
  misread (inside a word, spaced, between digits, a straight quote that
  neither opens nor closes a quote, . starting a word), the dot-6
  escapes, the spaced dash; each reads back as its mark wherever it
  stands, but for the plain . , : between digits (3.14), which read back
  so only there: elsewhere their cells are UEB's."
  (seq [sn :in g3m-signs/signs
        :unless (some |(or (<= 97 $ 122) (<= 65 $ 90)) (sn :here))]
    (def between-digits (and (sn :priority) (index-of (sn :to) ["2" "25" "256"])))
    (merge (g3m/sign-rule sn)
           {:back (cond
                    (index-of (string/trim (sn :here)) ascii-shaped) false
                    between-digits
                    {:here (ubr (sn :to)) :to (sn :here) :tags [:symbol]
                     :before digit-cell :after digit-cell :priority 1}
                    {:here (ubr (sn :to)) :to (sn :here) :tags [:symbol]})})))

# UEB rules this table writes its own way: its symbols, its quotes, and
# the grade 1 indicator for : ; . (here they take dot 8 instead).
(defn- ueb-only? [r]
  (or (and (r :pairs) (get (r :pairs) ","))
      (index-of (r :here) ["\"" "‘" "’" "“" "”"])
      (= (r :here) '(set ":;"))
      (and (= (r :here) ".") (index-of :needs-grade-1 (get r :tags [])))))

(def rules
  @[;(filter |(not (ueb-only? $)) ueb/rules)
    (b/char-map digits :tags [:digit])
    (b/char-map (tabseq [[c d] :pairs symbols :unless (index-of c ascii-shaped)] c d) :tags [:symbol])
    (merge (b/char-map (tabseq [[c d] :pairs symbols :when (index-of c ascii-shaped)] c d) :tags [:symbol])
           {:back false})
    ;g3m-punctuation
    # ’ closes a quote where UEB says it does (after punctuation, or
    # after a letter with no letter following when ‘ opened it); else it
    # is the apostrophe.
    {:here "’"
     :when (fn [m]
             (def cps (get-in m [:ctx :cps]))
             (def before (get cps (dec (m :start))))
             (and (not (letter? (get cps (m :end))))
                  (or (index-of before closing)
                      (and (letter? before)
                           (let [open (last (keep |(when (index-of (in cps $) [0x2018 0x2019]) (in cps $))
                                                  (range 0 (m :start))))]
                             (= open 0x2018))))))
     :to "678" :tags [:symbol]
     :back {:here (ubr "678") :to "’" :tags [:symbol]}}
    {:here "’" :to "3" :tags [:symbol] :back false}])

(def back-rules
  # UEB's, but for its own escape for unknown characters
  (filter |(not (index-of :undefined (get $ :tags []))) ueb/back-rules))

# ------------------------------------------------------------------
# Word boundaries in braille, for back-translation: UEB's, with G3M's
# punctuation cells.

(def- closing-cells
  (map ubr ["2" "23" "25" "256" "235" "236" "356" "2356" "3" "36" "567" "35678" "145678" "678"
            "3568"]))
(def- opening-cells (map b/cells/dots ["238" "23678" "123478" "236" "378" "2356" "3" "36" "6" "56"
                                       # the dot-8 marks: :display, ./x, "'Have
                                       "28" "258" "2568" "2358" "2368" "23568" "3568"]))

(def back-grammar
  {:eow ~(+ :eot (if (+ :blank ,(ubr "36")) 0)
            (* (some (+ ,;closing-cells)) (+ :eot (if :blank 0)))
            (if (* (some (+ ,;(filter |(not= $ (ubr "36")) closing-cells)))
                   (+ ,(ubr "36") ,(ubr "36-36"))) 0)
            # 's 'd 't 'll 're 've 'm
            (if (* ,(ubr "3") (+ ,;(map ubr ["234" "145" "2345" "123-123" "1235-15" "1236-15" "134"]))
                   (+ :eot :blank (some (+ ,;closing-cells)))) 0))
   :bow (b/check (fn [ctx p]
                   (var i (dec (g/cp-index ctx p)))
                   (def cps (ctx :cps))
                   (while (and (>= i 0) (index-of (- (in cps i) 0x2800) opening-cells)
                               (not= (in cps i) (+ 0x2800 (b/cells/dots "36"))))
                     (-- i))
                   (or (< i 0) (= (in cps i) 0x2800) (= (in cps i) (+ 0x2800 (b/cells/dots "36"))))))})

# ------------------------------------------------------------------

(defn- plain-cell
  "What one cell means after a grade 1 indicator: a letter, or a
  one-cell punctuation mark."
  [cell]
  (or (ueb/letter-of-cell cell)
      (get {(ubr "25") ":" (ubr "23") ";" (ubr "256") "." (ubr "2") ","} cell)))

(defn- after-digit-guard
  "Letters straight after a number are not contracted (15th, 3rd)."
  [m]
  (not (and (index-of :contraction (m :tags)) (words/after-digit? m))))

(def table
  (b/table
    :name "UEB grade 2 with G3M characters"
    :guards [after-digit-guard]
    :back-grammar back-grammar
    :modules [# > is ⡢ after a letter or digit (anything but a blank or
              # opening mark): there it isn't a capital EN.
              (dot-capitals/module
                {:literal (fn [cp i cps]
                            (def prev (when (> i 0) (- (in cps (dec i)) 0x2800)))
                            (and (= cp (+ 0x2800 (b/cells/dots "267"))) prev
                                 # ⠠⡢ is the escaped >
                                 (or (= prev (b/cells/dots "6"))
                                     (and (not= prev 0) (not (index-of prev opening-cells))))))})
              # no numeric indicator: digits carry dot 8
              (grade-1/module plain-cell {:number-sign false})
              # A character neither defines: liblouis's escape, both ways
              (escape/module |(or (ueb/letters $) (digits $) (symbols $) "0") {:capital-dot 0x40})]
    :rules rules
    :back-rules back-rules))
