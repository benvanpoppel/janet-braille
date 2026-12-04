# braille/modules/dot-capitals.janet - capitals as a dot, for 8-dot
# codes such as G3M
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

# Capitals as a dot, for 8-dot codes (G3M §1.2 and codes built on it).
#
#   (dot-capitals/module)          ; G3M's defaults, below
#   (dot-capitals/module {:phrase nil})   ; no capital phrases
#
# Forward, rules match lower case (the module sets :fold :lower), and:
# - a sign that starts with a capital takes dot 7 on its first cell
#   (past :skip cells, such as a letter sign or an escape); a capital
#   can only start a sign, so CamelCase letters aren't contracted
#   together;
# - a word of two or more letters all in capitals, outside a phrase, is
#   written letter by letter, each with dot 7;
# - two or more such words in a row (with only spaces, punctuation and
#   one-letter capitals between) are a capital phrase: :phrase before,
#   :phrase-end after, and inside it lower case, contracted as usual.
#   A one-letter word at either end stays outside (I THINK).
#
# Back, rules match cells with dot 7 taken off (:back-fold), and a hook
# capitalises the first letter of each sign whose first cell had it, and
# everything in a phrase. A cell that has dot 7 of its own (a symbol) is
# left alone: those whose plain cell is one of :no-dot (G3M's ) and ~),
# and any :literal says (G3M's > after a letter or digit, where a
# capital EN can't stand).

(import ../grammar :as g)
(import ../segments :as sg)
(import ../cells)
(import ../table :as tb)

(def g3m
  "G3M's settings (§1.2)."
  {:dot 0x40 :phrase "6-6" :phrase-end "6-3"
   :skip ["56" "6"]          # a letter sign or dot-6 escape before the capital
   :no-dot ["6" "36" "56"]   # cells that never take the dot (⡠ ⡤ ⡰ are symbols)
   :literal nil})

(defn- upper? [c] (and (g/letter-cp? c) (g/upper-cp? c)))

(defn- words
  "[start end] of each run of letters (with apostrophes between letters)."
  [cps]
  (def out @[])
  (def n (length cps))
  (var i 0)
  (while (< i n)
    (if (g/letter-cp? (in cps i))
      (do (def s i)
        (while (and (< i n) (or (g/letter-cp? (in cps i))
                                (and (index-of (in cps i) [39 0x2019])
                                     (g/letter-cp? (get cps (inc i) 32)) (> i s))))
          (++ i))
        (array/push out [s i]))
      (++ i)))
  out)

(defn phrases
  "[start end] of each capital phrase in ctx's text, worked out once."
  [ctx]
  (or (ctx :dot-capitals/phrases)
      (let [cps (ctx :orig-cps)
            out @[]
            ws (words cps)
            caps? (fn [[s e]] (all |(or (not (g/letter-cp? $)) (upper? $)) (slice cps s e)))
            long? (fn [[s e]] (> (count g/letter-cp? (slice cps s e)) 1))
            gap-ok? (fn [e s] (all |(not (or (g/letter-cp? $) (<= 48 $ 57))) (slice cps e s)))]
        (var k 0)
        (while (< k (length ws))
          (if (and (caps? (in ws k)) (long? (in ws k)))
            (do
              (var j k) (var last-long k)
              (while (and (< (inc j) (length ws)) (caps? (in ws (inc j)))
                          (gap-ok? (get-in ws [j 1]) (get-in ws [(inc j) 0])))
                (++ j)
                (when (long? (in ws j)) (set last-long j)))
              (when (> (count long? (slice ws k (inc last-long))) 1)
                (array/push out [(get-in ws [k 0]) (get-in ws [last-long 1])]))
              (set k (inc last-long)))
            (++ k)))
        (put ctx :dot-capitals/phrases out)
        out)))

(defn- maps
  "Per code point: in a phrase? in a capital word outside one? and the
  running count of capitals. Worked out once for each text."
  [ctx opts]
  (or (ctx :dot-capitals/maps)
      (let [cps (ctx :orig-cps) n (length cps)
            ph (array/new-filled n false)
            cw (array/new-filled n false)
            uc (array/new (inc n))]
        (when (opts :phrase) (each [s e] (phrases ctx) (for i s (min e n) (put ph i true))))
        (var i 0)
        (while (< i n)
          (if (g/letter-cp? (in cps i))
            (let [s i]
              (while (and (< i n) (g/letter-cp? (in cps i))) (++ i))
              (when (and (> (- i s) 1) (all upper? (slice cps s i)))
                (for k s i (unless (in ph k) (put cw k true)))))
            (++ i)))
        (var c 0)
        (array/push uc 0)
        (each x cps (when (upper? x) (++ c)) (array/push uc c))
        (def m {:phrase ph :caps-word cw :uppers uc})
        (put ctx :dot-capitals/maps m)
        m)))

(defn- guard [opts]
  (fn [m]
    (def ctx (m :ctx))
    (def cps (ctx :orig-cps))
    (def {:phrase ph :caps-word cw :uppers uc} (maps ctx opts))
    (def len (- (m :end) (m :start)))
    (cond
      (zero? (last uc)) true
      (and (> len 0) (in ph (m :start))) true
      # A capital word is written letter by letter.
      (and (> (- (in uc (m :end)) (in uc (m :start))) 0)
           (some |(in cw $) (range (m :start) (m :end))))
      (or (all |(not (g/letter-cp? (in cps $))) (range (m :start) (m :end)))
          (and (= len 1) (index-of :letter (m :tags)) (not (index-of :letsign (m :tags)))))
      # A capital can only start a sign.
      (> (- (in uc (m :end)) (in uc (min (m :end) (inc (m :start))))) 0) false
      true)))

(defn- dots-of [d] (cells/dots d))

(defn- hook [opts]
  (def skip (map dots-of (opts :skip)))
  (def no-dot (map dots-of (opts :no-dot)))
  (def dot (opts :dot))
  (fn [segs ctx]
    (def cps (ctx :orig-cps))
    (def {:phrase ph} (maps ctx opts))
    (each seg segs
      (def out (seg :out))
      (when (and (< (seg :start) (length cps)) (upper? (in cps (seg :start)))
                 (> (seg :end) (seg :start)) (not (empty? out))
                 (not (in ph (seg :start))))
        (var k 0)
        (def cell-at |(cells/unit->cell (in out $)))
        (each s skip
          (when (and (= (cell-at k) s) (> (length out) (inc k))) (++ k)))
        (def c (cell-at k))
        (unless (index-of c no-dot)
          (put seg :out (put (array/slice out) k (cells/unit (bor c dot)))))))
    (when (opts :phrase)
      (each [s e] (phrases ctx)
        (sg/insert-before segs s (sg/indicator s (opts :phrase) [:capital-phrase]))
        (sg/insert-after segs e (sg/indicator e (opts :phrase-end) [:capital-phrase-end]))))
    segs))

(defn- back-fold [opts]
  (def no-dot (map dots-of (opts :no-dot)))
  (def dot (opts :dot))
  (def literal (opts :literal))
  (fn [cp i cps]
    (def c (- cp 0x2800))
    (if (and (<= 0 c 0xFF) (not= 0 (band c dot)) (zero? (band c 0x80))
             (not (index-of (band c (bnot dot)) no-dot))
             (not (and literal (literal cp i cps))))
      (+ 0x2800 (band c (bnot dot)))
      cp)))

(defn- back-hook [opts]
  (def skip (map dots-of (opts :skip)))
  (fn [segs ctx]
    (def orig (ctx :orig-cps))
    (def folded (ctx :cps))
    (var in-phrase false)
    (each seg segs
      (cond
        (sg/tagged? seg :capital-phrase) (set in-phrase true)
        (sg/tagged? seg :capital-phrase-end) (set in-phrase false)
        in-phrase (sg/upcase-units seg g/upper-cp)
        (do
          # the sign's first cell, past the skip cells
          (var k (seg :start))
          (while (and (< k (dec (seg :end))) (index-of (- (in orig k) 0x2800) skip)) (++ k))
          (when (and (< k (seg :end)) (< k (length orig)) (not= (in orig k) (in folded k)))
            (sg/upcase-units seg g/upper-cp true)))))
    segs))

(defn module
  "Dot capitals with opts (default G3M's)."
  [&opt opts]
  (def opts (merge g3m (or opts {})))
  {:fold :lower
   :guards [(guard opts)]
   :hooks [(hook opts)]
   :back-fold (back-fold opts)
   :back-rules (if (opts :phrase)
                 [{:here (cells/utf8-encode (tb/units (opts :phrase) :forward)) :to "" :tags [:indicator :capital-phrase]}
                  {:here (cells/utf8-encode (tb/units (opts :phrase-end) :forward)) :to "" :tags [:indicator :capital-phrase-end]}]
                 [])
   :back-hooks [(back-hook opts)]})
