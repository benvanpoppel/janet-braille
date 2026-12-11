# braille/search.janet - back-translation by search, checked by
# translating forward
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

# Back-translation by search, checked by translating forward.
#
# Some codes can't be back-translated rule by rule: signs depend on
# context, spaces between words disappear, and the same cells mean
# different things in different places. If the forward table is right,
# though, a reading of some braille is right exactly when translating it
# forward gives that braille back. This module searches for such
# readings:
#
#   1. The braille is cut into chunks at blank cells. (A blank always
#      comes from a space, though not every space leaves a blank.)
#   2. Each chunk is read as a sequence of pieces: cells -> print, taken
#      from the forward rules with no context at all, so there are many
#      candidate readings, some with spaces between pieces.
#   3. Readings are tried cheapest first (fewer pieces, fewer added
#      spaces, known words); the first whose forward translation gives
#      the chunk back is the answer.
#
# Pieces come from every forward rule with a fixed output: its :here (or
# its :print, for rules whose :here is a pattern) against its output with
# markers removed. A table can add pieces with :search-pieces and variants
# with :search-variants (fn [piece] ...) -> more print strings for it.

(import ./cells)
(import ./grammar :as g)
(import ./table :as tb)
(import ./translate :as tr)
# Word lists in C, out of the collector's way (braille/native.c)
(import ./native)

(def- memo-limit
  "How many answers a memo keeps before it starts again: enough for a
  long session's reading, small enough that one can't grow for ever."
  100000)

(defn- strip-markers [units]
  (seq [u :in units
        :let [c (cells/unit->cell u)]
        :when (and c (not (cells/marker? u)))]
    u))

(defn- piece-key [units] (cells/utf8-encode units))

(defn- pieces
  "Index of pieces for table t: braille string -> @[@{:print :tags}],
  built once."
  [t]
  (or (t :cache/pieces)
      (let [idx @{}
            variants (t :search-variants)]
        (defn add [braille print tags rule]
          (when (and (not (empty? braille)) print)
            (def arr (or (idx braille) (do (def a @[]) (put idx braille a) a)))
            # Where in a word the rule may stand, from its :at.
            (def [before after] (if (and rule (rule :at)) (tb/positions (rule :at)) [nil nil]))
            (each p (if variants (variants @{:braille braille :print print :tags tags :rule rule}) [print])
              # The same print from two rules: keep the looser placement.
              (if-let [e (find |(= ($ :print) p) arr)]
                (do (when rule (array/push (e :rules) rule))
                  (unless (= (e :starts) before) (put e :starts nil))
                  (unless (= (e :ends) after) (put e :ends nil)))
                # :rules: every rule this piece reads back, for the
                # table's :search-space-ok
                (array/push arr @{:print p :tags tags :rules (if rule @[rule] @[])
                                  :starts before :ends after})))))
        (each r (get-in t [:forward :rules])
          (cond
            (r :pairs)
            (eachp [c b] (r :pairs) (add b c (r :tags) r))
            (and (r :units) (or (r :print) (string? (r :here))))
            (add (piece-key (strip-markers (r :units))) (or (r :print) (r :here)) (r :tags) r)))
        (each [b p] (get t :search-pieces []) (add b p [:extra] nil))
        (put t :cache/pieces idx)
        (put t :cache/max (max ;(map |(length (cells/utf8-decode $)) (keys idx))))
        idx)))

# ------------------------------------------------------------------

(defn- capital-at
  "Where the capital dot is in part, or nil: the first cell, or the cell
  after the signs in :search-caps-skip (a letter sign, an escape)."
  [t part]
  (def caps (t :search-caps-dot))
  (when caps
    (def skip (get t :search-caps-skip []))
    (var k 0)
    (while (and (< k (dec (length part))) (index-of (in part k) skip)) (++ k))
    (def c (cells/unit->cell (in part k)))
    (when (and c (not (zero? (band c caps)))) k)))

(defn- capital-letter?
  "Is cell j of cs a capital letter: the capital dot, and without it a
  cell the table reads as a letter alone."
  [t idx cs j]
  (def caps (t :search-caps-dot))
  (when-let [u (get cs j)
             _ (and caps (> j -1))
             c (cells/unit->cell u)
             _ (and (not= 0 (band c caps)) (= 0 (band c 0x80)))]
    (def plain (cells/cell->cp (band c (bnot caps))))
    (some |(let [ps (cells/utf8-decode ($ :print))]
             (and (= 1 (length ps)) (g/letter-cp? (in ps 0))))
          (get idx (piece-key [plain]) []))))

(defn- lookup
  "Pieces matching cells at position i: [n print piece] where n is the
  number of cells taken. A cell with dot 7 at its start (when the table
  says capitals are dot 7) gives the piece a capital. A table's
  :search-pieces-at, (fn [cells i]) -> [[n print] ...], adds pieces of
  its own: cells it reads however long they are. With
  :search-capitals-literal, a capital letter next to another (a word
  in capitals, which G3M writes letter for letter) is that letter
  alone."
  [t cs i]
  (def idx (pieces t))
  (def caps (t :search-caps-dot))
  (def out @[])
  (def literal (and (t :search-capitals-literal)
                    (capital-letter? t idx cs i)
                    (or (capital-letter? t idx cs (dec i)) (capital-letter? t idx cs (inc i)))))
  (for n 1 (inc (min (t :cache/max) (- (length cs) i)))
    (def part (slice cs i (+ i n)))
    # The cells as they are, and (if one has the capital dot) without it:
    # a symbol may use dot 7 itself.
    (def k (capital-at t part))
    (def tries @[[part false]])
    (when k
      (array/push tries [(seq [[j u] :pairs part]
                           (if (= j k) (cells/cell->cp (band (cells/unit->cell u) (bnot caps))) u))
                         true]))
    (each [cells-try capital] tries
      (each p (get idx (piece-key cells-try) [])
        (def pr (p :print))
        (def ps (cells/utf8-decode pr))
        (def j (find-index g/letter-cp? ps))
        # A capital needs a letter to go on.
        (when (or (not capital) j)
          (array/push out [n (if capital
                               (cells/utf8-encode (seq [[k c] :pairs ps] (if (= k j) (g/upper-cp c) c)))
                               pr)
                           p])))))
  # Pieces of any length the table reads itself (:search-pieces-at), such
  # as a character's escape (braille/modules/escape).
  (when-let [f (t :search-pieces-at)]
    (each [n pr] (f cs i)
      (array/push out [n pr @{:print pr :tags [:extra] :rules @[]}])))
  (if literal
    (filter (fn [[n pr]] (and (= n 1) (let [ps (cells/utf8-decode pr)]
                                          (and (= 1 (length ps)) (g/letter-cp? (in ps 0))))))
            out)
    out))

(def- suffixes
  "Endings a known word may take, for words the lexicon doesn't list."
  ["s" "es" "ed" "d" "ing" "er" "ers" "est" "ly" "ily" "ness" "ment" "ments"
   "able" "ably" "ible" "ibly" "ful" "fully" "less" "ish" "ous" "al" "ally"
   "ion" "ions" "ation" "ations" "ive" "ity" "ities" "ies" "ied" "ier" "iest"
   "y" "en" "ism" "ist" "ists" "ize" "ized" "ise" "ised" "ship" "hood" "'s" "s'"])

(def- prefixes-list ["un" "re" "dis" "in" "im" "non" "mis" "pre" "over" "under" "out" "be" "con"])

(defn ranked-lexicon
  "A lexicon from words in order of frequency (most common first): the
  commonest cost nothing, rarer ones a little, so that a common reading
  wins over a rare one (them, not gh)."
  [words]
  (def lex (native/words))
  (eachp [i w] words
    (def w (string/ascii-lower w))
    (unless (lex w) (put lex w (cond (< i 1000) 0 (< i 5000) 1 2))))
  lex)

(defn read-lexicon
  "A lexicon from the text of a word-list file: one word a line, either
  word TAB cost (0 for the commonest), or words alone, most common first
  (see `ranked-lexicon`). Lines starting with # are comments."
  [text]
  (def lines (filter |(not (or (empty? $) (string/has-prefix? "#" $)))
                     (map string/trimr (string/split "\n" text))))
  (if (some |(string/find "\t" $) lines)
    (let [lex (native/words)]
      (each l lines
        (def [w c] (string/split "\t" l))
        (def w (string/ascii-lower w))
        (def c (or (scan-number (or c "0")) 0))
        (when (or (nil? (lex w)) (< c (lex w))) (put lex w c)))
      lex)
    (ranked-lexicon lines)))

(defn word-source
  "A lexicon backed by functions, for a spellchecker: (cost word) is a
  number (0 for the commonest), true for a known word, or nil for an
  unknown one; known? may be given instead. base, an ordinary lexicon
  (a table of words), gives the search what a spellchecker can't: which
  letters could still start a word, and how English spells, for words
  no one knows. Answers are remembered."
  [&named cost known? base]
  (assert (or cost known?) "word-source needs :cost or :known?")
  @{:word-source true
    :cost (or cost (fn [w] (when (known? w) 0)))
    :base base
    :answers @{}})

(defn- has
  "The lexicon's cost for w: a number, or nil if it doesn't know w."
  [lexicon w]
  (if (lexicon :word-source)
    # Answers are remembered, an unknown word as false (nil would remove
    # the key), up to memo-limit of them.
    (let [answers (lexicon :answers)
          a (get answers w :none)]
      (cond
        (= a false) nil
        (not= a :none) a
        (let [c ((lexicon :cost) w)
              c (cond (number? c) c c 0 nil)]
          (when (>= (length answers) memo-limit) (table/clear answers))
          (put answers w (if (nil? c) false c))
          c)))
    (let [c (lexicon w)] (cond (number? c) c c 0 nil))))

(defn- base-of
  "The table of words behind a lexicon (nil for a word source without one)."
  [lexicon]
  (if (lexicon :word-source) (lexicon :base) lexicon))

(defn lexicon-has?
  "Does the lexicon know the word w (lower case) itself?"
  [lexicon w]
  (truthy? (and lexicon (has lexicon w))))

(defn- compound?
  "Is w two of the lexicon's commonest words (cost 0), each of four
  letters or more (watch+list, punch+bowl)? Shorter or rarer parts let
  short names and abbreviations split into junk (jun as just+un, jour
  as just+our)."
  [lexicon w]
  (def n (length w))
  (var found false)
  (for i 4 (- n 3)
    (when (and (not found) (= 0 (has lexicon (string/slice w 0 i))) (= 0 (has lexicon (string/slice w i))))
      (set found true)))
  found)

(defn- known? [lexicon w depth]
  (or (has lexicon w)
      (and (> depth 0)
           (or
             (compound? lexicon w)
             (some (fn [suf]
                     (when (and (string/has-suffix? suf w) (> (length w) (+ 2 (length suf))))
                       (def stem (string/slice w 0 (- (length w) (length suf))))
                       # A stem's final e goes before a vowel: lovable,
                       # not loveable; determined, not determineed.
                       (def e-kept (and (string/has-suffix? "e" stem)
                                        (index-of (first suf) (string/bytes "aeiouy"))))
                       # A consonant's y becomes i: qualities, not qualitys.
                       (def y-kept (and (string/has-suffix? "y" stem) (> (length stem) 1)
                                        (not (index-of (get stem (- (length stem) 2)) (string/bytes "aeiou")))
                                        (not (string/has-prefix? "i" suf))
                                        (not (string/has-prefix? "'" suf))))
                       (and (not e-kept) (not y-kept)
                       (or (known? lexicon stem (dec depth))
                           # love+able -> lovable; carry+ied -> carried
                           (has lexicon (string stem "e"))
                           (and (string/has-suffix? "i" stem) (has lexicon (string (string/slice stem 0 -2) "y")))
                           # stop+ed -> stopped
                           (and (> (length stem) 3)
                                (= (last stem) (get stem (- (length stem) 2)))
                                (not (index-of (last stem) (string/bytes "aeiouy")))
                                (index-of (first suf) (string/bytes "aeiouy"))
                                (has lexicon (string/slice stem 0 -2)))))))
                   suffixes)
             (some (fn [pre]
                     (and (string/has-prefix? pre w) (> (length w) (+ 3 (length pre)))
                          (known? lexicon (string/slice w (length pre)) (dec depth))))
                   prefixes-list)))))

(def- opening (map |(first (cells/utf8-decode $)) ["“" "‘" "(" "["]))
(def- closing (map |(first (cells/utf8-decode $)) ["”" ")" "]"]))
(def- inner-ok (map |(first (cells/utf8-decode $)) ["'" "’" "-" "/" "&"]))

(def- elisions
  "Words that really do start with an apostrophe."
  ["tis" "twas" "twere" "twill" "em"])

(defn- mark?
  "Is c punctuation, or another mark that can't be a word on its own?
  Not a letter or digit, and from the blocks where punctuation and the
  common signs are (up to U+20FF); other characters (ideographs, emoji,
  symbols a table writes only as an escape) may stand as words."
  [c]
  (not (or (g/letter-cp? c) (<= 48 c 57) (>= c 0x2100))))

(defn- punctuation-cost
  "How unnatural the punctuation in a word is: an opening quote after a
  letter or at the end, a closing one before a letter, other punctuation
  between letters. Where a cell is both a word sign and a mark (⠦ has
  and “), this lets the mark win only where a mark makes sense."
  [w]
  (def cps (cells/utf8-decode w))
  (def n (length cps))
  (var cost 0)
  (for i 0 n
    (def c (in cps i))
    (def before (get cps (dec i)))
    (def after (get cps (inc i)))
    (def letter-before (and before (g/letter-cp? before)))
    (def letter-after (and after (g/letter-cp? after)))
    (cond
      (not (mark? c)) nil
      (index-of c opening)
      (when (or letter-before (nil? after) (index-of after closing)) (+= cost 20))
      (index-of c closing)
      (when (or letter-after (nil? before)) (+= cost 20))
      (index-of c inner-ok) nil
      # . , ; : ! ? start no word
      (and (nil? before) (index-of c (string/bytes ".,;:!?")) letter-after) (+= cost 20)
      (and (= i 0) (index-of c (string/bytes ",;:!?"))) (+= cost 20)
      (and letter-before letter-after (not= c 46)) (+= cost 20)
      # , ; : straight before another mark: I,!
      (and (index-of c (string/bytes ",;:")) after (index-of after (string/bytes ",;:!?.")))
      (+= cost 20)))
  # An apostrophe ending a word is usually after s (dogs'); after anything
  # else (goin') it's rarer than a word sign that looks the same (must'
  # for mustn't), but not so rare that it can't be read.
  (for i 1 n
    (def after (get cps (inc i)))
    (when (and (index-of (in cps i) [39 0x2019])
               (g/letter-cp? (in cps (dec i)))
               (not (index-of (in cps (dec i)) [115 83]))
               (not (and after (g/letter-cp? after))))
      (+= cost 3)))
  # An apostrophe starting a word ('tis) is rare; one standing for a word
  # sign much more likely.
  (when (and (> n 1) (index-of (first cps) [39 0x2019]) (g/letter-cp? (in cps 1))
             (not (index-of (string/ascii-lower
                              (cells/utf8-encode (take-while g/letter-cp? (slice cps 1))))
                            elisions)))
    (+= cost 10))
  # A word of nothing but marks (. ” ") is no word, except dashes.
  (when (and (> n 0)
             (all mark? cps)
             (not (all |(index-of $ [45 0x2014 0x2013 38]) cps)))
    (+= cost 20))
  cost)

(def- model-cache @{})

(def- suffix-starts
  "The beginnings of the endings a known word may take."
  (let [t @{}]
    (each suf suffixes
      (for i 0 (inc (length suf)) (put t (string/slice suf 0 i) true)))
    t))
(def- memo-cache @{})   # lexicon -> spelling costs, up to memo-limit each
(def- forward-caches @{})   # table -> forward translations, up to forward-limit each

(def- forward-limit
  "How many forward translations a table's cache keeps before it starts
  again: each collection walks them all, so fewer than other memos."
  10000)

(defn forget-memos
  "Forget the spelling costs and forward translations worked out so far
  (the letter models, which depend only on a lexicon's words, are
  kept): when a table's settings change, say."
  []
  (table/clear memo-cache)
  (table/clear forward-caches))

(defn- letter-model
  "Counts of each letter after each two letters (with ^ and $ for the
  ends) in the lexicon's words: what English spelling looks like, for
  scoring words the lexicon lacks."
  [lexicon]
  (def lexicon (base-of lexicon))
  (when lexicon (or (model-cache lexicon)
      # A word list in C has the model in C too.
      (when (native/words? lexicon)
        (def m {:native lexicon
                :prefixes (fn [w] (native/prefix? lexicon w))
                :suffix-starts suffix-starts})
        (put model-cache lexicon m)
        m)
      (let [tri @{} bi @{}]
        # Counts keyed by the bytes as one number: no strings to make.
        (eachk w lexicon
          (when (string? w)
            (def p (string "^^" w "$"))
            (for i 0 (- (length p) 2)
              (def k2 (+ (* 256 (in p i)) (in p (+ i 1))))
              (def k3 (+ (* 256 k2) (in p (+ i 2))))
              (put tri k3 (inc (get tri k3 0)))
              (put bi k2 (inc (get bi k2 0))))))
        # Is w the start of some word? Binary search in the sorted words.
        (def sorted (sort (filter string? (keys lexicon))))
        (defn prefixes [w]
          (var lo 0) (var hi (length sorted))
          (while (< lo hi)
            (def mid (div (+ lo hi) 2))
            (if (< (in sorted mid) w) (set lo (inc mid)) (set hi mid)))
          (and (< lo (length sorted)) (string/has-prefix? w (in sorted lo))))
        (def m {:tri tri :bi bi :prefixes prefixes :suffix-starts suffix-starts})
        (put model-cache lexicon m)
        m))))

(defn- open?
  "Could the letters w still become a word the lexicon knows, or one
  made from such a word (dis+content, love+ab...)?"
  [lexicon model w &opt depth]
  (default depth 1)
  (def prefixes (model :prefixes))
  (or (prefixes w)
      (and (> depth 0)
           (some |(and (string/has-prefix? $ w) (> (length w) (length $))
                       (open? lexicon model (string/slice w (length $)) (dec depth)))
                 prefixes-list))
      (do
        (var ok false)
        (for i 3 (length w)
          (def root (string/slice w 0 i))
          (def rest (string/slice w i))
          (when (and ((model :suffix-starts) rest)
                     (or (has lexicon root) (has lexicon (string root "e"))
                         (and (> i 3) (= (last root) (get root (- i 2)))
                              (not (index-of (last root) (string/bytes "aeiouy")))
                              (has lexicon (string/slice root 0 -2)))
                         (and (string/has-suffix? "i" root) (has lexicon (string (string/slice root 0 -2) "y")))))
            (set ok true) (break)))
        ok)))

(defn- find-last-index [pred xs]
  (var r nil)
  (eachp [i x] xs (when (pred x) (set r i)))
  r)

(defn- word-bits
  "Bits of surprise in the spelling of the letters w (lower case) under
  the letter model, from the word's start; with its end if ended."
  [model w ended]
  (if-let [words (model :native)] (native/bits words w ended) (do
  (def {:tri tri :bi bi} model)
  (def p (string "^^" w (if ended "$" "")))
  (var bits 0)
  (for i 0 (- (length p) 2)
    (def k2 (+ (* 256 (in p i)) (in p (+ i 1))))
    (def k3 (+ (* 256 k2) (in p (+ i 2))))
    (+= bits (- (math/log2 (/ (+ (get tri k3 0) 1) (+ (get bi k2 0) 28))))))
  bits)))

(defn- spelling-cost
  "What print text pr adds to a reading that so far is before, for the
  spelling of the words it makes: nothing while a word is still the
  start of some word in the lexicon, and once it can't be, half a bit
  for each bit of surprise in its letters (under a model of the
  lexicon's spelling). So readings that leave the lexicon pay at once,
  more for odd spellings, and a known word pays only its lexicon cost."
  [lexicon before pr]
  (if (or (nil? lexicon) (nil? (letter-model lexicon))) 0
    (let [model (letter-model lexicon)
          prefixes (model :prefixes)
          # The letters of the current word so far: back from the end of
          # before to anything that isn't a letter, an apostrophe or part
          # of a multibyte character.
          # The word so far with any apostrophes: a word the lexicon has
          # with one (couldn't) is finished, and isn't couldn + t.
          whole (do (var i (dec (length before)))
                  (while (and (>= i 0)
                              (let [b (in before i)]
                                (or (<= 97 (bor b 32) 122) (= b 39))))
                    (-- i))
                  (string/ascii-lower (string/slice before (inc i))))
          w0 (if (and (string/find "'" whole) (has lexicon whole))
               ""
               (do (var i (dec (length before)))
                 (while (and (>= i 0)
                             (let [b (in before i)]
                               (or (<= 97 (bor b 32) 122) (>= b 128))))
                   (-- i))
                 (string/ascii-lower (string/from-bytes ;(filter |(<= 97 (bor $ 32) 122)
                                                                  (string/bytes (string/slice before (inc i))))))))
          # Answers depend on the lexicon (a word source shares its
          # base's model), so they are kept per lexicon.
          memo (let [m (or (memo-cache lexicon) (let [m @{}] (put memo-cache lexicon m) m))]
                 (when (>= (length m) memo-limit) (table/clear m))
                 m)
          key (string w0 "|" pr)
          # A sign for such a word, starting a word (perhaps after a
          # space that joining removed), costs no spelling of its own:
          # only the space before it, which ends the word before.
          pr-word (string/ascii-lower (string/triml pr " "))
          spelt (if (and (string/find "'" pr-word)
                         (or (empty? w0) (not= (length pr-word) (length pr)))
                         (has lexicon pr-word))
                  (string/slice pr 0 (- (length pr) (length pr-word)))
                  pr)]
      (if-let [v (memo key)] v (do
      (var w w0)
      (var bits 0)
      (defn bits-of [w ended] (word-bits model w ended))
      (defn add [c]
        (def w2 (string w c))
        (cond
          (open? lexicon model w2) nil
          # Leaving the lexicon: the whole word so far is charged.
          (or (empty? w) (open? lexicon model w)) (+= bits (bits-of w2 false))
          (+= bits (- (bits-of w2 false) (bits-of w false))))
        (set w w2))
      (defn end []
        (unless (empty? w)
          (cond
            # A word the lexicon knows but its word list lacks (a
            # spellchecker's): its spelling was charged; give it back.
            (and (has lexicon w) (not (open? lexicon model w))) (-= bits (bits-of w false))
            (or (has lexicon w) (known? lexicon w 2)) nil
            (open? lexicon model w) (+= bits (bits-of w true))
            (+= bits (- (bits-of w true) (bits-of w false)))))
        (set w ""))
      # Letters continue a word; a letter beyond ASCII (é) is skipped;
      # anything else ends it, an ideograph or emoji included.
      (each c (cells/utf8-decode (string/ascii-lower spelt))
        (cond
          (<= 97 c 122) (add (string/from-bytes c))
          (and (>= c 128) (g/letter-cp? c)) nil
          (end)))
      (put memo key (/ bits 2))
      (/ bits 2))))))

(defn- letters-cost [lexicon w]
  (cond (nil? lexicon) 0
        (empty? w) 0
        # she“two: each run of letters is a word of its own
        (not (all |(or (<= 97 $ 122) (= $ 39) (= $ 45)) w))
        (+ ;(map |(letters-cost lexicon $)
                 (filter |(not (empty? $)) (peg/match ~(any (+ (<- (some (+ (range "az") (set "'-")))) 1)) w))))
        # A letter on its own is rarely a word (word lists have them all).
        (= 1 (length w)) (if (index-of w ["a" "i" "o"]) 0 3)
        (has lexicon w) (has lexicon w)
        # you'd, didn't, dogs': the word before the apostrophe
        (string/find "'" w)
        (let [i (string/find "'" w)
              base (string/slice w 0 i)
              tail (string/slice w (inc i))]
          (cond
            (and (= tail "t") (string/has-suffix? "n" base))
            (min (letters-cost lexicon base) (letters-cost lexicon (string/slice base 0 -2)))
            (index-of tail ["" "s" "d" "ll" "ve" "re" "m"]) (letters-cost lexicon base)
            8))
        # red-headed: as its hardest part
        (string/find "-" w) (max 0 ;(map |(letters-cost lexicon $) (string/split "-" w)))
        (known? lexicon w 2) 3
        8))

(defn- word-cost
  "What a word adds to a reading's cost: nothing when the lexicon knows
  it, a little when it knows its stem, a lot when it doesn't, so that a
  reading of real words wins over one that only translates back the same
  (one of, not onemm; lovable, not loveble)."
  [lexicon w0]
  (def w (string/replace-all "’" "'" (string/ascii-lower (string/trim w0 "\"'.,;:!?()[]{}“”‘’-_"))))
  (+ (punctuation-cost w0) (letters-cost lexicon w)))

(defn- words-of [s] (filter |(not (empty? $)) (string/split " " s)))

(defn- letter-at? [s from-end]
  (def cps (cells/utf8-decode s))
  (def c (if from-end (last cps) (first cps)))
  (and c (g/letter-cp? c)))

(defn- joiner? [pr] (or (string/has-prefix? " " pr) (string/has-suffix? " " pr)))

(defn- forward-in
  "Print s translated as it stands in a line: with the spaces the
  chunk's blanks stand for around it (before, after), since a sign may
  depend on them, and their blanks then taken off again. plain: byte
  offsets in s of letters written as letters, kept from contracting."
  [t s before after &opt plain]
  (def lead (if before 1 0))
  # A byte offset's code point index: the bytes before it that start a
  # character.
  (defn cp-at [off] (+ lead (count |(not= (band $ 0xC0) 0x80) (string/slice s 0 off))))
  (def modes (when (and plain (not (empty? plain)))
               [{:uncontracted (map |(let [c (cp-at $)] [c (inc c)]) plain)}]))
  (let [o ((tr/run t :forward (string (if before " " "") s (if after " " "")) nil modes) :output)
        o (if (and before (string/has-prefix? "⠀" o)) (string/slice o (length "⠀")) o)]
    (if (and after (string/has-suffix? "⠀" o)) (string/slice o 0 (- (length o) (length "⠀"))) o)))

(def- *chunk-budget*
  "Dynamic binding: a table @{:left n}, the work left for the chunk being
  read, shared by every reading tried for it (as typed, lenient, and its
  variants). A search step costs 1, a full check of a reading
  check-weight. Braille no reading fits would otherwise be searched to
  the end, every way, again and again: a dozen cells that make no word
  took over a minute."
  :braille/chunk-budget)

(def- check-weight
  "What one full check of a reading costs in the budget, in search
  steps: it translates the whole chunk forward, about ten steps' time."
  10)

(def- chunk-budget
  "The work one chunk of braille may take before it is left unread:
  search steps, plus check-weight for each reading checked in full.
  In test/corpus-prose.txt the costliest English word takes about
  10,500, and a line of code (⠁⠙⠙⠎⠖⠰⠎⠏⠉⣖⠰⠍⠲) 19,891."
  20000)

(defn- read-chunk
  "The cheapest reading of one chunk of braille (a string, no blanks)
  whose forward translation gives it back, or nil. Returns
  @{:text :cost :tried :expansions}.

  Each finished word is checked on its own as soon as it ends: unless it
  touches a sign that joins words, its braille alone must be the cells it
  took. That keeps the search small.

  :lenient also takes braille that spells out what the code would
  contract: a writer may always decline a contraction, in a word or part
  of one (⠏⠇⠑⠁⠎⠑ please, where G3M writes ⠏⠇⠂⠵). A reading passes if
  its braille is the cells with the letters read one by one written
  without contractions."
  [t chunk &named lexicon limit space-before space-after lenient]
  (def cs (cells/utf8-decode chunk))
  (def n (length cs))
  (def limit (or limit 20000))
  # forward-in, remembered for the table across chunks: a third of the
  # translations that check readings come round again in other words
  # (G3M's spaced ! and . are why the blanks around a word matter).
  (def fwd-cache (or (forward-caches t) (let [c @{}] (put forward-caches t c) c)))
  (when (>= (length fwd-cache) forward-limit) (table/clear fwd-cache))
  (defn forward [s &opt before after plain]
    (def plain (if (or (nil? plain) (empty? plain)) nil (tuple ;plain)))
    (def key [s before after plain])
    (or (fwd-cache key)
        (let [o (forward-in t s before after plain)]
          (put fwd-cache key o) o)))
  (defn word-ok? [word from to &opt plain]
    (def before (and space-before (= from 0)))
    (def after (and space-after (= to n)))
    (def want (cells/utf8-encode (slice cs from to)))
    (or (= (forward word before after) want)
        (and plain (not (empty? plain)) (= (forward word before after plain) want))))
  # Letters read one by one, from wpstart on, as offsets in the word.
  (defn plain-in [plain wpstart]
    (seq [o :in plain :when (>= o wpstart)] (- o wpstart)))
  # A piece that is one letter, written as a letter.
  (defn letter-piece? [pr]
    (def ps (cells/utf8-decode pr))
    (and (= 1 (length ps)) (g/letter-cp? (in ps 0))))
  (def buckets @{})
  (var low 0)
  (defn push [state]
    (def c (math/floor (in state 0)))
    (when (< c low) (set low c))
    (array/push (or (buckets c) (do (def a @[]) (put buckets c a) a)) state))
  (defn pop []
    (var r nil)
    (while (and (nil? r) (not (empty? buckets)))
      (if-let [b (buckets low)]
        (if (empty? b) (do (put buckets low nil) (++ low)) (set r (array/pop b)))
        (++ low)))
    r)
  # state: [cost pos print prev-piece final word-start word-print-start
  #         word-joined plain], plain (lenient only) the byte offsets in
  #         print of letters read one by one
  (push [0 0 "" nil false 0 0 false []])
  (def seen @{})
  (var tried 0)
  (var found nil)
  (var expansions 0)
  # The chunk's budget, shared by every attempt at it (read-plain).
  (def budget (dyn *chunk-budget*))
  (while (and (nil? found) (< expansions limit)
              (or (nil? budget) (> (budget :left) 0)))
    (def state (pop))
    (unless state (break))
    (def [cost pos print prev final wstart wpstart wjoined plain] state)
    (++ expansions)
    (when budget (put budget :left (- (budget :left) 1)))
    (cond
      final
      (do (++ tried)
        (when budget (put budget :left (- (budget :left) check-weight)))
        (when (or (= (forward print space-before space-after) chunk)
                  (and lenient (not (empty? plain))
                       (= (forward print space-before space-after plain) chunk)))
          (set found @{:text print :cost cost})))
      (= pos n)
      (let [w (string/slice print wpstart)]
        (when (or wjoined (word-ok? w wstart n (plain-in plain wpstart)))
          (push [(+ cost (word-cost lexicon w) (spelling-cost lexicon print " "))
                 n print prev true wstart wpstart wjoined plain])))
      # The same print at the same place is the same state, unless the
      # piece before it constrains what may follow differently (or,
      # lenient, the letters spelled out differ).
      (unless (seen [pos print (and prev (prev :ends)) wjoined plain])
        (put seen [pos print (and prev (prev :ends)) wjoined plain] true)
        (each [k pr0 p] (lookup t cs pos)
          (def pr (if (and (string/has-suffix? " " print) (string/has-prefix? " " pr0))
                    (string/slice pr0 1) pr0))
          # Every word boundary a reading adds costs something, so that
          # fewer words win (she; rather than she be).
          (def base0 (+ cost 1 (* 2 (length (string/find-all " " (string/trim pr))))
                        (if (string/has-prefix? " " pr) 2 0)
                        (if (and (string/has-suffix? " " pr) (not= pr " ")) 1 0)))
          (def base (+ base0 (spelling-cost lexicon print pr)))
          (def joined (or (empty? print) (string/has-suffix? " " print) (string/has-prefix? " " pr)))
          (def needs-space (and (not joined)
                                (or (and prev (= (prev :ends) :boundary) (letter-at? pr false))
                                    (and (= (p :starts) :boundary) (letter-at? print true)))))
          # A space with no blank for it: only where the table says one
          # can vanish between these two pieces (:search-space-ok);
          # without that, never.
          (def may-space (and (not joined)
                              (not= (p :starts) :word)
                              (not (and prev (= (prev :ends) :word)))
                              (if-let [ok (t :search-space-ok)] (ok prev p) false)))
          (def np (string print pr))
          # Where the current word starts, after this piece.
          (def [ws wps wj]
            (if (string/find " " pr)
              (let [i (last (string/find-all " " np))] [(+ pos k) (inc i) true])
              [wstart wpstart (or wjoined (joiner? pr0))]))
          # A space in the piece closes the word before it: cost it too.
          (def closed
            (when-let [i (string/find " " pr)]
              (string/slice np wpstart (+ (length print) i))))
          (def spelled (and lenient (letter-piece? pr)))
          (unless needs-space
            (push [(+ base (if closed (word-cost lexicon closed) 0)) (+ pos k) np p false ws wps wj
                   (if spelled [;plain (length print)] plain)]))
          (when may-space
            # A space here ends the word so far: check it alone, unless
            # the table says which spaces vanish: then the space is there
            # only because the two words join, and each one's braille
            # depends on the other.
            (def w (string/slice print wpstart))
            (def joining (truthy? (t :search-space-ok)))
            (when (or wjoined joining (word-ok? w wstart pos (plain-in plain wpstart)))
              (def sp (string print " " pr))
              # The word now open: after the last space in the piece, if
              # it has one (the joins the next word), else the piece.
              (def [ws2 wps2] (if (string/find " " pr)
                                [(+ pos k) (inc (last (string/find-all " " sp)))]
                                [pos (+ (length print) 1)]))
              # A word the piece closes (an internal space) is costed too.
              (def closed2 (when-let [i (string/find " " pr)] (string/slice pr 0 i)))
              # A space that joining removes is the code's normal way,
              # so it costs less than one inserted anywhere.
              (push [(+ base0 (if joining 1.5 2) (word-cost lexicon w) (if closed2 (word-cost lexicon closed2) 0)
                        (spelling-cost lexicon print (string " " pr)))
                     (+ pos k) sp p false ws2 wps2
                     (or joining (joiner? pr0) (truthy? (string/find " " pr)))
                     (if spelled [;plain (inc (length print))] plain)])))))))
  (when found (put found :tried tried) (put found :expansions expansions))
  found)

# ------------------------------------------------------------------
# Word index: the braille of every word in a word list, read back by
# lookup instead of search. Built once (build-word-index) and kept by
# the caller; a chunk is looked up whole, then with up to three cells of
# punctuation taken off either end, and a reading is used only if it
# translates back to the chunk where it stands.

(defn build-word-index
  "braille -> word for the words of a lexicon (word -> cost), each as
  table t writes it on its own; where two words share their braille the
  commoner keeps it. progress, if given, is called with the count done
  every thousand words."
  [t lexicon &opt progress]
  (def idx @{})
  (def costs @{})
  (var done 0)
  (eachp [w c] lexicon
    (when (and (string? w) (not (empty? w)))
      (def br ((tr/run t :forward w) :output))
      (unless (or (empty? br) (string/find "⠀" br))
        (when (or (nil? (costs br)) (< c (costs br)))
          (put idx br w) (put costs br c)))
      (++ done)
      (when (and progress (zero? (% done 1000))) (progress done))))
  idx)

(defn- index-word
  "The word for cells cs in the index: as they are, or with the
  capital dot off and the word's first letter made a capital."
  [t index cs]
  (or (index (cells/utf8-encode cs))
      (when-let [k (capital-at t cs)
                 w (index (cells/utf8-encode
                            (seq [[j u] :pairs cs]
                              (if (= j k) (cells/cell->cp (band (cells/unit->cell u) (bnot (t :search-caps-dot)))) u))))]
        (def ps (cells/utf8-decode w))
        (when-let [j (find-index g/letter-cp? ps)]
          (cells/utf8-encode (seq [[i c] :pairs ps] (if (= i j) (g/upper-cp c) c)))))))

(defn- edge-readings
  "The punctuation the cells cs could be, from the sign index: what a
  word may have taken off either end. Only readings without letters,
  or a word would be read as part of another (such as: sch-ose)."
  [t cs]
  (distinct (seq [p :in (get (pieces t) (cells/utf8-encode cs) [])
                  :let [pr (p :print)]
                  :unless (find g/letter-cp? (cells/utf8-decode pr))]
              pr)))

(defn- read-indexed
  "A chunk read with the word index, or nil: the whole chunk, or a word
  inside it with up to three cells on either side read as punctuation.
  Other than the whole chunk as the index has it, a reading is used
  only if it translates back to the chunk where it stands."
  [t index chunk before after]
  (def cs (cells/utf8-decode chunk))
  (def n (length cs))
  # The whole chunk, as the index has it: the table wrote just this for
  # the word standing alone, as it stands here, between blanks.
  (var found (index chunk))
  # Least taken off first.
  (loop [cut :range [0 (inc (min 6 (dec n)))] :until found
         i :range [0 (inc (min 3 cut))] :until found
         :let [j (- n (- cut i))]
         :when (and (<= (- cut i) 3) (< i j))]
    (when-let [w (index-word t index (slice cs i j))]
      (loop [pre :in (if (zero? i) [""] (edge-readings t (slice cs 0 i))) :until found
             post :in (if (= j n) [""] (edge-readings t (slice cs j n))) :until found]
        (def text (string pre w post))
        (when (= (forward-in t text before after) chunk)
          (set found text)))))
  found)

(def- spelled-margin
  "How much cheaper a reading with contractions declined must be to
  replace the code's own reading."
  4)

(def- letter-cells-cache @{})

(defn- letter-cells
  "The code points of table t's cells for the letters a to z and A to Z,
  each as the table writes it between two a's with no contractions,
  where it is one cell: a set."
  [t]
  (or (letter-cells-cache t)
      (let [m @{}]
        (each c (string/bytes "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ")
          (def o (cells/utf8-decode (forward-in t (string "a" (string/from-bytes c) "a") false false [0 1 2])))
          (when (= 3 (length o)) (put m (in o 1) true)))
        (put letter-cells-cache t m)
        m)))

(defn- signed-variants
  "Chunk ch with each sign the table's :search-starting-optional lists
  put in where a run of letters starts (at the chunk's start, or after a
  cell that isn't a letter) and none is already: a letter sign the
  writer left out (⠎⠺ for sw, which the table writes ⠰⠎⠺)."
  [t ch]
  (def letters (letter-cells t))
  (seq [o :in (get t :search-starting-optional [])
        :let [cs (cells/utf8-decode ch)
              oc (cells/utf8-decode o)
              starts (seq [i :range [0 (length cs)]
                           :when (and (letters (in cs i))
                                      (or (= i 0) (not (letters (in cs (dec i)))))
                                      (not (deep= (tuple/slice cs (max 0 (- i (length oc))) i) (tuple ;oc))))]
                       i)]
        :when (not (empty? starts))]
    (cells/utf8-encode (mapcat (fn [i] (if (index-of i starts) [;oc (in cs i)] [(in cs i)]))
                               (range (length cs))))))

(defn- best-reading
  "The code's own reading of a chunk, unless it is poor (a word nobody
  knows) and reading some contractions as declined is clearly better:
  ⠁⠝⠙ is and spelled out, though G3M could write aneed so. With no
  reading of its own, the one with contractions declined."
  [t ch lexicon limit before after]
  (defn read [lenient]
    (read-chunk t ch :lexicon lexicon :limit limit :space-before before
                :space-after after :lenient lenient))
  (def strict (read false))
  (def r
    (cond
      (nil? strict) (read true)
      (<= (strict :cost) spelled-margin) strict
      (let [spelled (read true)]
        (if (and spelled (< (+ (spelled :cost) spelled-margin) (strict :cost)))
          spelled
          strict))))
  # Letters typed without the letter sign they need, read as signs and
  # making nonsense (⠓⠞⠍⠇ as htmal): if the same cells with the sign put
  # in read as known words (html), that reading. Only where every cell is
  # a letter.
  (defn words? [text]
    (and lexicon (not (empty? text))
         (all |(has lexicon (string/ascii-lower $))
              (peg/match ~(any (+ (<- (some (+ (range "az") (range "AZ") "'"))) 1)) text))))
  (def letters (letter-cells t))
  (or (when (and r lexicon
                 (all |(letters $) (cells/utf8-decode ch))
                 (not (words? (r :text))))
        (some (fn [v]
                (when-let [x (read-chunk t v :lexicon lexicon :limit limit
                                         :space-before before :space-after after)]
                  (when (words? (x :text)) x)))
              (signed-variants t ch)))
      r))

(defn- written-form
  "A chunk with all the table's :search-inside pairs applied where they
  have cells on both sides: the braille as the table would write it."
  [t ch]
  (var out ch)
  (each [typed written] (get t :search-inside [])
    (def n (length typed))
    (def hits (filter |(and (> $ 0) (< (+ $ n) (length out))) (string/find-all typed out)))
    (each i (reverse hits)
      (set out (string (string/slice out 0 i) written (string/slice out (+ i n))))))
  out)

(defn- inside-variants
  "A chunk with each of the table's :search-inside pairs [typed written]
  applied where typed has cells on both sides: braille a writer may
  type for what the table writes there (G3M's slash ⣌ for ⠐⠂ between
  letters). One variant for each pair that applies, and last, where
  more than one does, the chunk with all of them applied."
  [t ch]
  (defn apply-pair [s [typed written]]
    (def n (length typed))
    (def hits (filter |(and (> $ 0) (< (+ $ n) (length s))) (string/find-all typed s)))
    (unless (empty? hits)
      (var out s)
      (each i (reverse hits)
        (set out (string (string/slice out 0 i) written (string/slice out (+ i n)))))
      out))
  (def pairs (get t :search-inside []))
  (def singles (keep |(apply-pair ch $) pairs))
  # A sign the table's :search-starting-optional lists, typed where a
  # run of letters starts (at the chunk's start, or after a cell that
  # isn't a letter) though the table wouldn't write it there (G3M's
  # letter sign before ne, which needs none): the chunk without it.
  (def letters (letter-cells t))
  (def bare
    (seq [o :in (get t :search-starting-optional [])
          :let [cs (cells/utf8-decode ch)
                oc (cells/utf8-decode o)
                n (length oc)
                at (seq [i :range [0 (- (length cs) n)]
                         :when (and (deep= (tuple/slice cs i (+ i n)) (tuple ;oc))
                                    (letters (get cs (+ i n)))
                                    (or (= i 0) (not (letters (get cs (dec i))))))]
                     i)]
          :when (not (empty? at))]
      (cells/utf8-encode (seq [[i c] :pairs cs
                               :unless (some |(<= $ i (+ $ n -1)) at)]
                           c))))
  # And the other way: such a sign left out where a run of letters starts.
  (def signed (signed-variants t ch))
  (array/concat
    (if (> (length singles) 1)
      @[;singles (reduce (fn [s p] (or (apply-pair s p) s)) ch pairs)]
      (array ;singles))
    bare
    signed))

(def- escaped-cells-cache @{})

(defn- escaped-letter-cells
  "The letter cells, with those the table writes after `esc` inside a
  word (G3M's q in aqa, ⠁⠠⠟⠁)."
  [t esc]
  (or (escaped-cells-cache t)
      (let [m (table/clone (letter-cells t))
            [e] (cells/utf8-decode esc)]
        (each c (string/bytes "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ")
          (def o (cells/utf8-decode (forward-in t (string "a" (string/from-bytes c) "a") false false [0 1 2])))
          (when (and (= 4 (length o)) (= e (in o 1))) (put m (in o 2) true)))
        (put escaped-cells-cache t m)
        m)))

(defn- escape-variants
  "Readings to try for a chunk with the table's :search-escape [escape
  letter-sign] where a run of letters starts (G3M's ⠠ for a literal j,
  q, z or x, §6.1), written where the table wouldn't put it: [chunk
  check] pairs, check nil or a test the reading's text must pass.
  Standing alone, the escape needs the letter sign as well (⠠⠟ as ⠰⠠⠟,
  q) or is used for it (⠠⠭ as ⠰⠭, x); before more letters it may be
  needless (⠠⠚⠁⠵⠵, jazz), and is dropped if the letter then still reads
  as itself: the text without it gives the cells without it."
  [t ch before after]
  (when-let [[esc sign] (t :search-escape)]
    (def letters (escaped-letter-cells t esc))
    (def cs (cells/utf8-decode ch))
    (def [e] (cells/utf8-decode esc))
    (def [l] (cells/utf8-decode sign))
    (def at (seq [i :range [0 (dec (length cs))]
                  :when (and (= e (in cs i)) (letters (in cs (inc i)))
                             (or (= i 0) (and (not= l (in cs (dec i))) (not (letters (in cs (dec i)))))))]
              i))
    (unless (empty? at)
      (defn replaced [f] (cells/utf8-encode (mapcat (fn [i] (if (index-of i at) (f) [(in cs i)])) (range (length cs)))))
      # Standing alone: the escaped letter has no letter after it.
      (def alone (all |(not (letters (get cs (+ $ 2)))) at))
      (def out (if alone @[[(replaced (fn [] [l e])) nil] [(replaced (fn [] [l])) nil]] @[]))
      (when (and (not alone) (= 1 (length at)))
        (def i (first at))
        (def bare (replaced (fn [] [])))
        # The cells and text with the escaped letter taken out.
        (def rest (cells/utf8-encode (seq [[k c] :pairs cs :unless (or (= k i) (= k (inc i)))] c)))
        (array/push out
          [bare
           (fn [text]
             (when-let [k (peg/match ~(* (any (if-not (+ (range "az") (range "AZ")) 1)) ($)) text)]
               (def k (first k))
               (= rest (forward-in t (string (string/slice text 0 k) (string/slice text (inc k)))
                                   before after))))]))
      out)))

(defn- read-plain [t braille lexicon limit &opt index memo]
  # Chunks at blanks; those that can't be read, even as spelling out
  # what the code contracts, are left as braille.
  (def out @[])
  (var unread 0)
  (def chs (string/split "⠀" braille))
  (eachp [i ch] chs
    (if (empty? ch)
      (array/push out "")
      (let [before (> i 0)
            after (< i (dec (length chs)))]
        # memo: chunk readings already made, kept by the caller. A
        # reading depends only on the chunk, the blanks around it and
        # the limit, so failures are remembered too.
        (def key [ch before after limit])
        (defn read-one [ch]
          (or (when-let [x (and index (read-indexed t index ch before after))] {:text x})
              (best-reading t ch lexicon limit before after)))
        (def r (if-let [m (and memo (memo key))]
                 (m :reading)
                 (with-dyns [*chunk-budget* @{:left chunk-budget}]
                   (let [escaped (or (escape-variants t ch before after) [])
                         read-escaped
                         (fn [checked]
                           (some (fn [[v check]]
                                   (when (= checked (truthy? check))
                                     (when-let [x (read-one v)]
                                       (when (or (nil? check) (check (x :text))) x))))
                                 escaped))
                         # A needless escape first: its check makes sure it
                         # was, and the chunk as typed fails only slowly.
                         r (or (read-escaped true)
                               (read-one ch)
                               (some read-one (inside-variants t ch))
                               (read-escaped false))]
                     (when memo (put memo key {:reading (when r {:text (r :text)})}))
                     r))))
        (if r
          (array/push out (r :text))
          (do (++ unread) (array/push out ch))))))
  [(string/join out " ") unread])

(defn- spans
  "Braille cut into [braille span] parts by the table's :search-spans,
  each {:open :close :print (fn [text] ...)}: what lies between open and
  close is read on its own and then given to :print (a capital phrase is
  read as lower case and then put in capitals)."
  [t braille]
  (def defs (filter |(not ($ :literal)) (get t :search-spans [])))
  (def parts @[])
  (var rest braille)
  (while (not (empty? rest))
    (def hits (seq [d :in defs :let [i (string/find (d :open) rest)] :when i] [i d]))
    (if (empty? hits)
      (do (array/push parts [rest nil]) (set rest ""))
      (let [[i d] (first (sort hits (fn [a b] (< (first a) (first b)))))
            from (+ i (length (d :open)))
            j (string/find (d :close) rest from)]
        (if (nil? j)
          (do (array/push parts [rest nil]) (set rest ""))
          (do (when (> i 0) (array/push parts [(string/slice rest 0 i) nil]))
            (array/push parts [(string/slice rest from j) d])
            (set rest (string/slice rest (+ j (length (d :close))))))))))
  parts)

(defn- respell-span
  "A span's content as its table would have written it but for the
  span: the span's :respell is [written read-as] pairs, each written
  braille standing for read-as at the span's end or (the last of
  written's cells being the one that matters) before it. G3M spells IA
  out in a capital phrase where ⠄ or the close follows: ⠊⠁ at the end
  and ⠊⠁⠄ anywhere read as ⠠ and ⠠⠄."
  [b d]
  (var out b)
  (each [w r] (get d :respell [])
    (if (string/has-suffix? "$" w)
      (let [w (string/slice w 0 -2)]
        (when (string/has-suffix? w out)
          (set out (string (string/slice out 0 (- (length out) (length w))) r))))
      (set out (string/replace-all w r out))))
  out)

(defn- glue
  "Parts with the punctuation that touches a span read with it, where it
  can't be taken for a word of its own: “THE BIG CAT,” is read as one
  span. Each part is [braille def before after]: before and after are
  the glued braille on either side of the span's own."
  [parts]
  (def out @[])
  (each [b d] parts
    (if d
      (let [prev (last out)
            k (when (and prev (nil? (prev 1)) (not (string/has-suffix? "⠀" (prev 0))))
                (if-let [j (last (string/find-all "⠀" (prev 0)))] (+ j (length "⠀")) 0))
            before (if k (string/slice (prev 0) k) "")]
        (when k
          (if (= k 0) (array/pop out)
            (put out (dec (length out)) [(string/slice (prev 0) 0 k) nil "" ""])))
        (array/push out [b d before ""]))
      (let [prev (last out)]
        (if (and prev (prev 1) (not (string/has-prefix? "⠀" b)))
          (let [k (or (string/find "⠀" b) (length b))]
            (put out (dec (length out)) [(prev 0) (prev 1) (prev 2) (string/slice b 0 k)])
            (when (< k (length b)) (array/push out [(string/slice b k) nil "" ""])))
          (array/push out [b nil "" ""])))))
  out)

(defn- read-spans [t braille lexicon limit index memo loose-blanks]
  (def parts (spans t braille))
  (defn plain []
    (let [[text unread] (read-plain t braille lexicon limit index memo)]
      @{:text text :unread unread}))
  (defn read-parts [parts]
    (var unread 0)
    (def text (string ;(seq [[b d before after] :in parts]
                         (def [x u] (read-plain t (string (or before "") (if d (respell-span b d) b) (or after ""))
                                                lexicon limit index memo))
                         (+= unread u)
                         (if d ((d :print) x) x))))
    # Trust the spans only if the whole reading gives the braille back
    # (but for blanks, with :loose-blanks: emphasis taken out of the
    # braille may have kept words from joining).
    (def no-blanks |(string/replace-all "⠀" "" $))
    (def out ((tr/run t :forward text) :output))
    # The braille as typed, or with each chunk's :search-inside cells as
    # the table writes them
    (def written (string/join (map |(or (written-form t $) $) (string/split "⠀" braille)) "⠀"))
    (when (some (fn [br] (if loose-blanks
                           (= (no-blanks out) (no-blanks br))
                           (= out br)))
                [braille written])
      @{:text text :unread unread}))
  (if (and (= 1 (length parts)) (nil? (get-in parts [0 1])))
    (plain)
    (or (read-parts parts)
        (let [g (glue parts)]
          (when (some (fn [[_ d before after]] (and d (not (empty? (string before after))))) g)
            (read-parts g)))
        (plain))))

(defn- literal-span
  "The first span of quoted braille in `braille`, by the table's
  :search-spans entry with :literal true: [start end inner]."
  [t braille]
  (when-let [d (find |($ :literal) (get t :search-spans []))
             i (string/find (d :open) braille)
             j (string/find (d :close) braille (+ i (length (d :open))))]
    [i (+ j (length (d :close))) (string/slice braille (+ i (length (d :open))) j) d]))

(defn- read-literals
  "Braille with spans quoted verbatim (:literal in :search-spans, ⣿⠁⠃⣿
  in G3M): each span stands in the reading as a symbol that isn't
  otherwise in the braille (from the entry's :stand-ins), so what's
  around it reads as it would beside any symbol; the span's cells are
  then put in the symbol's place."
  [t braille read]
  (def lits @[])
  (var rest braille)
  (def parts @[])
  (var hit (literal-span t rest))
  (while hit
    (def [i j inner d] hit)
    (array/push parts (string/slice rest 0 i) d)
    (array/push lits inner)
    (set rest (string/slice rest j))
    (set hit (literal-span t rest)))
  (array/push parts rest)
  (def d (find |($ :literal) (get t :search-spans [])))
  (def around (string ;(filter string? parts)))
  (def stand-in
    (find (fn [[c br]] (and (not (empty? br)) (nil? (string/find br around))
                            (not (string/find c (string ;lits)))))
          (map (fn [c] [c ((tr/run t :forward c) :output)])
               (get d :stand-ins ["#" "|" "@" "~" "^" "\\"]))))
  (when stand-in
    (def [c br] stand-in)
    (def r (read (string ;(map |(if (string? $) $ br) parts))))
    (def parts (string/split c (r :text)))
    (when (= (length parts) (inc (length lits)))
      (put r :text (string ;(seq [k :range [0 (length parts)]]
                              (string (in parts k) (get lits k "")))))
      r)))

(defn back-translate
  "Back-translate braille with table t by search. Chunks that can't be
  read are left as braille. Options: :lexicon, a table of known words
  (lower case) to prefer; :limit, search steps per chunk; :index, a
  word index (build-word-index) to read known words by lookup; :memo, a
  table the caller keeps, where chunk readings are remembered;
  :loose-blanks, check readings of spans ignoring blank cells."
  [t braille &named lexicon limit index memo loose-blanks]
  (if-let [r (and (literal-span t braille)
                  (read-literals t braille
                                 |(back-translate t $ :lexicon lexicon :limit limit :index index
                                                  :memo memo :loose-blanks loose-blanks)))]
    r
    (read-spans t braille lexicon limit index memo loose-blanks)))
