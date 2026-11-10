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

(import ../braille :as b)
(import ../braille/grammar :as g)
(import ../braille/segments :as sg)
(import ../braille/modules/joining)
(import ../braille/words)
(import ./g3m/signs :as signs)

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
   :space ~(set " \t\n\r\u00A0")})

# ------------------------------------------------------------------
# Signs as rules

(defn- plain-dots
  "Dots for the letters of s (the letter sign and the escape write
  groups out this way)."
  [s]
  (string/join (map |(or (letters (string/from-bytes $)) (symbols (string/from-bytes $)) "0") s) "-"))

(defn- alone?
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
  heart ⠓⠂⠗⠞)? This is the older grade 2 form, which some readers
  prefer. true (the default): yes; false: EAR is always ⠑⠜, as in
  modern grade 2 (heart ⠓⠑⠜⠞). Either way it is ⠑⠜ starting a
  syllable (earn, unearned) and in a weak one (linear, nuclear). Set
  it with (b/set-table-setting path "ear-as-ea" false), or the
  command's -s ear-as-ea=false.``
  true)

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
  (def r (merge sn {:tags [:sign ;(get sn :tags [])] :sign sn :print (sn :here)}))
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

(defn- letsign-ok?
  "Alone, not after a digit, and not joined by an apostrophe to a word
  before it, nor (a single letter) to one after it: you'd, y'all, but
  Mr's and bb's take the letter sign."
  [m &opt group]
  (def cps (get-in m [:ctx :cps]))
  (def before (get cps (dec (m :start))))
  (and (alone? m)
       (or group
           (not (and (= (get cps (m :end)) 39) (g/letter-cp? (get cps (inc (m :end)) 32)))))
       (not (and (= before 39) (g/letter-cp? (get cps (- (m :start) 2) 32))))
       (not (and before (<= 48 before 57)))))

(def quote-rules
  "’ between letters is the apostrophe (the fold reads it as '); anywhere
  else it is the closing single quote ⣠ (§2)."
  [{:here "'" :to "678" :tags [:symbol] :priority 1
    :when (fn [m]
            (def ctx (m :ctx))
            (def cps (ctx :cps))
            (and (= (get-in ctx [:orig-cps (m :start)]) 0x2019)
                 (not (and (g/letter-cp? (get cps (dec (m :start)) 32))
                           (g/letter-cp? (get cps (m :end) 32))))))}])

(defn- consonant-cluster?
  "Two or more letters and no vowel (y counts as one): Mr, gh, bg, hmm.
  Standing alone it would read as a contraction, so it takes the letter
  sign and is written out (§6.1e)."
  [w]
  (and (> (length w) 1)
       (all |(index-of $ (string/bytes "bcdfghjklmnpqrstvwxz")) w)))

(def letsign-rules
  [{:here :letter
    :when (fn [m] (and (letsign-ok? m) (not (index-of (m :match-folded) ["a" "i" "o"]))))
    # q keeps its dot-6 escape (§6.1) after the letter sign
    :to (fn [m] (string "56-" (if (= (m :match-folded) "q") "6-12345" (letters (m :match-folded)))))
    :tags [:letter :letsign]}
   {:here ~(some :letter)
    :when (fn [m] (and (or (contraction-set (m :match-folded))
                           (consonant-cluster? (m :match-folded)))
                       (letsign-ok? m (> (length (m :match-folded)) 1))))
    :to (fn [m] (string "56-" (plain-dots (m :match-folded))))
    :tags [:letters :letsign]}])

# ------------------------------------------------------------------
# Capitals (§1.2): dot 7 on the first cell of each capital's sign. A
# capital starts a new sign. A word all in capitals has dot 7 on every
# letter and isn't contracted (capsnocont); a run of two or more such
# words is a capital phrase instead, ⠠⠠ ... ⠠⠄, written as lower case.

(defn- upper? [c] (and c (g/letter-cp? c) (g/upper-cp? c)))

(defn- words
  "Words of the text: [start end] of each run of letters, with
  apostrophes between letters."
  [cps]
  (def out @[])
  (var i 0)
  (def n (length cps))
  (while (< i n)
    (if (g/letter-cp? (in cps i))
      (do (def s i)
        (while (and (< i n) (or (g/letter-cp? (in cps i))
                                (and (index-of (in cps i) [39 0x2019])
                                     (g/letter-cp? (get cps (inc i) 32))
                                     (> i s))))
          (++ i))
        (array/push out [s i]))
      (++ i)))
  out)

(defn- caps-phrases
  "[start end] of each capital phrase: two or more words of two or more
  letters, all in capitals, with nothing between them but spaces,
  punctuation and one-letter capital words (A, I). A one-letter word at
  either end stays outside (I THINK is I and a capital word). Worked out
  once for each text."
  [ctx]
  (or (ctx :g3m/phrases)
      (let [cps (ctx :orig-cps)
            out @[]
            ws (words cps)
            caps? (fn [[s e]] (all |(or (not (g/letter-cp? $)) (upper? $)) (slice cps s e)))
            long? (fn [[s e]] (> (count g/letter-cp? (slice cps s e)) 1))
            # Nothing but spaces and punctuation between two words.
            gap-ok? (fn [e s] (all |(not (or (g/letter-cp? $) (<= 48 $ 57))) (slice cps e s)))]
        (var k 0)
        (while (< k (length ws))
          (if (and (caps? (in ws k)) (long? (in ws k)))
            (do
              # Extend over capital words; end on the last long one.
              (var j k) (var last-long k)
              (while (and (< (inc j) (length ws)) (caps? (in ws (inc j)))
                          (gap-ok? (get-in ws [j 1]) (get-in ws [(inc j) 0])))
                (++ j)
                (when (long? (in ws j)) (set last-long j)))
              (when (> (count long? (slice ws k (inc last-long))) 1)
                (array/push out [(get-in ws [k 0]) (get-in ws [last-long 1])]))
              (set k (inc last-long)))
            (++ k)))
        (put ctx :g3m/phrases out)
        out)))

(defn- in-phrase-map
  "For each code point, is it in a capital phrase? Worked out once for
  each text."
  [ctx]
  (or (ctx :g3m/in-phrase)
      (let [n (length (ctx :orig-cps)) a (array/new-filled n false)]
        (each [s e] (caps-phrases ctx) (for i s (min e n) (put a i true)))
        (put ctx :g3m/in-phrase a)
        a)))

(defn- in-phrase? [ctx i] (get (in-phrase-map ctx) i false))

(defn- caps-word-map
  "For each code point, is it in a word of two or more letters, all
  capitals (and not in a capital phrase)? Worked out once for each
  text."
  [ctx]
  (or (ctx :g3m/caps-word)
      (let [cps (ctx :orig-cps) n (length cps) a (array/new-filled n false)
            ph (in-phrase-map ctx)]
        (var i 0)
        (while (< i n)
          (if (g/letter-cp? (in cps i))
            (let [s i]
              (while (and (< i n) (g/letter-cp? (in cps i))) (++ i))
              (when (and (> (- i s) 1) (all upper? (slice cps s i)))
                (for k s i (unless (in ph k) (put a k true)))))
            (++ i)))
        (put ctx :g3m/caps-word a)
        a)))

(defn- caps-word?
  "Is code point i in a word of two or more letters, all capitals (and
  not in a capital phrase)?"
  [ctx i]
  (get (caps-word-map ctx) i false))

(defn- ends-in-6?
  "Does the sign's braille end in cell 6 (IA)? Before ⠠⠄ it would read
  as ⠠⠠, the start of a phrase."
  [m]
  (def to (get-in m [:rule :sign :to]))
  (and (string? to) (or (= to "6") (string/has-suffix? "-6" to))))

(defn- upper-counts
  "Running count of capitals: entry i is how many come before code point
  i. Worked out once for each text."
  [ctx]
  (or (ctx :g3m/uppers)
      (let [cps (ctx :orig-cps) a (array/new (inc (length cps)))]
        (var c 0)
        (array/push a 0)
        (each x cps (when (upper? x) (++ c)) (array/push a c))
        (put ctx :g3m/uppers a)
        a)))

(defn- caps-guard [m]
  (def ctx (m :ctx))
  (def cps (ctx :orig-cps))
  (def len (- (m :end) (m :start)))
  (def uc (upper-counts ctx))
  (cond
    # No capitals in the text: nothing below applies.
    (zero? (last uc)) true
    # In a capital phrase, a sign ending in cell 6 (IA) is spelt out
    # where ⠄ would follow it, so ⠠⠄ can't be taken for the phrase's end:
    # directly before the close (BOHEMIA ⠃⠕⠓⠑⠍⠊⠁⠠⠄, not ⠍⠠⠠⠄) or an
    # apostrophe (AUSTRALIA'S ⠜⠇⠊⠁⠄⠎) (§1.2).
    # A capital EN ending a word is written out, E then N: ⡢ there is >
    # (AmEn ⡁⠍⡑⠝).
    (and (= (get-in m [:rule :sign :here]) "en") (upper? (in cps (m :start)))
         (not (g/letter-cp? (get cps (m :end) 32))) (not (in-phrase? ctx (m :start))))
    false
    (and (> len 0) (ends-in-6? m) (in-phrase? ctx (m :start))
         (or (some (fn [[_ e]] (= e (m :end))) (caps-phrases ctx))
             (index-of (get cps (m :end)) [39 0x2019])))
    false
    # In a capital phrase, anything goes: it is written as lower case.
    (and (> len 0) (in-phrase? ctx (m :start))) true
    # Nothing but plain letters in a capital word (capsnocont).
    (and (> (- (in uc (m :end)) (in uc (m :start))) 0)
         (some |(caps-word? ctx $) (range (m :start) (m :end))))
    (or (all |(not (g/letter-cp? (in cps $))) (range (m :start) (m :end)))
        (and (= len 1) (index-of :letter (m :tags)) (not (index-of :letsign (m :tags)))))
    # A capital may only start a sign.
    (> (- (in uc (m :end)) (in uc (min (m :end) (inc (m :start))))) 0) false
    true))

(def- no-caps-cells
  "Cells that can't take dot 7 (liblouis's swapdd caps classes leave
  them out)."
  (map b/cells/dots ["6" "36" "56"]))

(defn- tag? [seg tag] (index-of tag (get seg :tags [])))

(defn- caps-hook
  "Dot 7 on the first cell of each segment that starts with a capital,
  past a letter sign or a dot-6 escape (Q, O, Xylophone); indicators
  around capital phrases."
  [segs ctx]
  (def cps (ctx :orig-cps))
  (each seg segs
    (def out (seg :out))
    (when (and (< (seg :start) (length cps)) (upper? (in cps (seg :start)))
               (> (seg :end) (seg :start)) (not (empty? out))
               (not (in-phrase? ctx (seg :start))))
      (var k 0)
      (def cell-at |(b/cells/unit->cell (in out $)))
      (when (and (= (cell-at k) (b/cells/dots "56")) (> (length out) (inc k))) (++ k))
      (when (and (= (cell-at k) (b/cells/dots "6")) (> (length out) (inc k))) (++ k))
      (def c (cell-at k))
      (unless (index-of c no-caps-cells)
        (put seg :out (put (array/slice out) k (b/cells/unit (bor c 0x40)))))))
  (each [s e] (caps-phrases ctx)
    (sg/insert-before segs s (sg/indicator s "6-6" [:caps-phrase]))
    (sg/insert-after segs e (sg/indicator e "6-3" [:caps-phrase-end])))
  segs)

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
      (cond
        (dots? c "15") (put R :out (array/slice (R :out) 1))
        (dots? c "156") (put R :out (put (array/slice (R :out)) 0 (b/cells/unit (b/cells/dots "234"))))
        (and (dots? c "1" "2") (dots? next2 "45")) (put R :out (array/slice (R :out) 1)))))
  segs)

# ------------------------------------------------------------------

(defn- e-flag-variants
  "A stem with the silent-e flag (§6.3) may stand for the stem with its
  e, or before a, e, i (lov: lov, love, lova...)."
  [piece]
  (if (index-of :silent-e (get-in piece [:rule :sign :tags] []))
    (map |(string (piece :print) $) ["" "e" "a" "i"])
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
                           (not (= [0x2800] (tuple ;(R :out))))))
          (unless joined
            (put seg :out (array ;(b/cells/utf8-decode plain))))))
      segs)))

# EXPERIMENTAL no-sequencing variant of G3M (see TODO.md): no sign joins
# another word.
# Signs that only stand between or before words stand alone; those that
# depend on the word before or after go; is, at and an are written out.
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
  (def gap? |(or (nil? $) (index-of $ [32 9 10 13])))
  (and (gap? (get cps (dec (m :start)))) (gap? (get cps (m :end)))))

(def- flat-signs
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

(def table
  (b/table
    # Braille reads back by search (b/back-search), not rule by rule.
    :back-by-search true
    # The word list it prefers readings from: Australian English, from
    # SCOWL (see data/README.md). Set another with b/use-lexicon or the
    # command's -w.
    :lexicon-file (string (let [f (dyn :current-file)
                                i (last (string/find-all "/" f))]
                            (if i (string/slice f 0 i) "."))
                          "/../data/words-en-au.tsv")
    :search-caps-dot 0x40
    :back-variants e-flag-variants
    :back-pieces [["⠰" ""]]
    # A capital's dot 7 may follow the letter sign or an escape (⠰⠠⡟ Q).
    :search-caps-skip [0x2830 0x2820]
    # A capital phrase is read as lower case, then put in capitals.
    # A capital phrase reads as lower case, then goes into capitals; IA
    # is spelt out before its close (see caps-guard).
    :search-spans [{:open "⠠⠠" :close "⠠⠄" :print string/ascii-upper
                    :respell [["⠊⠁⠄" "⠠⠄"] ["⠊⠁$" "⠠"]]}]
    :name "G3M flat"
    # Match lower case, and read ’ as ' (liblouis writes both as ⠄).
    :fold (fn [c] (if (= c 0x2019) 39 (g/lower-cp c)))
    :grammar grammar
    :guards [caps-guard]
    :hooks [short-sign-hook caps-hook silent-e-hook]
    # Signs first: on a tie they win over the plain characters.
    # A character with no definition: liblouis's escape, '\xhhhh'.
    :undefined (fn [m]
                 (def hex (string/format "'\\x%04x'" (first (b/cells/utf8-decode (m :match)))))
                 (string/join (map |(let [c (string/from-bytes $)] (or (letters c) (symbols c) "0")) hex) "-"))
    :rules [;(map sign-rule flat-signs)
            # EAR always ⠑⠜ when ear-as-ea is false
            {:here "ear" :to "15-345" :when (fn [_] (not ear-as-ea))}
            ;letsign-rules
            ;quote-rules
            (b/char-map letters :tags [:letter])
            (b/char-map digits :tags [:digit])
            (b/char-map symbols :tags [:symbol])]))

# The short sequencing signs: those for two-letter words, or for words
# that take two cells without them.
(each w (keys sequencing-words)
  (def plain (with-dyns [:g3m/without-short true] ((b/translate table w) :braille)))
  (when (or (= 2 (length w)) (<= (length (b/cells/utf8-decode plain)) 2))
    (put short-plain w plain)))
