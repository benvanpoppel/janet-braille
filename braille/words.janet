# braille/words.janet - where a word stands: the :alone, :part and
# :spaced positions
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

# Where a word stands: tests behind the :at positions :alone, :part and
# :spaced, for rules and for tables' own predicates.

(import ./cells)
(import ./grammar :as g)

(def default-alone
  "What may surround a word standing alone (UEB §2.6, and English
  generally): opening punctuation before it; closing punctuation and an
  apostrophe ending ('s 'd 'll ...) after it; then a space, a dash or the
  edge of the text. A table may give its own as :alone, with any of these
  keys."
  {:opening (cells/utf8-decode "([{\"“‘'")
   :closing (cells/utf8-decode ")]}\"”’',;:.!?…")
   :dashes (cells/utf8-decode "-‐‑–—")
   :endings (map cells/utf8-decode ["s" "d" "t" "ll" "re" "ve" "m"])})

(defn blank?
  "Is c a space of any kind (a space, tab, line end or no-break space)?
  Each is written as a blank cell."
  [c]
  (truthy? (index-of c [32 9 10 13 0xA0])))
(defn space? "A blank, or the edge of the text (c nil)." [c] (or (nil? c) (blank? c)))
(defn letter? [c] (and c (g/letter-cp? c)))
(defn digit? [c] (and c (<= 48 c 57)))
(defn apostrophe? [c] (or (= c 39) (= c 0x2019)))

(defn letter-words
  "[start end] of each word of letters in cps: runs of letters, with an
  apostrophe between two letters kept inside (ALICE’S is one word)."
  [cps]
  (def n (length cps))
  (def out @[])
  (var i 0)
  (while (< i n)
    (if (letter? (in cps i))
      (let [s i]
        (while (and (< i n) (or (letter? (in cps i))
                                (and (apostrophe? (in cps i)) (> i s)
                                     (letter? (get cps (inc i))))))
          (++ i))
        (array/push out [s i]))
      (++ i)))
  out)

(defn after-digit?
  "Does the word the match is in run back, through letters only, to a
  digit? Letters straight after a number (15th, 4chan) are written
  without contractions in UEB and G3M."
  [m]
  (def cps (get-in m [:ctx :cps]))
  (var i (dec (m :start)))
  (while (and (>= i 0) (letter? (in cps i))) (-- i))
  (and (>= i 0) (digit? (in cps i))))

(defn- alone-settings
  "The table's :alone settings over the defaults, for a match or ctx."
  [m-or-ctx]
  (def t (or (get-in m-or-ctx [:ctx :table]) (m-or-ctx :table)))
  (merge default-alone (get t :alone {})))

(defn alone-before?
  "Does nothing but opening punctuation come between code point i and a
  space, a dash or the start of the text?"
  [cps i &opt settings]
  (def s (or settings default-alone))
  (var j (dec i))
  (while (and (>= j 0) (index-of (in cps j) (s :opening))) (-- j))
  (or (< j 0) (space? (in cps j)) (index-of (in cps j) (s :dashes))))

(defn alone-after?
  "Does nothing but an apostrophe ending and closing punctuation come
  between code point i and a space, a dash or the end of the text?"
  [cps i &opt settings]
  (def s (or settings default-alone))
  (var j i)
  (def n (length cps))
  (when (and (< (inc j) n) (apostrophe? (in cps j)))
    (when-let [e (find |(and (deep= (tuple/slice cps (inc j) (min n (+ j 1 (length $))))
                                     (tuple/slice $))
                             (not (letter? (get cps (+ j 1 (length $))))))
                       (s :endings))]
      (+= j (inc (length e)))))
  (while (and (< j n) (index-of (in cps j) (s :closing))) (++ j))
  (or (>= j n) (space? (in cps j)) (index-of (in cps j) (s :dashes))))

(defn alone?
  "Does the match stand alone: a word on its own, perhaps with
  punctuation or 's, 'd ... (the :at position :alone)?"
  [m]
  (def cps (get-in m [:ctx :cps]))
  (def s (alone-settings m))
  (and (alone-before? cps (m :start) s) (alone-after? cps (m :end) s)))

(defn part?
  "Is the match part of a longer word: a letter just before or just after
  it (the :at position :part)?"
  [m]
  (def cps (get-in m [:ctx :cps]))
  (or (letter? (get cps (dec (m :start)))) (letter? (get cps (m :end)))))
