# braille/tables/g3m-verbatim.janet - G3M's verbatim layer, one cell per
# character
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

# G3M's verbatim layer: every character as G3M writes it on its own,
# with no contractions and no indicators, for typing and reading source
# code, web addresses and the like. One character, one cell (a few
# non-ASCII signs take more): letters a-z as in grade 1, capitals with
# dot 7 (§1.2), digits a-j with dot 8 (§1.3), punctuation and symbols
# as §2 gives them. Nothing contracts, so no
# mark needs an escape, except ? (below). A character G3M doesn't define
# is written as liblouis writes it, '\xhhhh'.
#
# Back-translation is one cell to one character. ? is plain ⠦ only after
# a letter or digit and takes dot 8 elsewhere, so ⠦ starting a word is “.
# Where another non-ASCII sign shares its braille with ASCII (— and --),
# the ASCII reading wins, so code always reads back exactly.

(import ../../braille :as b)
(import ./g3m :as g3m)
(import ../modules/escape)

(def letters g3m/letters)
(def digits g3m/digits)

(def capitals
  "§1.2: a capital letter is its letter with dot 7."
  (tabseq [[c d] :pairs letters] (string/ascii-upper c) (string d "7")))

(def symbols
  "§2's punctuation and symbols: G3M's own, less the letters. ? and “
  share a cell, so they have rules of their own (below)."
  (tabseq [[c d] :pairs g3m/symbols :unless (or (letters c) (index-of c ["?" "“"]))] c d))

(def- letter-or-digit-cells
  "The code points of the cells for letters (capital or not) and digits."
  (tabseq [m :in [letters capitals digits] d :in (values m)]
    (b/cells/cell->cp (b/cells/dots d)) true))

(defn- after-letter-or-digit? [m]
  (def c (get-in m [:ctx :cps (dec (m :start))]))
  (and c (or (b/grammar/letter-cp? c) (<= 48 c 57))))

(def- question-and-quote
  # ? and “ are both ⠦. ? is plain ⠦ only straight after a letter or
  # digit, and not before one (the usual place, ending a word); anywhere
  # else it takes dot 8 (⢦), as G3M's ? does before a letter or after a
  # space (§2). So ⠦ starting a word is “, and after a letter ?.
  [{:here "?" :to "2368" :after '(+ :letter (range "09")) :tags [:symbol]
    :back {:here "⢦" :to "?" :tags [:symbol]}}
   {:here "?" :to "2368" :when (fn [m] (not (after-letter-or-digit? m))) :tags [:symbol] :back false}
   {:here "?" :to "236" :tags [:symbol] :back {:here "⠦" :to "?" :tags [:symbol]}}
   {:here "“" :to "236" :tags [:symbol]
    :back {:here "⠦" :to "“" :after '(* (! :blank) :cell) :tags [:symbol]
           :when (fn [m] (not (letter-or-digit-cells (get-in m [:ctx :cps (dec (m :start))]))))}}])

(def- ascii-cells
  "The cells ASCII characters use."
  (tabseq [m :in [letters capitals digits symbols]
           [c d] :pairs m :when (< (first c) 128)]
    (first (string/split "-" d)) true))

(defn- ascii-shaped?
  "Is a non-ASCII sign made only of cells that ASCII characters use, so
  that its braille would read back as ASCII (— as --)?"
  [d]
  (all ascii-cells (string/split "-" d)))

(def table
  (b/table
    :name "G3M verbatim"
    :rules [;question-and-quote
            (b/char-map letters :tags [:letter])
            (b/char-map capitals :tags [:letter])
            (b/char-map digits :tags [:digit])
            # ASCII symbols, and the non-ASCII ones that read back as
            # themselves; a blank reads back as a space
            (b/char-map (tabseq [[c d] :pairs symbols
                                 :when (or (= c " ")
                                           (and (not= d "0")
                                                (or (< (first c) 128) (not (ascii-shaped? d)))))]
                          c d)
                        :tags [:symbol])
            # Other spaces, and non-ASCII signs made of ASCII cells:
            # forward only
            (merge (b/char-map (tabseq [[c d] :pairs symbols
                                        :when (and (not= c " ")
                                                   (or (= d "0")
                                                       (and (>= (first c) 128) (ascii-shaped? d))))]
                                 c d)
                               :tags [:symbol])
                   {:back false})]
    # A character G3M doesn't define: liblouis's escape, read back too
    :modules [(escape/module |(or (letters $) (digits $) (symbols $) "0"))]))
