# braille/modules/capitals.janet - capital indicators, as UEB writes
# them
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

# Capitals, as an indicator module.
#
# Rules match lower case (the module sets :fold :lower), and a hook puts
# the indicators back from the original text. Defaults are UEB's.
#
#   (capitals/module {:letter "6" :word "6-6" :passage "6-6-6"
#                     :passage-end "6-3" :passage-words 3})
#
# Leave out :word or :passage to use only the smaller indicators.

(import ../grammar :as g)
(import ../segments :as sg)
(import ../cells)
(import ../table :as tb)

(defn- braille [dots] (cells/utf8-encode (tb/units dots :forward)))

(def ueb {:letter "6" :word "6-6" :passage "6-6-6" :passage-end "6-3"
          :terminator "6-3" :passage-words 3})

(defn- all-caps? [cps [s e]]
  (all |(or (g/upper-cp? $) (not (g/letter-cp? $))) (slice cps s e)))

(defn- words-of
  "Runs of letters, with apostrophes between letters kept inside (so
  ALICE’S is one word)."
  [cps]
  (def inner? (fn [i] (and (index-of (in cps i) [39 0x2019])
                           (g/letter-cp? (get cps (dec i) 0))
                           (g/letter-cp? (get cps (inc i) 0)))))
  (def out @[])
  (var s nil)
  (for i 0 (inc (length cps))
    (def ok (and (< i (length cps)) (or (g/letter-cp? (in cps i)) (inner? i))))
    (cond
      (and ok (nil? s)) (set s i)
      (and (not ok) s) (do (array/push out [s i]) (set s nil))))
  out)

(defn- guard [m]
  # A match can't hide a capital that needs its own indicator: after its
  # first letter, a match is all lower case, or inside an all-caps word.
  (def cps (get-in m [:ctx :orig-cps]))
  (var ok true)
  (for i (inc (m :start)) (m :end)
    (def c (in cps i))
    (when (and (g/letter-cp? c) (g/upper-cp? c))
      (def [ws we] (or (find (fn [[s e]] (and (<= s i) (< i e)))
                             (words-of cps))
                       [i (inc i)]))
      (unless (and (all-caps? cps [ws we]) (>= (m :start) ws)) (set ok false))))
  ok)

(defn- passages [cps words opts]
  # Runs of all-caps words long enough for a passage indicator, as lists
  # of word indices. Only spaces and punctuation may come between.
  (def need (opts :passage-words))
  (def out @[])
  (when (and need (opts :passage))
    (var cur @[])
    (each [i w] (pairs words)
      (if (all-caps? cps w)
        (array/push cur i)
        (do (when (>= (length cur) need) (array/push out cur)) (set cur @[]))))
    (when (>= (length cur) need) (array/push out cur)))
  out)

(defn- hook [opts]
  (fn [segs ctx]
    (def cps (ctx :orig-cps))
    (def words (words-of cps))
    (def covered @{})          # code points inside a passage
    (each p (passages cps words opts)
      (def [s _] (words (first p)))
      (def [_ e0] (words (last p)))
      # The terminator follows the last word's closing punctuation.
      (var e e0)
      (while (and (< e (length cps)) (index-of (in cps e) (string/bytes ".,;:!?)]}\"'’”"))) (++ e))
      (for c s e0 (put covered c true))
      (sg/insert-before segs s (sg/indicator s (opts :passage) [:indicator :capital-passage]))
      (sg/insert-after segs e (sg/indicator e (opts :passage-end) [:indicator :capital-end])))
    # Outside passages, word by word, split at apostrophes (THAT’S is
    # THAT, ’, S). In each, a run of two or more capitals takes the word
    # indicator, and the terminator if lower case follows in the same
    # word (CDs, USBs; macOS); a lone capital takes the letter indicator.
    (each [s e] (sg/runs cps g/letter-cp?)
      (unless (covered s)
        (each [cs ce] (sg/runs (slice cps s e) g/upper-cp?)
          (def [cs ce] [(+ s cs) (+ s ce)])
          (if (and (opts :word) (> (- ce cs) 1))
            (do
              (sg/insert-before segs cs (sg/indicator cs (opts :word) [:indicator :capital-word]))
              (when (and (< ce e) (opts :terminator))
                (sg/insert-before segs ce (sg/indicator ce (opts :terminator) [:indicator :capital-end]))))
            (for j cs ce
              (sg/insert-before segs j (sg/indicator j (opts :letter) [:indicator :capital-letter])))))))
    segs))

(defn- back-hook [segs ctx]
  # Indicators back-translate to nothing tagged with their kind; this
  # applies them to what follows.
  (var mode nil)
  (each seg segs
    (cond
      (sg/tagged? seg :capital-passage) (set mode :passage)
      (sg/tagged? seg :capital-end) (set mode nil)
      (sg/tagged? seg :capital-word) (set mode :word)
      (sg/tagged? seg :capital-letter) (unless (= mode :passage) (set mode :letter))
      (do
        (def letters (some g/letter-cp? (seg :out)))
        (case mode
          :letter (when letters (sg/upcase-units seg g/upper-cp true) (set mode nil))
          :word (if (all g/letter-cp? (seg :out))
                  (sg/upcase-units seg g/upper-cp)
                  (set mode nil))
          :passage (sg/upcase-units seg g/upper-cp)))))
  segs)

(defn module
  "The capitals module with indicators opts (default UEB's)."
  [&opt opts]
  (def opts (merge ueb (or opts {})))
  {:fold :lower
   :guards [guard]
   :hooks [(hook opts)]
   :back-rules (seq [[k tag] :in [[:passage :capital-passage] [:passage-end :capital-end]
                                  [:word :capital-word] [:letter :capital-letter]]
                     :when (opts k)]
                 {:here (braille (opts k)) :to "" :tags [:indicator tag]})
   :back-hooks [back-hook]})
