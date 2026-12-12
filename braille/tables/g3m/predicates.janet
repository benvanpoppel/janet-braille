# braille/tables/g3m/predicates.janet - predicates G3M's signs use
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

# Predicates G3M signs use in :when (see signs.janet). Each takes the
# match m (see braille/table.janet).

(import ../../grammar :as g)
(import ../../words)

(defn previous-word
  "The word before the match, past spaces, in lower case (\"\" if none)."
  [m]
  (def cps (get-in m [:ctx :cps]))
  (var i (dec (m :start)))
  (while (and (>= i 0) (words/blank? (in cps i))) (-- i))
  (def end (inc i))
  (while (and (>= i 0) (g/letter-cp? (in cps i))) (-- i))
  (string/ascii-lower (string/from-bytes ;(slice cps (inc i) end))))

(defn not-after-the-or-into?
  "ARE, BE and IS are written out after THE or INTO (§3.3a)."
  [m]
  (not (index-of (previous-word m) ["the" "into"])))

(defn- joining-words
  "Words with a sign that joins whatever word follows (cached per table)."
  [t]
  (or (t :g3m/joining-words)
      (let [ws @{}]
        (each r (get-in t [:forward :rules])
          (when (and (= (r :joins) :next) (nil? (r :join-only)) (nil? (r :next-word))
                     (index-of (r :at) [:word :word-start]))
            (put ws (r :here) true)))
        (put t :g3m/joining-words ws)
        ws)))

(defn capital-i?
  "Is the match's last letter a capital I (am I)?"
  [m]
  (= 0x49 (get-in m [:ctx :orig-cps (dec (m :end))])))

(defn previous-word-stands-apart?
  "Is the word before the match one that doesn't join the next word
  anyway? (\"when am I\": WHEN joins AM already.)"
  [m]
  (not ((joining-words (get-in m [:ctx :table])) (previous-word m))))

# ------------------------------------------------------------------
# Dot 8 on a mark where it could be misread (§2)

(def- gap? words/space?)
(defn- closing-mark? [c]
  (or (index-of c [41 93 125 34 46 44 59 58 33 63 0x201D 0x2019 0x2026])))

(defn word-final-mark?
  "Does a ? or ! end a word: straight after a letter or digit, or after
  closing brackets, braces, parentheses or quotation marks, or other
  end-of-word punctuation (? ! . , ; : …), that follow one (word!
  word)! \"yes\"! word?! word.!), with no letter or digit next, nor
  after the run of ? and ! it is in (h??se: they stand for letters)?
  Anywhere else it takes dot 8 (a!b, ?word, word )?, a ? b, (?), 3!4)."
  [m]
  (def cps (get-in m [:ctx :cps]))
  (defn word-cp? [c] (and c (or (g/letter-cp? c) (<= 48 c 57))))
  (var i (dec (m :start)))
  (while (and (>= i 0) (index-of (get cps i) [41 93 125 34 39 0x201D 0x2019
                                              63 33 46 44 59 58 0x2026]))
    (-- i))
  (var j (m :end))
  (while (index-of (get cps j) [63 33]) (++ j))
  (and (>= i 0) (word-cp? (get cps i))
       (not (word-cp? (get cps j)))))

(defn plain-quote?
  "Is a straight double quote an ordinary opening or closing one? It
  opens after a space or a dash (or the start), with something other
  than a closing mark next; it closes after a word (a letter or digit,
  or a mark that follows one), with a space, a dash or a closing mark
  next (or the end). Anywhere else it takes dot 8: \" \" would read as
  WERE, \\\"x as GG."
  [m]
  (def cps (get-in m [:ctx :cps]))
  (def i (m :start))
  (def before (get cps (dec i)))
  (def before2 (get cps (- i 2)))
  (def after (get cps (m :end)))
  (def dash? |(index-of $ [45 0x2013 0x2014]))
  (def wordy? |(and $ (or (g/letter-cp? $) (<= 48 $ 57))))
  (def mark? |(and $ (not (gap? $)) (not (wordy? $))))
  (or # one of a pair around a single mark or symbol ("[" ","): plain on
      # both sides, whatever the mark inside takes
      (and (mark? after) (= 34 (get cps (inc (m :end)))) (not (wordy? before))
           (not (wordy? (get cps (+ 2 (m :end))))))
      (and (mark? before) (= 34 before2) (not (wordy? (get cps (- i 3))))
           (not (wordy? after)))
      (and (or (gap? before) (dash? before))
           (not (gap? after)) (not (closing-mark? after)))
      (and (or (wordy? before)
               # past closing marks (and ') to a word: please.'"
               (do (var k (dec i))
                 (while (and (>= k 0) (or (closing-mark? (in cps k)) (= (in cps k) 39))
                             (not= (in cps k) 34))
                   (-- k))
                 (and (< k (dec i)) (wordy? (get cps k))))
               (and (dash? before) (not (gap? before2))))
           (or (gap? after) (dash? after) (closing-mark? after)))))

(defn starts-text?
  "Starting a word (after a space, the start or an opening mark) with
  more than a space after: . there (./x) would read as DIS."
  [m]
  (def cps (get-in m [:ctx :cps]))
  (def before (get cps (dec (m :start))))
  (and (or (gap? before) (index-of before [40 91 123 34 39 0x201C 0x2018 47]))
       (not (gap? (get cps (m :end))))))
