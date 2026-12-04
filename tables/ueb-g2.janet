# tables/ueb-g2.janet - Unified English Braille, grade 2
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

# Unified English Braille, grade 2 (contracted).
#
# Written from The Rules of Unified English Braille (ICEB, 2nd ed. 2013).
# Section numbers in comments refer to it. liblouis's en-ueb-g2.ctb is
# used only as a reference when testing (see test/check.py).
#
# The contractions are in ueb-g2/signs.janet, alphabetically, each saying
# where it applies; the predicates they name are in ueb-g2/predicates.
# This file holds the rest: letters, punctuation, the rules that aren't
# a sign (quotes, letters standing alone, the grade 1 indicator), and
# turns each sign into rules.

(import ../braille :as b)
(import ../braille/grammar :as g)
(import ../braille/segments :as sg)
(import ../braille/modules/capitals)
(import ../braille/modules/numbers)
(import ../braille/modules/grade-1)
(import ../braille/modules/accents)
(import ./ueb-g2/signs)
(use ./ueb-g2/predicates)

(defn- ubr "Unicode braille for dot notation." [dots]
  (b/cells/cells->unicode (b/cells/parse-cells dots)))

# ------------------------------------------------------------------
# Characters

(def letters
  {"a" "1" "b" "12" "c" "14" "d" "145" "e" "15" "f" "124" "g" "1245"
   "h" "125" "i" "24" "j" "245" "k" "13" "l" "123" "m" "134" "n" "1345"
   "o" "135" "p" "1234" "q" "12345" "r" "1235" "s" "234" "t" "2345"
   "u" "136" "v" "1236" "w" "2456" "x" "1346" "y" "13456" "z" "1356"})

(def letter-of-cell
  (tabseq [[k v] :pairs letters] (ubr v) k))

(defn- plain-cell
  "What one cell means after a grade 1 indicator: a letter, or a
  one-cell punctuation mark."
  [cell]
  (or (letter-of-cell cell)
      (get {(ubr "25") ":" (ubr "23") ";" (ubr "256") "." (ubr "2") ","} cell)))

# §7 punctuation, §3 general symbols. Quotes and some others need
# context and have rules below instead.
(def symbols
  {" " "0" "," "2" ";" "23" ":" "25" "." "256" "!" "235" "?" "236"
   "'" "3" "’" "3" "-" "36" "‐" "36" "‑" "36" "–" "6-36" "—" "5-6-36"
   "(" "5-126" ")" "5-345" "[" "46-126" "]" "46-345"
   "{" "456-126" "}" "456-345" "/" "456-34" "\\" "456-16"
   "&" "4-12346" "@" "4-1" "#" "456-1456" "%" "46-356" "*" "5-35"
   "+" "5-235" "=" "5-2356" "<" "4-126" ">" "4-345" "_" "46-36"
   "~" "4-35" "|" "456-1256" "^" "4-26" "`" "46-16" "$" "4-234"
   "£" "4-123" "€" "4-15" "¥" "4-13456" "¢" "4-14" "©" "45-14"
   "®" "45-1235" "™" "45-2345" "°" "45-245" "§" "45-234" "¶" "45-1234"
   "×" "5-236" "÷" "5-34" "…" "256-256-256" "•" "456-256"
   "“" "236" "”" "356"})

# §4.2-4.6: accented and other modified letters, from the accents module
# (a modifier, then the plain letter).
(def accent-chars (accents/chars letters))

# ------------------------------------------------------------------
# Shortforms (§10.9), from the signs

(def shortforms (seq [sn :in signs/signs :when (sn :shortform)] [(sn :here) (sn :to)]))

(def shortform-dots (tabseq [[w d] :in shortforms] w d))
(def shortform-braille (tabseq [[w d] :in shortforms] (ubr d) w))

# Suffixes a shortform may carry inside a longer word, in braille, for
# back-translation: friends, quickly, received, letters, goodness...
(def suffix-cells
  ~(+ ,;(map ubr ["56-234-15-234" "56-234" "456-234" "146-24-1234-234" "146-24-1234"
                  "12456-234" "12456" "1246" "346-234" "346" "123-13456" "234" "3-234" "145"
                  "1235-234" "1235" "125-12346" "2456-145-234" "2456-145" "15-34"])))

(defn- shortform-safe-at-end?
  "Can a shortform's braille at the end of a word be read back as the
  shortform? Not when it is just two plain letters: ll ends well."
  [d]
  (def cells (string/split "-" d))
  (and (>= (length cells) 3) (not (all |(letter-of-cell (ubr $)) cells))))

# The letters of each shortform's braille, e.g. "ab", for spotting
# words that would be misread as shortforms (§5.6).
(def shortform-letters
  (tabseq [[w d] :in shortforms
           :let [cells (string/split "-" d)]
           :when (all |(letter-of-cell (ubr $)) cells)]
    (string ;(map |(letter-of-cell (ubr $)) cells)) w))

# ------------------------------------------------------------------
# Rules


# Back-translation: a shortform starting a longer word (§10.9.3) is read
# as the shortform only when that makes a word the word list knows:
# agained for aged, accordinger for acer are not words.
(def- word-list-path
  (string (let [f (dyn :current-file) i (last (string/find-all "/" f))]
            (if i (string/slice f 0 i) "."))
          "/../data/words-en-au.tsv"))

(var- word-list nil)

(defn- known-word? [w]
  (when (nil? word-list)
    (set word-list (if (os/stat word-list-path) (b/load-lexicon word-list-path) false)))
  (or (= word-list false) (not (nil? (get word-list (string/ascii-lower w))))))

(var- table-ref nil)

(var- suffix-print nil)
(var- closing-cps @[])  # set below, once the closing cells are defined

(defn- suffix-print-of
  "The print of a suffix's braille after a shortform (⠎ s, ⠫ ed ...),
  worked out once by translating them after QUICK."
  [cells]
  (when (nil? suffix-print)
    (set suffix-print @{})
    (def base ((b/translate table-ref "quick") :braille))
    (each p ["s" "'s" "d" "ed" "er" "ers" "r" "rs" "ing" "ings" "ly" "ness" "nesses"
             "ship" "ships" "est" "ward" "wards" "hand" "hands" "ness's"]
      (def br ((b/translate table-ref (string "quick" p)) :braille))
      (when (string/has-prefix? base br)
        (def k (string/slice br (length base)))
        (unless (suffix-print k) (put suffix-print k p)))))
  (suffix-print cells))

(defn- shortform-word-ok?
  "Back: does the shortform w, with the suffix after it, make a word the
  word list knows? (When the suffix isn't one we know, as before: yes.)"
  [w kind m]
  (def cps (get-in m [:ctx :cps]))
  (var e (m :end))
  (while (and (< e (length cps)) (not= (in cps e) 0x2800)) (++ e))
  # trailing punctuation isn't part of the word
  (def closing closing-cps)
  (while (and (> e (m :end)) (index-of (in cps (dec e)) closing)
              (not (suffix-print-of (b/cells/utf8-encode (slice cps (m :end) e)))))
    (-- e))
  (def p (suffix-print-of (b/cells/utf8-encode (slice cps (m :end) e))))
  (cond
    (nil? p) true
    # after, blind, friend: never before a vowel, so ⠋⠗⠫ is not friended
    (and (= kind :not-before-vowel) (index-of (first p) (string/bytes "aeiouy"))) false
    (known-word? (string w p))))

(defn- sign-rules
  "The rules for one sign (see ueb-g2/signs.janet)."
  [sn]
  (def w (sn :here))
  (def d (sn :to))
  (def tags (if (index-of :letters (sn :tags)) (sn :tags) [;(sn :tags) :contraction]))
  (def at (sn :at))
  (def check (sn :when))
  # The braille of the dots (true: written out, worked out by the table)
  (defn braille [d] (if (string? d) (ubr d) d))
  (defn back [base]
    (if (= false (sn :back)) false (merge base (get sn :back {}))))
  (cond
    (sn :shortform)
    # §10.9: standing alone; starting a longer word; ending one. Back,
    # inside a word only before a known suffix, since braille alone can't
    # tell al-l (all) from also-l.
    [{:here w :at :alone :to d :tags tags :sign sn
      :back {:here (braille d) :at :word :to w :tags tags :priority 1}}
     {:here w :at :word-start :when shortform-in-word? :to d :tags tags :sign sn
      :back (if (= (sn :shortform) :alone-only) false
              {:here ~(* ,(braille d) (if (* ,suffix-cells :eow) 0)) :at :word-start :to w :tags tags
               :when (fn [m] (shortform-word-ok? w (sn :shortform) m))})}
     ;(if (and (>= (length w) 4) (not= (sn :shortform) :alone-only))
        [{:here w :at :not-start :word-ends ["" "s"] :to d :tags tags :sign sn
          :back (if (shortform-safe-at-end? d) {:here (braille d) :at :not-start :word-ends ["" "⠎"] :to w :tags tags} false)}]
        [])]
    (= at :alone)
    [{:here w :at :alone :when check :to d :tags tags :sign sn
      :back (back {:here (braille d) :at :word :to w :tags tags :priority 1})}]
    check
    [(merge {:here w :to d :tags tags :when check :sign sn
             :back (back {:here (braille d) :to w :tags tags :at at})}
            (if at {:at at} {}))]
    [(merge {:here w :to d :tags tags :sign sn} (if at {:at at} {})
            (if (sn :back) {:back (back {:here (braille d) :to w :tags tags :at at})} {}))]))

(def rules
  @[(b/char-map letters :tags [:letter])
    (b/char-map symbols :tags [:symbol])
    (b/char-map accent-chars :tags [:letter :accent])
    # Other spaces are written as a blank cell, which reads back as a space.
    {:here ~(+ "\t" "\u00A0") :to "0" :tags [:symbol] :back false}

    # §7.6 double quotes: opening or closing by position.
    {:here "\"" :when opening-quote? :to "236" :tags [:symbol]
     :back {:here (ubr "236") :at :word-start :to "\"" :tags [:symbol]}}
    {:here "\"" :to "356" :tags [:symbol]
     :back {:here (ubr "356") :at :not-start :to "\"" :tags [:symbol]}}
    # Single quote as an opening quote; elsewhere it is the apostrophe.
    {:here "‘" :to "6-236" :tags [:symbol]
     :back {:here ~(* ,(ubr "6-236") (if (* (! :blank) :cell) 0)) :to "‘" :tags [:symbol]}}
    # ’ after punctuation, or after a letter with no letter following
    # when a ‘ opened it, closes a quote; otherwise it is the apostrophe.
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
     :to "6-356" :tags [:symbol]
     # It always follows something; standing alone ⠠⠴ is capital "was".
     :back {:here (ubr "6-356") :at :not-start :to "’" :tags [:symbol]}}

    # §10.9.4 a short word whose contracted form would read as a
    # shortform (sch would be ⠎⠡, such) is written out.
    {:here ~(some :letter)
     :when (fn [m]
             (def ctx (m :ctx))
             (and (not (ctx :checking-shortform))
                  (<= (- (m :end) (m :start)) 5)
                  (not (shortform-dots (m :match-folded)))
                  (not (shortform-letters (m :match-folded)))   # cd: the ⠰ rule
                  (alone? m)
                  (do (put ctx :checking-shortform true)
                    (def segs (try ((b/sub m (m :start) (m :end)) :segments)
                                ([e f] (put ctx :checking-shortform nil) (propagate e f))))
                    (put ctx :checking-shortform nil)
                    (shortform-braille (string ;(map |(b/cells/utf8-encode ($ :out)) segs))))))
     :to true
     :tags [:letters]}

    # §5.7 a colon or semicolon against a letter could be read as con or
    # be; a full stop starting a word, as dis.
    {:here ~(set ":;") :when (fn [m] (letter? (get-in m [:ctx :cps (m :end)])))
     :to (fn [m] (symbols (m :match-folded))) :tags [:symbol :needs-grade-1]}
    {:here "." :when (fn [m] (and (letter? (get-in m [:ctx :cps (m :end)]))
                                  (space? (get-in m [:ctx :cps (dec (m :start))]))))
     :to "256" :tags [:symbol :needs-grade-1]}

    # §5.7 a letter standing alone that is also a wordsign.
    {:here :letter
     :when (fn [m] (and (string/find (m :match-folded) "bcdefghjklmnpqrstuvwxyz")
                        (alone? m)))
     :to true
     :tags [:letter :needs-grade-1]}

    # §5.6 letters standing alone that spell a shortform's braille, or a
    # groupsign that is also a wordsign: written letter by letter, with
    # a grade 1 indicator where they would be misread.
    {:here ~(some :letter)
     :when (fn [m] (and (shortform-letters (m :match-folded)) (alone? m)))
     :to true
     :tags [:letters :needs-grade-1]}
    # The signs, in their alphabetical order.
    ;(mapcat sign-rules signs/signs)])

# Back rules with no forward counterpart.

(def- hex-digits "0123456789abcdef")
(defn- hex-letter "The letter a-p written for a hex digit." [d]
  (+ (chr "a") (string/find (string/from-bytes d) hex-digits)))
(def- hex-of-cell
  (tabseq [i :range [0 16]]
    (ubr (letters (string/from-bytes (+ (chr "a") i)))) (string/slice hex-digits i (inc i))))

(def back-rules
  @[# wouldn't, shouldn't, couldn't keep the whole-word shortform.
    ;(seq [w :in ["would" "should" "could"]]
       {:here (string (ubr (shortform-dots w)) (ubr "1345-3-2345")) :at :word
        :to (string w "n't") :tags [:shortform]})
    # The escape for a character the table doesn't know: four hex
    # digits, or two escapes for the halves of one past U+FFFF.
    {:here ~(* ,(ubr "4-46-1346") (group (repeat 4 (<- (+ ,;(keys hex-of-cell)))))
               (? (* ,(ubr "4-46-1346") (group (repeat 4 (<- (+ ,;(keys hex-of-cell))))))))
     :to (fn [m]
           (def [hi lo] (map |(scan-number (string ;(map hex-of-cell $)) 16) (m :captures)))
           (cond
             (nil? lo) (b/cells/utf8-encode [hi])
             (and (<= 0xD800 hi 0xDBFF) (<= 0xDC00 lo 0xDFFF))
             (b/cells/utf8-encode [(+ 0x10000 (blshift (- hi 0xD800) 10) (- lo 0xDC00))])
             (b/cells/utf8-encode [hi lo])))
     :tags [:undefined]}])

# ------------------------------------------------------------------
# Word boundaries in braille, for back-translation.

 (def- closing-cells (map ubr ["46-16" "6-3" "6-356" "2" "23" "25" "256" "235" "236" "356" "3" "36" "5-345" "46-345" "456-345"]))
(set closing-cps (map |(first (b/cells/utf8-decode $)) closing-cells))
(def- opening-cells (map b/cells/dots ["6" "56" "236" "5" "126" "46" "45" "456" "36" "3"]))

(def back-grammar
  {:eow ~(+ :eot (if (+ :blank ,(ubr "36")) 0)
            (* (some (+ ,;closing-cells)) (+ :eot (if :blank 0)))
            # closing punctuation then a dash: can;--but, it!--That
            (if (* (some (+ ,;(filter |(not= $ (ubr "36")) closing-cells)))
                   (+ ,(ubr "36") ,(ubr "5-6-36"))) 0)
            # 's 'd 't 'll 're 've 'm
            (if (* ,(ubr "3") (? ,(ubr "6")) (+ ,;(map ubr ["234" "145" "2345" "123-123" "1235-15" "1236-15" "134"]))
                   (+ :eot :blank (some (+ ,;closing-cells)))) 0))
   :bow (b/check (fn [ctx p]
                   (var i (dec (g/cp-index ctx p)))
                   (def cps (ctx :cps))
                   # A dash ends the word before it: so--but, ill-will.
                   (while (and (>= i 0) (index-of (- (in cps i) 0x2800) opening-cells)
                               (not= (in cps i) (+ 0x2800 (b/cells/dots "36"))))
                     (-- i))
                   (or (< i 0) (= (in cps i) 0x2800) (= (in cps i) (+ 0x2800 (b/cells/dots "36"))))))})

(defn- after-digit-guard
  "§6.? letters straight after a number are not contracted (15th, 3rd)."
  [m]
  (def cps (get-in m [:ctx :cps]))
  (not (and (index-of :contraction (m :tags))
            (let [i (do (var i (dec (m :start)))
                      (while (and (>= i 0) (letter? (in cps i))) (-- i))
                      i)]
              (and (>= i 0) (<= 48 (in cps i) 57))))))

(def table
  (b/table
    :guards [after-digit-guard]
    :name "UEB grade 2"
    :back-grammar back-grammar
    :modules [(capitals/module)
              (numbers/module)
              (grade-1/module plain-cell)]
    :rules rules
    :back-rules back-rules
    # A character the table doesn't know: dots 4, 46, 1346 (as for a
    # hex escape), then its code point in four hex digits, one letter
    # a-p per digit; past U+FFFF, two such escapes for its UTF-16 halves,
    # so an escape is always the same length and letters may follow it.
    :undefined (fn [m]
                 (def cp (first (b/cells/utf8-decode (m :match))))
                 (defn escape [u]
                   (string (ubr "4-46-1346")
                           ;(map |(ubr (letters (string/from-bytes (hex-letter $))))
                                 (string/format "%04x" u))))
                 (if (< cp 0x10000)
                   (escape cp)
                   (let [v (- cp 0x10000)]
                     (string (escape (+ 0xD800 (brshift v 10)))
                             (escape (+ 0xDC00 (band v 0x3FF)))))))))

(set table-ref table)
