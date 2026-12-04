# braille/modules/emphasis.janet - emphasis indicators, from spans the
# caller marks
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

# Emphasis indicators: one indicator for bold, italic and underline
# alike (G3M §1.4), from [start end] spans the caller passes to translate
# (as liblouis takes a typeform).
#
#   (emphasis/module)                       ; G3M's indicators, below
#   (emphasis/module {:passage-words 3})
#
# - An emphasised word takes :word before it (before its first
#   emphasised character). Words braille joins (G3M's sequencing) count
#   as one word.
# - A run of :passage-words or more emphasised words in a row (only
#   spaces between) takes :passage before the first and :passage-end
#   after the last emphasised character: after punctuation that is
#   emphasised too, before punctuation that isn't.
# - Emphasis that stops inside a word takes :passage-end where it stops.
# - No sign is matched across an emphasis boundary, and words don't join
#   across one (braille/modules/joining).

(import ../segments :as sg)

(def g3m
  "G3M's indicators (§1.4)."
  {:word "4568" :passage "4568-4568" :passage-end "4568" :passage-words 4})

(defn- space? [c] (index-of c [32 9 0xA0]))

(defn- tokens
  "[start end] of each run of characters that aren't spaces."
  [cps]
  (def out @[])
  (var s nil)
  (for i 0 (inc (length cps))
    (def in-word (and (< i (length cps)) (not (space? (in cps i)))))
    (cond
      (and in-word (nil? s)) (set s i)
      (and (not in-word) s) (do (array/push out [s i]) (set s nil))))
  out)

(defn- neighbour
  "The first character that isn't a space, from i in steps of d."
  [cps i d]
  (var j i)
  (while (and (>= j 0) (< j (length cps)) (space? (in cps j))) (+= j d))
  (when (and (>= j 0) (< j (length cps))) j))

(defn- guard
  "A sign is all emphasised or all not; and a sign that stands only
  where it joins a word (:between-words, :needs-next-word, :next-word,
  :previous-word) isn't used where that word's emphasis differs, since
  words don't join across a change of emphasis."
  [m]
  (def em (get-in m [:ctx :emphasis]))
  (or (nil? em)
      (let [first-em (get em (m :start) false)
            cps (get-in m [:ctx :cps])
            r (m :rule)
            same? |(or (nil? $) (= (get em $ false) first-em))]
        (and (all |(= (get em $ false) first-em) (range (m :start) (m :end)))
             (or (not (r :between-words)) (and (same? (neighbour cps (dec (m :start)) -1))
                                               (same? (neighbour cps (m :end) 1))))
             (or (not (or (r :needs-next-word) (r :next-word))) (same? (neighbour cps (m :end) 1)))
             (or (not (r :previous-word)) (same? (neighbour cps (dec (m :start)) -1)))))))

(defn- hook [opts]
  (fn [segs ctx]
    (def em (ctx :emphasis))
    (when em
      (def cps (ctx :orig-cps))
      (def ind (fn [at dots tag] (sg/indicator at dots [:indicator tag])))
      # Emphasised tokens, each with its first and last emphasised
      # character, grouped into runs of consecutive tokens.
      # Print words that braille has joined (sequencing: no blank left
      # between them) are one word: one indicator for the group.
      (def blank-at @{})
      (each seg segs
        (when (and (not (empty? (get seg :out []))) (< (seg :start) (length cps))
                   (space? (in cps (seg :start))))
          (put blank-at (seg :start) true)))
      (def words @[])
      (each [s e] (tokens cps)
        (def prev (last words))
        (if (and prev (not (some blank-at (range (prev 1) s))))
          (put words (dec (length words)) [(prev 0) e])
          (array/push words [s e])))
      (def runs @[])
      (var run nil)
      (each [s e] words
        (def first-em (find-index |(get em $) (range s e)))
        (if first-em
          (let [a (+ s first-em)
                b (inc (last (filter |(get em $) (range s e))))
                tok {:s s :e e :a a :b b}]
            (if run (array/push run tok) (do (set run @[tok]) (array/push runs run))))
          (set run nil)))
      (each run runs
        (def passage (>= (length run) (opts :passage-words)))
        (if passage
          (sg/insert-before segs ((first run) :a) (ind ((first run) :a) (opts :passage) :emphasis-passage))
          (each tok run
            (sg/insert-before segs (tok :a) (ind (tok :a) (opts :word) :emphasis-word))))
        # Where emphasis stops: after the passage, or inside a word
        (each tok run
          (def last-tok (= tok (last run)))
          (def stops-in-word (and (< (tok :b) (tok :e))
                                  (some |(not (get em $)) (range (tok :b) (tok :e)))
                                  (not (all |(not (or (<= 65 (in cps $) 90) (<= 97 (in cps $) 122)
                                                      (> (in cps $) 127)))
                                            (range (tok :b) (tok :e))))))
          (when (or stops-in-word (and passage last-tok))
            (sg/insert-after segs (tok :b) (ind (tok :b) (opts :passage-end) :emphasis-end))))))
    segs))

(defn module
  "Emphasis indicators with opts (default G3M's)."
  [&opt opts]
  (def opts (merge g3m (or opts {})))
  {:guards [guard]
   :hooks [(hook opts)]
   :emphasis opts})
