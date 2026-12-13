# braille/tables/g3m.janet - Grade 3 Modern (G3M), highly contracted 8-dot
# English braille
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

# Grade 3 Modern (G3M): highly contracted 8-dot English braille, by Ben
# van Poppel. See the G3M reference (v0.90) for the code itself.
#
# The signs are in g3m/signs.janet, alphabetically, each saying where it
# applies and how it joins. This file turns them into rules, and holds
# the mechanisms:
#
#   characters   letters, numbers (a-j with dot 8), punctuation, spaces
#   letter sign  single letters and letter groups standing alone
#   capitals     dot 7 on the first cell of the capital's sign, and the
#                capital phrase
#   joining      which spaces disappear (§3), from the signs' :joins
#   silent e     the e a stem stands for is dropped from what follows

(import ../../braille :as b)
(import ../grammar :as g)
(import ../segments :as sg)
(import ../modules/joining)
(import ../modules/dot-capitals)
(import ../modules/emphasis)
(import ../modules/escape)
(import ../modules/accents)
(import ../words)
(import ./g3m/signs :as signs)
(import ./g3m/predicates :as pr)
(import ./g3m/able-vowels)

# ------------------------------------------------------------------
# Characters

(def letters
  (tabseq [i :range [0 26]]
    (string/from-bytes (+ 97 i))
    (get ["1" "12" "14" "145" "15" "124" "1245" "125" "24" "245" "13" "123" "134"
          "1345" "135" "1234" "12345" "1235" "234" "2345" "136" "1236" "2456" "1346"
          "13456" "1356"] i)))

(def digits
  "§1.3: a-j with dot 8."
  {"1" "18" "2" "128" "3" "148" "4" "1458" "5" "158" "6" "1248" "7" "12458"
   "8" "1258" "9" "248" "0" "2458"})

(def symbols
  # First definition wins, as in liblouis.
  (let [t @{}]
    (each [_ c d] signs/characters (unless (t c) (put t c d)))
    (each c [" " "\t" "\n" "\r" " " " " " " " " " " " "]
      (put t c "0"))
    t))

(def grammar
  # Letter classes for :before and :after (contexts see lower case).
  {:vowel ~(set "aeiou") :vowely ~(set "aeiouy")
   :consonant ~(set "bcdfghjklmnpqrstvwxz") :consonanty ~(set "bcdfghjklmnpqrstvwxyz")
   :digit ~(range "09")
   :space ~(+ (set " \t\n\r") "\u00A0")})

# ------------------------------------------------------------------
# Signs as rules

(defn- plain-dots
  "Dots for the letters of s (the letter sign and the escape write
  groups out this way)."
  [s]
  (string/join (map |(or (letters (string/from-bytes $)) (symbols (string/from-bytes $)) "0") s) "-"))

(defn- not-part?
  "No letter on either side (the letter sign's test)."
  [m]
  (not (words/part? m)))

(defn- pattern
  "A sign's context as the library takes it: word lists and classes as
  they are, other patterns with backtracking (they were written as
  regular expressions)."
  [x]
  (if (and (indexed? x) (not (all string? x))) (b/re x) x))

(def- context-keys [:before :after :not-before :not-after :word-starts :word-ends
                    :previous-word :next-word])

(var short-signs-alone
  ``Write the short sequencing signs where they don't sequence? Some
  two-cell word signs that join the next word stand for words of two
  letters, or for words that would take two cells anyway (he ⠈⠦, if ⠈⠊,
  up ⠈⠥, my ⠸⠜ ...): they are there to sequence. Where they don't (before
  punctuation, at the end of the text, or before a word they don't join),
  using them is a matter of style. true (the default): the sign; false:
  the word as it would be written without it (he ⠓⠑). Set it with
  (b/set-table-setting path "short-signs-alone" false), or the
  command's -s short-signs-alone=false.``
  true)

(var ear-as-ea
  ``Write EAR inside a word, not starting a syllable, as EA then R (⠂⠗:
  pearl ⠏⠂⠗⠇)? This is the older grade 2 form, which some readers
  prefer. true (the default): yes; false: EAR is always ⠑⠜, as in
  modern grade 2 (pearl ⠏⠑⠜⠇). Either way it is ⠑⠜ starting a
  syllable (earn, unearned) and in a weak one (linear, nuclear). Set
  it with (b/set-table-setting path "ear-as-ea" false), or the
  command's -s ear-as-ea=false.``
  true)

(var accented-letters
  ``How to write accented and other modified Latin letters (é, ø, æ,
  ß ...), which G3M leaves to the writer. "escape" (the default):
  liblouis's '\xhhhh', as en-g3m.ctb writes them; "ueb": UEB's
  modifier before the plain letter (é ⠘⠌⠑, ø ⠈⠡⠕, æ ⠁⠘⠖⠑, ß ⠨⠮),
  capitals with dot 7 on the first cell (É ⡘⠌⠑). UEB has no double
  acute (ő): its first transcriber-defined modifier ⠘⠸⠂ stands in.
  Set it with (b/set-table-setting path "accented-letters" "ueb"), or
  the command's -s accented-letters=ueb.``
  "escape")

(var dash-are
  ``How ARE is written straight after a dash (– or —). "joined" (the
  default): joined to the dash, as its sign where it sequences with the
  next word (—are you ⠤⠤⠲⠽), otherwise written out, ⠜⠑ (x – are.
  ⠰⠭⠠⠤⠜⠑⠲), since ⠲ alone after a dash reads as a full stop. "spaced":
  its sign, spaced from the dash (x – are you ⠰⠭⠠⠤⠀⠲⠽). Set it with
  (b/set-table-setting path "dash-are" "spaced"), or the command's
  -s dash-are=spaced.``
  "joined")

(var dropped-e
  ``Back-translation: how to spell a stem's e where the braille doesn't
  say, before -ably, -able(s), -ability, -abilities and -ment(s): a stem
  sign drops it (knowledgeably and knowledgably are both ⠐⠅⠃⠸,
  acknowledgement and acknowledgment both ⠁⠉⠐⠅⠰⠞). "keep" (the default):
  with the e, after dg (knowledgeably, acknowledgement, judgement) and
  wherever the word list knows that spelling (manageably, noticeably).
  "drop": without it, after dg (knowledgably, acknowledgment, judgment)
  and wherever the word list knows that spelling (lovable). "word-list":
  as the search reads it, from the word list alone. Set it with
  (b/set-table-setting path "dropped-e" "drop"), or the command's
  -s dropped-e=drop.``
  "keep")

(var ise-ize
  ``Back-translation: -ise or -ize, where the braille is the same (⠵:
  realise, realize ⠗⠇⠵; organisation ⠸⠪⠵⠠⠼). "word-list" (the
  default): as the search reads it, from the word list (Australian
  English: -ise). "ise" or "ize": always that spelling, wherever the
  braille allows it; words whose -ise is part of the word (wise,
  surprise, revise) are written out in braille and keep it. Set it with
  (b/set-table-setting path "ise-ize" "ize"), or the command's
  -s ise-ize=ize.``
  "word-list")

(def- e-suffixes
  "Endings before which a stem sign drops its e (see dropped-e), longest
  first."
  ["abilities" "ability" "ables" "ably" "able" "ments" "ment"])

(defn- respell-dropped-e
  "The word with or without the e its stem drops (see dropped-e): the
  spelling dropped-e prefers where it is an accepted one (after dg, or
  known to the word list), else the other where that is."
  [w known?]
  (defn vowel? [c] (index-of c (map chr ["a" "e" "i" "o" "u"])))
  (when-let [sfx (find |(string/has-suffix? $ w) e-suffixes)]
    (def stem0 (string/slice w 0 (- (length w) (length sfx))))
    (def bare (if (string/has-suffix? "e" stem0) (string/slice stem0 0 -2) stem0))
    (when (and (> (length bare) 2) (not (vowel? (last bare))))
      (def with-e (string bare "e" sfx))
      (def without (string bare sfx))
      (defn ok? [x] (or (string/has-suffix? "dg" bare) (known? x)))
      (def [want other] (if (= dropped-e "drop") [without with-e] [with-e without]))
      (cond (ok? want) want (ok? other) other))))

(defn- respell-ise [w same?]
  (def [from to] (if (= ise-ize "ize") ["is" "iz"] ["iz" "is"]))
  # Words whose -ise is part of the word have their I written out
  # (§4.1b), so the braille tells them apart.
  (do
    # the last FROM before a, e or i that gives the same braille
    (var found nil)
    (each i (reverse (string/find-all from w))
      (when (and (not found)
                 (index-of (get w (+ i 2)) (map chr ["a" "e" "i"])))
        (def c (string (string/slice w 0 i) to (string/slice w (+ i 2))))
        (when (same? w c) (set found c))))
    found))

(defn- back-respell
  "Back-translation's spelling choices (dropped-e, ise-ize), word by word."
  [w {:known? known? :same? same?}]
  (var x w)
  (unless (= dropped-e "word-list")
    (when-let [y (respell-dropped-e x known?)] (set x y)))
  (unless (= ise-ize "word-list")
    (when-let [y (respell-ise x same?)] (set x y)))
  (when (not= x w) x))

(defn- prefix-cell? [d] (index-of d ["4" "45" "5" "456"]))

(defn- sequencing-two-cell?
  "A two-cell word sign that joins the following word (§6.2)."
  [sn]
  (and (string? (sn :to)) (= (sn :joins) :next)
       (let [ds (string/split "-" (sn :to))] (and (= 2 (length ds)) (prefix-cell? (first ds))))))

(def- sequencing-words
  (tabseq [sn :in signs/signs :when (sequencing-two-cell? sn)] (sn :here) true))

(defn sign-rule
  "The rule for one sign (see signs.janet): the sign itself, with its
  contexts as patterns."
  [sn]
  (def r (merge sn {:tags [:sign ;(get sn :tags [])] :sign sn :print (or (sn :print) (sn :here))}))
  (each k context-keys (when-let [x (sn k)] (put r k (pattern x))))
  (when (sn :forward-only) (put r :back false))
  # Signs that write EAR as EA then R (swear, beard, rear ...) write it
  # ⠑⠜ when ear-as-ea is false.
  (when (and (string? (sn :to)) (string/find "ear" (sn :here))
             (string/find "2-1235" (sn :to)))
    (def old (sn :to))
    (def new (string/replace "2-1235" "15-345" old))
    (put r :to (fn [m] (if ear-as-ea old new))))
  # Declined while working out how such a word is written without it:
  # every sign for the word, not only the one that sequences.
  (when (sequencing-words (sn :here))
    (def w (sn :when))
    (put r :when (fn [m] (and (not (dyn :g3m/without-short)) (or (nil? w) (w m))))))
  r)

# ------------------------------------------------------------------
# Letter sign (letsign 56): a letter, or a letter group listed in
# signs/letter-groups, or a cluster of consonants, standing alone. Not
# for a, i, o (noletsign), nor for a letter an apostrophe joins to a word
# (you'd, y'all, rock'n'roll).

(def- contraction-set (tabseq [c :in signs/letter-groups] c true))

(defn- marks-join-letters?
  "Do question marks run between these letters and more letters,
  standing for letters inside one word (h??se, b?d)?"
  [cps start end]
  (defn mark? [c] (= c 63))
  (var i (dec start))
  (while (mark? (get cps i)) (-- i))
  (var j end)
  (while (mark? (get cps j)) (++ j))
  (or (and (< i (dec start)) (>= i 0) (g/letter-cp? (get cps i)))
      (and (> j end) (g/letter-cp? (get cps j 32)))))

(defn- letsign-ok?
  "Alone, not after a digit, and not joined by an apostrophe to a word
  before it, nor (a single letter) to one after it: you'd, y'all, but
  Fr's and bb's take the letter sign. Nor where question marks join the
  letters to more, inside a word (h??se ⠓⢦⢦⠎⠑)."
  [m &opt group]
  (def cps (get-in m [:ctx :cps]))
  (def before (get cps (dec (m :start))))
  (and (not-part? m)
       (not (marks-join-letters? cps (m :start) (m :end)))
       (or group
           (not (and (= (get cps (m :end)) 39) (g/letter-cp? (get cps (inc (m :end)) 32)))))
       (not (and (= before 39) (g/letter-cp? (get cps (- (m :start) 2) 32))))
       (not (words/digit? before))))

(defn- closing-quote?
  "Does the ’ at `at` close a quote? Print uses ’ for the apostrophe too.
  Before a letter or digit, or after a space, it is an apostrophe (it’s,
  ’tis, ’90s). At a word's end it closes, even with no ‘ on this line (a
  quote can span lines), unless it follows s or in (dogs’, goin’): those
  close only a ‘ that is open with no other ’ left to close it (‘the
  dogs’ bones’)."
  [cps at]
  (defn elided? [j]
    (or (index-of (get cps (dec j)) [115 83])
        (and (index-of (get cps (dec j)) [110 78])
             (index-of (get cps (- j 2)) [105 73]))))
  (defn can-close? [j]
    (def before (get cps (dec j)))
    (def after (get cps (inc j)))
    (and (= (in cps j) 0x2019) before
         (not (words/blank? before))
         (not (pr/word-cp? after))))
  (defn close-later? [j]
    (var k (inc j))
    (var found false)
    (while (and (not found) (< k (length cps)) (not= (in cps k) 0x2018))
      (when (can-close? k) (set found true))
      (++ k))
    found)
  (var depth 0)
  (var closes false)
  (for j 0 (inc at)
    (def c (in cps j))
    (cond
      (= c 0x2018) (++ depth)
      (= c 0x2019)
      (do
        (set closes (and (can-close? j)
                         (if (> depth 0)
                           (not (and (elided? j) (close-later? j)))
                           (not (elided? j)))))
        (when (and closes (> depth 0)) (-- depth)))))
  closes)

(def verbatim-braille-rule
  "Braille characters in the print are written as themselves, each run
  between full cells, ⣿ (§2): the cells ⠞⠁⠃ in a sentence are
  ⣿⠞⠁⠃⣿."
  {:here ~(some (* "\xE2" (range "\xA0\xA3") (range "\x80\xBF")))
   :to (fn [m] (string "⣿" (m :match) "⣿"))
   :tags [:symbol :verbatim]
   :back false})

(def quote-rules
  "Whatever print uses for an apostrophe is ⠄ (the fold reads ’ as '); a
  ’ is the closing single quote ⣠ only where it closes a ‘ (§2)."
  [{:here "'" :to "678" :tags [:symbol] :priority 1
    :when (fn [m]
            (def ctx (m :ctx))
            (and (= (get-in ctx [:orig-cps (m :start)]) 0x2019)
                 (closing-quote? (ctx :orig-cps) (m :start))))}])

(defn- consonant-cluster?
  "Two or more letters and no vowel (y counts as one): Mr, gh, bg, hmm.
  Standing alone it would read as a contraction, so it takes the letter
  sign and is written out (§6.1e)."
  [w]
  (and (> (length w) 1)
       (all |(index-of $ (string/bytes "bcdfghjklmnpqrstvwxz")) w)))

(def- titles
  "Titles that are clusters but read as no sign without the letter sign,
  so take none (§6.1e): Mr, Mrs, Ms, Mx, Rt, and Dr, as DURE alone
  is written out. Fr, Sr, Lt and the like keep it, since ⡋⠗ is FRIEND,
  ⡎⠗ SURE, ⡇⠞ LET."
  {"mr" true "mrs" true "ms" true "mx" true "rt" true "dr" true})

(defn- plain-letters?
  "Every character of s one of the plain letters a-z: the letter sign
  is for those, which could read as signs; a modified letter (é) can't."
  [s]
  (all |(letters (string/from-bytes $)) s))

(def letsign-rules
  [{:here :letter
    :when (fn [m] (and (plain-letters? (m :match-folded)) (letsign-ok? m)
                       (not (index-of (m :match-folded) ["a" "i" "o"]))))
    # q keeps its dot-6 escape (§6.1) after the letter sign
    :to (fn [m] (string "56-" (if (= (m :match-folded) "q") "6-12345" (letters (m :match-folded)))))
    :tags [:letter :letsign]}
   {:here ~(some :letter)
    :when (fn [m] (and (plain-letters? (m :match-folded))
                       (or (contraction-set (m :match-folded))
                           (and (consonant-cluster? (m :match-folded))
                                (not (titles (m :match-folded)))))
                       (letsign-ok? m (> (length (m :match-folded)) 1))))
    :to (fn [m] (string "56-" (plain-dots (m :match-folded))))
    :tags [:letters :letsign]}])

# ------------------------------------------------------------------
# Capitals (§1.2): dot 7 on the first cell of each capital's sign. A
# capital starts a new sign. A word all in capitals has dot 7 on every
# letter and isn't contracted (capsnocont); a run of two or more such
# words is a capital phrase instead, ⠠⠠ ... ⠠⠄, written as lower case.

# They are the library's dot-capitals module, with G3M's defaults; its
# hook goes among G3M's own (below), after joining and the short signs.
# G3M adds two exceptions of its own (caps-guard).

# AM I may have its capital I inside it (⠂⡊), written by its own rule.
(def- caps (dot-capitals/module {:inner-ok |(= "am i" (get-in $ [:rule :sign :here]))}))
(def- emph (emphasis/module))

(def- upper? g/upper?)

(defn- in-phrase? [ctx i]
  (some (fn [[s e]] (and (<= s i) (< i e))) (dot-capitals/phrases ctx)))

(defn- ends-in-6?
  "Does the sign's braille end in cell 6 (IA)? Before ⠠⠄ it would read
  as ⠠⠠, the start of a phrase."
  [m]
  (def to (get-in m [:rule :sign :to]))
  (and (string? to) (or (= to "6") (string/has-suffix? "-6" to))))

(defn- caps-guard
  "G3M's exceptions to the capitals module's rules."
  [m]
  (def ctx (m :ctx))
  (def cps (ctx :orig-cps))
  (cond
    # A capital EN ending a word is written out, E then N: ⡢ there is >
    # (AmEn ⡁⠍⡑⠝).
    (and (= (get-in m [:rule :sign :here]) "en") (upper? (in cps (m :start)))
         (not (g/letter-cp? (get cps (m :end) 32))) (not (in-phrase? ctx (m :start))))
    false
    # In a capital phrase, a sign ending in cell 6 (IA) is spelt out
    # where ⠄ would follow it, so ⠠⠄ can't be taken for the phrase's end:
    # directly before the close (BOHEMIA ⠃⠕⠓⠑⠍⠊⠁⠠⠄, not ⠍⠠⠠⠄) or an
    # apostrophe (AUSTRALIA'S ⠡⠌⠗⠁⠇⠊⠁⠄⠎) (§1.2).
    (and (> (m :end) (m :start)) (ends-in-6? m) (in-phrase? ctx (m :start))
         (or (some (fn [[_ e]] (= e (m :end))) (dot-capitals/phrases ctx))
             (index-of (get cps (m :end)) [39 0x2019])))
    false
    true))

(defn- after-digit-guard
  "No contractions in letters straight after a digit (4chan ⢙⠉⠓⠁⠝, 15th
  ⢁⢑⠞⠓, 3more ⢉⠍⠕⠗⠑). Before a digit they stay (fish2 ⠋⠊⠩⢃)."
  [m]
  (not (and (or (index-of :sign (m :tags)) (index-of :able-stem (m :tags)))
            (> (- (m :end) (m :start)) 1)
            (g/letter-cp? (get-in m [:ctx :cps (m :start)]))
            (words/after-digit? m))))

(defn- tag? [seg tag] (index-of tag (get seg :tags [])))

(defn- blank-seg?
  "Is the segment's output a single blank cell (a space kept)?"
  [seg]
  (= [0x2800] (tuple ;(seg :out))))

# ------------------------------------------------------------------
# Joining (§3) is the library's joining module: each sign's :joins,
# :join-only and :join-except say which spaces go.

(defn- exact-cell
  "Cell i of a segment's output."
  [seg i]
  (when-let [u (get (seg :out) i)] (b/cells/unit->cell u)))

(defn- dots? [c & ds] (and c (some |(= c (b/cells/dots $)) ds)))

(defn- silent-e-hook
  "The silent-e flag (§6.3): the e a stem stands for is dropped from what
  follows it."
  [segs ctx]
  (def live (filter |(not (empty? ($ :out))) segs))
  (for i 0 (length live)
    (def seg (in live i))
    (def R (get live (inc i)))
    (when (and R (tag? seg :silent-e))
      # The cell after R's first, which may be in the segment after it.
      (def next2 (or (exact-cell R 1) (when-let [R2 (get live (+ i 2))] (exact-cell R2 0))))
      (def c (exact-cell R 0))
      # and the one after that: EA before -bly (knowledgeably ⠐⠅⠃⠸)
      (def next3 (let [cells (mapcat |(map b/cells/unit->cell ($ :out))
                                     (array/slice live (inc i) (min (length live) (+ i 4))))]
                   (get cells 2)))
      (cond
        (dots? c "15") (put R :out (array/slice (R :out) 1))
        (dots? c "156") (put R :out (put (array/slice (R :out)) 0 (b/cells/unit (b/cells/dots "234"))))
        (and (dots? c "1" "2") (dots? next2 "45")) (put R :out (array/slice (R :out) 1))
        (and (dots? c "2") (dots? next2 "12") (dots? next3 "456")) (put R :out (array/slice (R :out) 1)))))
  segs)

# ------------------------------------------------------------------

(defn- e-flag-variants
  "A stem with the silent-e flag (§6.3) may stand for the stem with its
  e, or before a, e, i (lov: lov, love, lova...), or with the ea it
  drops before -bly (knowledgeably ⠐⠅⠃⠸)."
  [piece]
  (if (index-of :silent-e (get-in piece [:rule :sign :tags] []))
    (map |(string (piece :print) $) ["" "e" "a" "i" "ea"])
    [(piece :print)]))

# ------------------------------------------------------------------
# Short sequencing signs where they don't sequence (short-signs-alone).

(def- short-plain
  "Each short sequencing sign's word and how it is written without the
  sign; filled in once the table exists (below)."
  @{})

(defn- short-sign-hook
  "With short-signs-alone false, a short sequencing sign that ended up
  not joined to the next word is written as it would be without it."
  [segs ctx]
  (if short-signs-alone
    segs
    (do
      (def cps (ctx :cps))
      (for i 0 (length segs)
        (def seg (in segs i))
        (when-let [sn (get-in seg [:rule :sign])
                   plain (short-plain (sn :here))]
          (def R (get segs (inc i)))
          (def joined (and R (g/letter-cp? (get cps (R :start) 32))
                           (not (blank-seg? R))))
          (unless joined
            (put seg :out (array ;(b/cells/utf8-decode plain))))))
      segs)))

(def- able-position
  "Where a short form's -able rule may start, from where the short form
  may: nil where it can't be followed by more of the word."
  {:word :word-start :word-start :word-start :begins :word-start
   :not-start :not-start :inside :not-start})

(def- able-prefixes
  "What may come before a short form that may start anywhere, for its
  -able rule: nothing, or a common prefix."
  ["" "dis" "il" "im" "in" "ir" "mis" "non" "over" "pre" "pro" "re" "repro" "un" "under" "unpro"])

(def able-rules
  ``A short form before -able, -ably, -ability, -abilities, or the same
  with i, drops that a or i (dependable ⠙⠏⠘, dependably ⠙⠏⠃⠸,
  definable ⠙⠋⠘): for each short form's sign (signs/able-stems) that
  takes them (g3m/able-vowels.janet), the stem with its a or i, written
  as the sign, before b and le, ly or ilit. A short form's signs count,
  with what may come before them, but not one that writes the stem out
  letter by letter (an exception, as READ before d, j, m ...); a sign
  that may start anywhere must start the word or follow one of
  able-prefixes (unavoidable), so that a stem inside another word (rang
  in frangible) isn't taken for it.``
  (seq [sn :in signs/signs
        :when (and (string? (sn :to)) (string/find "-" (sn :to))
                   (index-of (sn :here) signs/able-stems)
                   (able-vowels/able-vowels (sn :here))
                   (or (nil? (sn :at)) (able-position (sn :at)))
                   # not a sign that writes the stem out (an exception)
                   (not= (sn :to) (plain-dots (sn :here)))
                   # nor one with conditions after it of its own
                   (all |(nil? (sn $)) [:not-after :word-ends :next-word]))
        v :in (map string/from-bytes (able-vowels/able-vowels (sn :here)))]
    (def where
      (cond
        (sn :at) {:at (able-position (sn :at))}
        (or (sn :word-starts) (sn :before)) {}
        {:word-starts able-prefixes}))
    (def r (sign-rule (merge (table/to-struct
                        (tabseq [k :in [:before :not-before :word-starts :previous-word :when]
                                 :when (sn k)] k (sn k)))
                      {:here (string (sn :here) v) :to (sn :to)
                       :after '(* "b" (+ "le" "ly" "ilit"))
                       :tags [:able-stem]}
                      where)))
    # Back-translation by search reads both as -able, the commoner after
    # these, as it did before: the -ible form offers it nothing new.
    (put r :print (string (sn :here) "a"))))

(defn- dash-are-hook
  "ARE written as its sign, ⠲ (also the full stop), straight after a dash:
  see the setting dash-are. Where ARE isn't contracted (x–are ⠜⠑) the
  dash stays joined either way."
  [segs ctx]
  (def cps (ctx :cps))
  (var i 1)
  (while (< i (length segs))
    (def seg (in segs i))
    (def L (in segs (dec i)))
    (def R (get segs (inc i)))
    # the cheap tests first; then the last print before ARE a dash
    (when (and (= "are" (get-in seg [:rule :sign :here]))
               (= 0x2824 (last (L :out)))
               (index-of (last (filter |(not (words/blank? $))
                                       (array/slice cps (L :start) (L :end))))
                         [0x2013 0x2014]))
      (if (= dash-are "spaced")
        (do (array/insert segs i (sg/indicator (seg :start) "0" [:space]))
            (++ i))
        # Joined: the sign where the next word follows with no blank
        # (they sequence), otherwise ⠜⠑.
        (unless (and R (not (blank-seg? R))
                     (g/letter-cp? (get cps (R :start) 32)))
          (put segs i (merge seg {:out @[0x281C 0x2811]})))))
    (++ i))
  segs)

(def- written-low
  "The low signs that join the word before them, as they are written out
  (they are ⠈⠣⠜⠑ at a line's end)."
  {"are" [0x281C 0x2811] "was" [0x283A 0x2801 0x280E] "were" [0x283A 0x283B 0x2811]
   "has" [0x2813 0x2801 0x280E] "be" [0x2803 0x2811]})

(def- line-end-marks
  "What may follow a word at a line's end: . , ; : ! ? … and closing
  quotes and brackets (’ reads as ' here)."
  pr/closing-marks)

(defn- line-end-low-hook
  "At the end of a line (nothing but punctuation after it), a low sign
  that the word before has joined onto is written out, not contracted:
  they are ⠈⠣⠜⠑, he was ⠈⠦⠺⠁⠎. Glued to the line's end, its sign would
  read as punctuation. Standing apart it keeps its sign (dog are ⠙⠕⠛⠀⠲).
  (AND always keeps its sign; AT, AN and TO are written out at a line's
  end by their own rules.)"
  [segs ctx]
  (def cps (ctx :cps))
  (for i 0 (length segs)
    (def seg (in segs i))
    (def L (get segs (dec i) {:out [0x2800] :end -1}))
    (when-let [w (written-low (get-in seg [:rule :sign :here]))]
      (when (and (= 1 (length (seg :out)))
                 (not (blank-seg? L))
                 (> (seg :start) (L :end) -1)
                 # The line's end: only punctuation marks after it, no
                 # space (a space after means more follows: back-search
                 # translates a word so)
                 (all |(index-of $ line-end-marks) (slice cps (seg :end))))
        (put segs i (merge seg {:out (array ;w)})))))
  segs)

(def- is-after-marks
  "Punctuation that IS keeps its space after: , ; : . ! ? … ) ] } ” ’ \" '
  (’ reads as ' here)."
  pr/closing-marks)

(defn- is-after-punct-hook
  "IS, contracted or not, keeps its space after punctuation: it, is not
  ⠭⠂⠀⠒⠝, not joined as IS NOT would be after a word (it is not ⠭⠒⠝).
  Where joining took the space away, it goes back."
  [segs ctx]
  (def cps (ctx :cps))
  (var i 1)
  (while (< i (length segs))
    (def seg (in segs i))
    (def L (in segs (dec i)))
    (def s (seg :start))
    (when (and (= (g/lower-cp (get cps s 32)) (chr "i"))
               (= (g/lower-cp (get cps (inc s) 32)) (chr "s"))
               (not (g/letter-cp? (get cps (+ s 2) 32)))
               (not (blank-seg? L))
               (words/blank? (get cps (dec s)))
               (index-of (get cps (dec (L :end))) is-after-marks))
      (array/insert segs i (sg/indicator s "0" [:space]))
      (++ i))
    (++ i))
  segs)

# ------------------------------------------------------------------
# Without sequencing (experimental, braille/tables/g3m-flat.janet): no
# sign joins another word. Signs that only stand between or before
# words stand alone; those that depend on the word before or after go;
# is, at and an are written out.

(defn- lower-cells?
  "Cells all in the lower part of the cell (dots 2, 3, 5, 6)."
  [to]
  (and (string? to)
       (all |(and (not (empty? $)) (all |(index-of $ (map chr ["2" "3" "5" "6"])) $))
            (string/split "-" to))))

(defn- daylight?
  "A space, or the edge of the text, on both sides of the match."
  [m]
  (def cps (get-in m [:ctx :cps]))
  (and (words/space? (get cps (dec (m :start)))) (words/space? (get cps (m :end)))))

(def- flat-signs
  "The signs, for G3M without sequencing."
  (seq [sn :in signs/signs
        :unless (or (sn :previous-word) (sn :next-word)
                    (index-of (sn :here) ["am i" "i am" "are not" "is not" "was not"
                                          "that it" "which it" "can not"])
                    (and (string/find " " (sn :here)) (string? (sn :to))
                         (string/find "-0-" (sn :to)))
                    (and (index-of (sn :here) ["is" "at" "an"])
                         (or (sn :at) (sn :between-words))))]
    (def r (merge sn))
    (each k [:joins :join-only :join-except :between-words :needs-next-word] (put r k nil))
    (when (sn :between-words) (put r :at :word))
    # A lower word sign needs daylight: a space, or the start or end of
    # the line, on both sides. Touching punctuation it would read as
    # punctuation (to !, were ") or as another sign (in! into).
    (when (and (lower-cells? (sn :to)) (or (r :at) (sn :between-words))
               (index-of (r :at) [:word :spaced]))
      (def w (r :when))
      (put r :when (fn [m] (and (daylight? m) (or (nil? w) (w m))))))
    r))

# ------------------------------------------------------------------

(def- lexicon-file
  "The word list back-search prefers readings from: Australian English,
  from SCOWL (see braille/data/README.md). Set another with
  b/use-lexicon or the command's -w."
  (string (let [f (dyn :current-file)
                i (last (string/find-all "/" f))]
            (if i (string/slice f 0 i) "."))
          "/../data/words-en-au.tsv"))

(defn make-table
  "Build a G3M table. :sequencing false makes G3M without sequencing
  (experimental): no sign joins another word. Both share this module's
  settings."
  [&named sequencing]
  (default sequencing true)
  (b/table
    # Braille reads back by search (b/back-search), not rule by rule.
    :back-by-search true
    :lexicon-file lexicon-file
    # Spelling the braille can't settle (settings dropped-e, ise-ize)
    :search-respell back-respell
    :search-caps-dot 0x40
    :search-variants e-flag-variants
    :search-pieces [["⠰" ""]]
    # A capital's dot 7 may follow the letter sign or an escape (⠰⠠⡟ Q).
    :search-caps-skip [0x2830 0x2820]
    # Where a space may leave no blank: where signs join (and so,
    # without sequencing, nowhere).
    :search-space-ok (when sequencing joining/space-ok?)
    # A capital phrase reads as lower case, then goes into capitals; IA
    # is spelt out before its close (see caps-guard).
    :search-spans [{:open "⠠⠠" :close "⠠⠄" :print string/ascii-upper
                    :respell [["⠊⠁⠄" "⠠⠄"] ["⠊⠁$" "⠠"]]}
                   # braille quoted verbatim (§2)
                   {:open "⣿" :close "⣿" :literal true}]
    # A slash typed as ⣌ between letters reads as the ⠐⠂ written there (§2)
    :search-inside [["⣌" "⠐⠂"]]
    # A letter sign typed where a run of letters starts, though the
    # letters need none (⠰⠝⠑ for ne, ⢆⠰⠝⠑⡰ for (ne))
    :search-starting-optional ["⠰"]
    # The escape for a literal j, q, z or x (§6.1) where a run of
    # letters starts but the table wouldn't write it: alone, with or
    # for the letter sign (⠠⠟ q, ⠠⠭ x); before more letters, needless
    # (⠠⠚⠁⠵⠵ jazz)
    :search-escape ["⠠" "⠰"]
    # A word in capitals is written letter for letter (§1.2), so read so
    :search-capitals-literal true
    :name (if sequencing "G3M" "G3M without sequencing")
    # Match lower case, and read ’ as ' (liblouis writes both as ⠄).
    :fold (fn [c] (if (= c 0x2019) 39 (g/lower-cp c)))
    :grammar grammar
    :guards [caps-guard after-digit-guard ;(caps :guards) ;(emph :guards)]
    # Emphasis (§1.4) last: its indicators go between the finished signs.
    :hooks [;(if sequencing [joining/hook line-end-low-hook] []) short-sign-hook is-after-punct-hook
            ;(caps :hooks) silent-e-hook
            dash-are-hook
            ;(emph :hooks)]
    :emphasis (emph :emphasis)
    # A character with no definition: liblouis's escape, '\xhhhh', read
    # back too (by search, as a span).
    :modules [(escape/module |(or (letters $) (digits $) (symbols $) "0") {:capital-dot 0x40})]
    # Signs first: on a tie they win over the plain characters.
    :rules [;(map sign-rule (if sequencing signs/signs flat-signs))
            ;able-rules
            # EAR always ⠑⠜ when ear-as-ea is false
            {:here "ear" :to "15-345" :when (fn [_] (not ear-as-ea))}
            ;letsign-rules
            ;quote-rules
            verbatim-braille-rule
            (b/char-map letters :tags [:letter])
            (b/char-map (accents/chars letters) :tags [:letter :accent]
                        :when (fn [_] (= accented-letters "ueb")))
            (b/char-map digits :tags [:digit])
            (b/char-map symbols :tags [:symbol])]))

(def table (make-table))

# The short sequencing signs: those for two-letter words, or for words
# that take two cells without them.
(each w (keys sequencing-words)
  (def plain (with-dyns [:g3m/without-short true] ((b/translate table w) :braille)))
  (when (or (= 2 (length w)) (<= (length (b/cells/utf8-decode plain)) 2))
    (put short-plain w plain)))
