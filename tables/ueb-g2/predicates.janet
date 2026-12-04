# tables/ueb-g2/predicates.janet - predicates UEB's signs use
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

# Predicates UEB signs use in :when and :back (see signs.janet), and the
# tests of where a word stands that ueb-g2.janet shares. Each predicate
# takes the match m (see braille/table.janet).

(import ../../braille :as b)
(import ../../braille/grammar :as g)
(import ../../braille/segments :as sg)
(import ../../braille/words)

# ------------------------------------------------------------------
# Where a sequence stands (§2.6)

# Standing alone is the library's :at :alone (braille/words), with its
# default punctuation, which is UEB's.
(def opening (words/default-alone :opening))
(def closing (words/default-alone :closing))
(def dashes (words/default-alone :dashes))

(def- vowels (b/cells/utf8-decode "aeiouy"))
(defn vowel? [c] (index-of c vowels))

(def space? words/space?)
(def letter? words/letter?)
(def apostrophe? words/apostrophe?)

(defn word-rest [m]
  # The letters from the end of m to the end of its word, as a string.
  (def cps (get-in m [:ctx :cps]))
  (var j (m :end))
  (while (letter? (get cps j)) (++ j))
  (b/cells/utf8-encode (slice cps (m :end) j)))

(def alone-after? words/alone-after?)

(defn opening-quote?
  "A double quote opens after a space, the start, or a bracket; after a
  dash, only if a word follows it."
  [m]
  (def cps (get-in m [:ctx :cps]))
  (def before (get cps (dec (m :start))))
  (def after (get cps (m :end)))
  (or (space? before) (index-of before (b/cells/utf8-decode "([{"))
      (and (index-of before dashes) (not (space? after))
           (not (index-of after closing)))))

(def alone? "Does the match stand alone (§2.6)?" words/alone?)

(defn- neighbours [m]
  (def cps (get-in m [:ctx :cps]))
  [(get cps (dec (m :start))) (get cps (m :end)) (get cps (inc (m :end)))])

(def- lower-punctuation (b/cells/utf8-decode ",;:.!?\"“”‘’"))

(defn- lower-wordsign-ok?
  "§10.5.3: be, were, his and was touch only spaces or brackets. in and
  enough may also touch a hyphen, and take 's."
  [strict]
  (fn [m]
    (def [before after after2] (neighbours m))
    (def bad (if strict (array/concat @[39 0x2019] dashes lower-punctuation) lower-punctuation))
    (and (alone? m)
         (not (index-of before bad))
         (or (not (index-of after bad))
             (and (not strict) (apostrophe? after) (= after2 (chr "s")))))))

# ------------------------------------------------------------------
# Choosing between overlapping contractions

(defn overlapped?
  "Would a contraction starting inside m and running past its end be
  lost if m were used? min-len is how long it must be (default: as long
  as m); tag, if given, a tag it must carry. Examples: ea in year
  (e-ar), st in asthma (s-th), one in toner (t-o-n-er), in in business
  (bus-i-ness)."
  [m &opt min-len tag]
  (def len (- (m :end) (m :start)))
  (var found false)
  (for k (inc (m :start)) (m :end)
    (unless found
      (each c (b/candidates m k)
        (when (and (> (c :end) (m :end))
                   (sg/tagged? c (or tag :contraction))
                   (>= (- (c :end) (c :start)) (or min-len len)))
          (set found true)))))
  found)

# ------------------------------------------------------------------
# Syllables and limits

(def- be-onsets
  ["bl" "br" "cl" "cr" "dr" "fl" "fr" "gl" "gr" "pl" "pr" "sc" "sl" "sm"
   "sn" "sp" "sw" "tr" "tw" "wr" "ch" "sh" "th" "wh"])

(defn be-syllable?
  "§10.6.2: be at the start of a word, as its own syllable: a single
  consonant (not r) and a vowel follow, as in before, belong, beyond."
  [m]
  (def r (word-rest m))
  (def [c1 c2] [(get r 0) (get r 1)])
  (or (index-of r ["ing" "ings"])
      (and c1 c2 (not (vowel? c1)) (not= c1 (chr "r"))
           (or (vowel? c2)
               # a consonant pair that can start a syllable, then a vowel:
               # be-tween, be-tray, be-friend, be-grudge, be-cloud
               (and (index-of (string/slice r 0 2) be-onsets) (vowel? (get r 2))
                    # bed-room, bed-rock (but be-draggle); Beth-el, Beth-any
                    (or (not= "dr" (string/slice r 0 2)) (string/has-prefix? "dragg" r))
                    (or (not= "th" (string/slice r 0 2)) (index-of (get r 2) [(chr "i") (chr "o")])))
               (and (string/has-prefix? "st" r) (> (length r) 3)))
           (not= c1 c2)
           # ben-e-fit, bev-er-age: the syllable is "ben", "bev"
           (not (string/has-prefix? "ne" r))
           (not (string/has-prefix? "ve" r)))))

(defn con-syllable?
  "con as a syllable: not in cone, cons, conan."
  [m]
  (not (index-of (word-rest m) ["" "e" "es" "s" "an"])))

(defn dis-syllable?
  "dis as a syllable: not in dish(es), disk(s), disc(s)."
  [m]
  (def r (word-rest m))
  (not (or (empty? r)
           (string/has-prefix? "k" r)
           (index-of r ["c" "cs" "h" "hes" "hed" "hing" "hwasher"])
           (and (string/has-prefix? "h" r) (not (string/has-prefix? "ho" r))
                (not (string/has-prefix? "hea" r))))))

(defn- ever-ok?
  "Placement limits on initial-letter contractions. ever is not used
  where its e starts a syllable after s or i (se-vere, be-liev-er), nor
  in re-vers-e, re-vert."
  [m]
  (def cps (get-in m [:ctx :cps]))
  (def before (get cps (dec (m :start))))
  (def after (get cps (m :end)))
  (not (and (= (m :match-folded) "ever")
            (or (and (= before (chr "s")) (index-of after [(chr "e") (chr "i")]))
                (= before (chr "i"))
                (and (= before (chr "r")) (index-of after [(chr "s") (chr "t")]))))))

(defn start-of-word? [m]
  (not (letter? (get-in m [:ctx :cps (dec (m :start))]))))

(defn- whole-word-plus-d?
  "A contraction starting a word and ending in e keeps its place when a
  suffix's ed or er overlaps it: name-d, time-r, some-day."
  [m]
  (and (start-of-word? m) (string/has-suffix? "e" (m :match-folded))
       # but not against another initial- or final-letter sign: wh-er-ever
       (not (overlapped? m 2 :initial)) (not (overlapped? m 2 :final))))

# ------------------------------------------------------------------
# For signs' :when

(def lower-strict?
  "§10.5.3 for be, were, his, was: touching only spaces or brackets."
  (lower-wordsign-ok? true))

(def lower-loose?
  "§10.5.3 for enough and in: may also touch a hyphen, and take 's."
  (lower-wordsign-ok? false))

(defn no-longer-sign-lost?
  "A strong contraction gives way to a longer sign starting inside it."
  [m]
  (not (overlapped? m (inc (- (m :end) (m :start))))))

(defn no-groupsign-lost?
  "A strong groupsign gives way to another groupsign or a final-letter
  one that would be lost (as-th-ma, sugge-s-tion), not to an
  initial-letter one (sh-ade, not s-had-e)."
  [m]
  (not (or (overlapped? m nil :groupsign) (overlapped? m nil :final))))

(defn no-sign-lost?
  "A lower groupsign gives way to any sign as long, starting inside it
  (e-ar in year)."
  [m]
  (not (overlapped? m)))

(defn en-in-groupsign?
  "en and in as groupsigns: part of a longer word (standing alone they
  are wordsigns). At the start of a word they hold their place
  (en-amel); later they give way to a longer sign (file-name, busi-ness)."
  [m]
  (and (not (alone? m))
       (not (overlapped? m 3 (if (start-of-word? m) :final :contraction)))))

(defn initial-ok?
  "An initial-letter contraction gives way to a longer sign starting
  inside it, unless it starts the word and ends in e (name-d), and
  keeps to the limits on ever."
  [m]
  (and (or (whole-word-plus-d? m) (not (overlapped? m 2)))
       (ever-ok? m)))

(defn shortform-in-word?
  "§10.9.3: a shortform starting a longer word, as its :shortform allows."
  [m]
  (def kind (get-in m [:rule :sign :shortform]))
  (def rest (word-rest m))
  (def cps (get-in m [:ctx :cps]))
  (def after-rest (+ (m :end) (length rest)))
  (cond
    (empty? rest) false            # standing alone is the other rule
    # wouldn't, shouldn't: n't keeps a whole-word shortform whole
    (and (= rest "n") (apostrophe? (get cps after-rest)) (= (get cps (inc after-rest)) (chr "t"))
         (alone-after? cps (+ after-rest 2)))
    true
    (= kind :alone-only) false
    (and (= kind :not-before-vowel) (vowel? (first rest))) false
    true))

# ------------------------------------------------------------------
# For signs' :back: the braille side of §10.5.3

(def- lower-cells
  "Cells with no dot 1 or 4: a lower wordsign can't touch these."
  (seq [i :range [1 64] :when (zero? (band i 0x09))] (+ 0x2800 i)))

(def- prefix-cells (map |(+ 0x2800 (b/cells/dots $)) ["5" "45" "456" "4" "46"]))

(defn- back-contact-ok?
  "The back side of §10.5.3: a lower wordsign's cell doesn't touch
  another lower cell (punctuation, a dash), except a blank. In and
  enough may take 's."
  [strict m]
  (def cps (get-in m [:ctx :cps]))
  # Capital and grade 1 indicators belong to the word; look past them.
  (var i (dec (m :start)))
  (while (and (>= i 0) (index-of (in cps i) [(+ 0x2800 (b/cells/dots "6")) (+ 0x2800 (b/cells/dots "56"))]))
    (-- i))
  (def before (get cps i))
  # A two-cell sign such as ⠐⠜ starts with a prefix; judge by its second cell.
  (def j (if (index-of (get cps (m :end)) prefix-cells) (inc (m :end)) (m :end)))
  (def after (get cps j))
  (def apostrophe-s (and (not strict) (= after (+ 0x2800 (b/cells/dots "3")))
                         (= (get cps (inc j)) (+ 0x2800 (b/cells/dots "234")))))
  # A dash may follow, as the forward rules write it: enough--
  (def dash (= after (+ 0x2800 (b/cells/dots "36"))))
  (not (or (and before (not= before 0x2800) (index-of before lower-cells))
           (and after (not= after 0x2800) (index-of after lower-cells) (not apostrophe-s) (not dash)))))


(defn back-contact-strict? [m] (back-contact-ok? true m))
(defn back-contact-loose? [m] (back-contact-ok? false m))
