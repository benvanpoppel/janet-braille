# braille.janet - the library's entry point: tables, translation,
# back-search and the word index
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

# Braille translation in Janet, with tables that are Janet data.
#
#   (import braille :as b)
#   (def t (b/table :rules [(b/rule "the" "2346" :at :word)] ...))
#   (b/translate t "the")        # -> @{:braille "⠮" ...}
#   (b/back-translate t "⠮")     # -> @{:text "the" ...}
#
# See README.md.

(def version
  "janet-braille's version, as project.janet gives it (test-cli checks
  that they agree)."
  "0.3.0")

(import ./braille/cells :export true)
(import ./braille/grammar :export true)
(import ./braille/segments :export true)
(import ./braille/table :as tb)
(import ./braille/translate :as tr)

(def table tb/table)
(def rule tb/rule)
(def rules tb/rules)
(def char-map tb/char-map)
(def positions tb/positions)
(def check grammar/check)
(import ./braille/regex :export true)
(def re regex/re)
(def rank tb/rank)

# Asking the matcher, from a :when, a :to or a hook.
(def candidates tr/candidates)
(def match-at tr/match-at)
(def next-match tr/next-match)
(def following tr/following)
(def sub tr/sub)

(import ./braille/search :as search)

# Word lists for back-search. The one used is, first found: the
# :lexicon given to back-search (false for none); the one set with
# use-lexicon; the table's own, from its :lexicon-file.

(def- lexicons @{})          # path -> lexicon, loaded once
(def- lexicon-paths @{})     # lexicon -> path, for the word index
(var- chosen-lexicon nil)

(defn load-lexicon
  "The lexicon in a word-list file (see read-lexicon), loaded once."
  [path]
  (or (lexicons path)
      (let [lex (search/read-lexicon (slurp path))]
        (put lexicons path lex)
        (put lexicon-paths lex path)
        lex)))

(defn word-source
  "A lexicon backed by a spellchecker or any other functions: :known?
  (fn [word] true-or-false), or :cost (fn [word] number-or-nil), 0 the
  commonest. :base, a word list (see load-lexicon), supplies the rest of
  what the search needs; by default the table's own. Use it like any
  lexicon: (use-lexicon (word-source :known? spell-ok?))."
  [&named known? cost base]
  (search/word-source :known? known? :cost cost :base base))

(defn use-lexicon
  "Set the word list back-search uses unless told otherwise: a lexicon,
  a word-list file's path, false for none, or nil to go back to each
  table's own. Returns what was set."
  [x]
  (set chosen-lexicon (if (string? x) (load-lexicon x) x)))

(defn lexicon-for
  "The lexicon back-search uses for table t: as set with use-lexicon, or
  the table's own (:lexicon-file), or nil."
  [t]
  (cond
    (= chosen-lexicon false) nil
    chosen-lexicon chosen-lexicon
    (t :lexicon-file) (load-lexicon (t :lexicon-file))))

(defn read-lexicon
  "A lexicon for back-search from a word-list file's text: word TAB cost
  lines, or words alone, most common first."
  [text]
  (search/read-lexicon text))

(defn ranked-lexicon
  "A lexicon for back-search from words in order of frequency, most
  common first."
  [words]
  (search/ranked-lexicon words))

# Loaded table modules, by path, kept in the module rather than in a
# dynamic binding, so that every fiber shares them (and their settings).
(def- loaded-tables @{})   # path -> table
(def- table-envs @{})      # path -> the module's environment

(defn load-table
  "Load a table module: a Janet source file that defines `table`.
  Loaded modules are cached by path; pass :fresh true to reload."
  [path &named fresh]
  (when fresh (put loaded-tables path nil))
  (or (loaded-tables path)
      (let [env (dofile path)
            t (get-in env ['table :value])]
        (unless (and (dictionary? t) (t :forward))
          (errorf "%s doesn't define a table" path))
        (put t :source-path path)
        (put loaded-tables path t)
        (put table-envs path env)
        t)))

(defn- table-env [path]
  (load-table path)
  (table-envs path))

(defn table-settings
  "A table module's settings: its public vars (a table may have any,
  e.g. G3M's short-signs-alone), as {name {:value :doc}}."
  [path]
  (tabseq [[k v] :pairs (table-env path)
           :when (and (symbol? k) (table? v) (v :ref) (not (v :private)))]
    (string k) {:value (get-in v [:ref 0]) :doc (v :doc)}))

(var- settings-generation 0)

(defn set-table-setting
  "Set one of a table module's settings (see table-settings). It applies
  to the loaded table from then on."
  [path name value]
  (++ settings-generation)
  (def v (get (table-env path) (symbol name)))
  (unless (and (table? v) (v :ref) (not (v :private)))
    (errorf "%s has no setting %s" path name))
  (put (v :ref) 0 value))


# ------------------------------------------------------------------
# Word index (back-search): every word of a table's word list as the
# table writes it, so known words read back by lookup. Building one
# takes a while (about four minutes for 160,000 words on a Raspberry Pi 5), so it is made on
# request and kept on disk, under the cache directory ($BRAILLE_CACHE,
# else $XDG_CACHE_HOME/janet-braille, else ~/.cache/janet-braille), named
# for everything its braille depends on: the library's and the table's
# sources, the word list and the table's settings. Change any of them
# and the old index is no longer used.

(def- lib-root
  (let [f (or (dyn :current-file) "braille.janet")]
    (if-let [i (last (string/find-all "/" f))] (string/slice f 0 i) ".")))

(defn- janet-files [dir]
  (def out @[])
  (defn walk [d]
    (each f (sort (or (os/dir d) @[]))
      (def p (string d "/" f))
      (def st (os/stat p))
      (cond
        (nil? st) nil
        (= (st :mode) :directory) (walk p)
        (string/has-suffix? ".janet" f) (array/push out p))))
  (when (os/stat dir) (walk dir))
  out)

(defn- dir-of [path]
  (if-let [i (last (string/find-all "/" path))] (string/slice path 0 i) "."))

(defn- word-index-path
  "Where table t's word index for lexicon lex is kept, or nil if it
  can't have one (a table not loaded from a file, a lexicon not read
  from one)."
  [t lex]
  (def tpath (t :source-path))
  (def lpath (or (lexicon-paths lex) (and (dictionary? lex) (lexicon-paths (lex :base)))))
  (when (and tpath lpath)
    (def b @"")
    (each f [(string lib-root "/braille.janet") ;(janet-files (string lib-root "/braille"))
             ;(janet-files (dir-of tpath))]
      (buffer/push b (slurp f) "\0"))
    (buffer/push b (slurp lpath))
    (each [k v] (sort (pairs (table-settings tpath))) (buffer/push b k "=" (string/format "%j" (v :value)) "\0"))
    (def dir (or (os/getenv "BRAILLE_CACHE")
                 (when-let [x (os/getenv "XDG_CACHE_HOME")] (string x "/janet-braille"))
                 (string (or (os/getenv "HOME") ".") "/.cache/janet-braille")))
    (def name (let [n (last (string/split "/" tpath))] (string/slice n 0 (or (string/find "." n) (length n)))))
    # Strings hash by content (a buffer would hash by identity).
    (def k (string b))
    # TABLE.KEY.idx: a table's name has no dot, and the key none either
    # (a minus sign is n), so the table is everything before the first.
    (string dir "/" name "." (string/replace-all "-" "n" (string/format "%d-%d-%d" (hash k) (hash (string/reverse k)) (length k))) ".idx")))

(def- word-indexes @{})   # table -> @{:lex :generation :index}

(defn word-index-for
  "Table t's word index for lexicon lex, if one has been built (see
  build-word-index), else nil."
  [t lex]
  (when lex
    (def m (word-indexes t))
    (if (and m (= (m :lex) lex) (= (m :generation) settings-generation))
      (m :index)
      (let [p (word-index-path t lex)
            idx (when (and p (os/stat p)) (try (unmarshal (slurp p)) ([_] nil)))]
        (put word-indexes t @{:lex lex :generation settings-generation :index idx})
        idx))))

(def- chunk-memos @{})   # table -> @{:lex :index :generation :memo}

(defn- chunk-memo
  "Where back-search remembers how it read each chunk of braille, for
  table t with this word list and index: emptied when a setting
  changes, and when it grows past 50,000 chunks."
  [t lex ix]
  (def m (chunk-memos t))
  (if (and m (= (m :lex) lex) (= (m :index) ix) (= (m :generation) settings-generation)
           (< (length (m :memo)) 50000))
    (m :memo)
    (let [memo @{}]
      (put chunk-memos t @{:lex lex :index ix :generation settings-generation :memo memo})
      memo)))

(defn forget-tables
  "Forget every loaded table module and all that was kept for them
  (word indexes read from disk, chunks read back, spelling costs), so
  edits to a table take effect and the old tables can be collected.
  Word lists stay loaded."
  []
  (each c [loaded-tables table-envs word-indexes chunk-memos] (table/clear c))
  (search/forget-memos))

(defn build-word-index
  "Build table t's word index for its word list (or :lexicon) and keep
  it (see above); back-search uses it from then on. :progress is called
  with the number of words done, every thousand. Returns @{:words
  :entries :path}."
  [t &named lexicon progress]
  (def lex (or lexicon (lexicon-for t) (error "no word list to index")))
  (def words (if (lex :word-source) (or (lex :base) (error "a word source needs a :base list to index")) lex))
  (def idx (search/build-word-index t words progress))
  (def p (word-index-path t lex))
  (when p
    (os/mkdir (dir-of (dir-of p)))
    (os/mkdir (dir-of p))
    # The table's older indexes are no use now (about 5 MB each); nothing
    # else in the folder is touched. An index is TABLE.KEY.idx, or in the
    # older naming TABLE-KEY.idx, where the key had no dashes.
    (defn table-of [f]
      (when (string/has-suffix? ".idx" f)
        (def base (string/slice f 0 -5))
        (if-let [i (string/find "." base)]
          (string/slice base 0 i)
          (when-let [i (last (string/find-all "-" base))] (string/slice base 0 i)))))
    (def name (last (string/split "/" p)))
    (def mine (table-of name))
    (each f (os/dir (dir-of p))
      (when (and (not= f name) mine (= (table-of f) mine))
        (os/rm (string (dir-of p) "/" f))))
    (spit p (marshal idx)))
  (put word-indexes t @{:lex lex :generation settings-generation :index idx})
  @{:words (length (filter string? (keys words))) :entries (length idx) :path p})

# ------------------------------------------------------------------
# Emphasis read back (braille/modules/emphasis): the indicators come
# out of the braille, and the cells they covered say which characters
# of the reading were emphasised.

(defn- emphasis-marks
  "The braille without a table's emphasis indicators, and for each of its
  cells whether it was emphasised; nil if there are none. An indicator
  starting a word turns emphasis on for the word (:word) or until the
  closing indicator (:passage); one inside a word turns it off (or, if
  off, on)."
  [opts braille]
  (def word (cells/utf8-decode (cells/utf8-encode (tb/units (opts :word) :forward))))
  (def passage (cells/utf8-decode (cells/utf8-encode (tb/units (opts :passage) :forward))))
  (def end (cells/utf8-decode (cells/utf8-encode (tb/units (opts :passage-end) :forward))))
  (def cps (cells/utf8-decode braille))
  (when (some |(index-of $ word) cps)
    (def out @[]) (def flags @[])
    (var in-passage false) (var in-word false)
    (var i 0) (def n (length cps))
    (defn at? [mark] (deep= (tuple/slice cps i (min n (+ i (length mark)))) (tuple ;mark)))
    (while (< i n)
      (def c (in cps i))
      (def word-start (or (= i 0) (= (in cps (dec i)) 0x2800)))
      (cond
        (= c 0x2800) (do (set in-word false) (array/push out c) (array/push flags false) (++ i))
        (and word-start (at? passage)) (do (set in-passage true) (+= i (length passage)))
        (and word-start (at? word)) (do (set in-word true) (+= i (length word)))
        (at? end) (do (if in-passage (set in-passage false) (set in-word (not in-word)))
                    (+= i (length end)))
        (do (array/push out c) (array/push flags (or in-passage in-word)) (++ i))))
    {:braille (cells/utf8-encode out) :flags flags}))

(defn- emphasis-spans
  "[start end] spans of text that the flagged cells of braille (text's
  translation, emphasis indicators taken out) stand for. Each braille
  word (between blanks) is one or more words of text (more where G3M
  sequences them): found by translating the next words of text until
  they give it. Inside it, cells are lined up with that translation's
  signs."
  [t text braille flags]
  (def tcps (cells/utf8-decode text))
  (def n (length tcps))
  # Words of text: [start end], split at spaces
  (def words @[])
  (var s nil)
  (for i 0 (inc n)
    (def w (and (< i n) (not= (in tcps i) 32)))
    (cond (and w (nil? s)) (set s i)
          (and (not w) s) (do (array/push words [s i]) (set s nil))))
  (def em (array/new-filled n false))
  (def bcps (cells/utf8-decode braille))
  (var wi 0) (var ci 0)
  (while (and (< ci (length bcps)) (< wi (length words)))
    (if (= (in bcps ci) 0x2800)
      (++ ci)
      (let [ce (or (find-index |(= $ 0x2800) (slice bcps ci)) (- (length bcps) ci))
            chunk (cells/utf8-encode (slice bcps ci (+ ci ce)))
            fl (slice flags ci (+ ci ce))
            # how many words of text this braille word is (compared in
            # lower case, without capital phrase indicators or dot 7)
            plain-br (fn [b] (cells/utf8-encode
                               (seq [c :in (cells/utf8-decode (string/replace-all "⠠⠄" "" (string/replace-all "⠠⠠" "" b)))]
                                 (if (<= 0x2800 c 0x28FF) (band c (bnot 0x40)) c))))
            k (or (find |(let [[a _] (in words wi) [_ z] (in words (min (dec (length words)) (+ wi $ -1)))]
                           (= (plain-br ((tr/run t :forward (string/ascii-lower (cells/utf8-encode (slice tcps a z)))) :output))
                              (plain-br chunk)))
                        (range 1 (inc (min 4 (- (length words) wi)))))
                  1)
            [a _] (in words wi)
            [_ z] (in words (+ wi k -1))]
        (cond
          (all identity fl) (for j a z (put em j true))
          (some identity fl)
          # part of it: line the cells up with the signs
          (let [r (tr/run t :forward (cells/utf8-encode (slice tcps a z)))]
            (var k2 0)
            (each seg (r :segments)
              (def cells-here (length (filter |(not= (cells/unit->cell $) 0) (or (seg :out) []))))
              (when (some |(get fl $) (range k2 (+ k2 cells-here)))
                (for j (+ a (seg :start)) (+ a (seg :end)) (put em j true)))
              (+= k2 cells-here))))
        (+= wi k) (+= ci ce))))
  # Spans, joining words of a passage across the spaces between them
  (def spans @[])
  (set s nil)
  (for i 0 (inc n)
    (def on (and (< i n) (in em i)))
    (cond
      (and on (nil? s)) (set s i)
      (and (not on) s
           (not (and (< i n) (= (in tcps i) 32)
                     (let [j (find-index |(not= $ 32) (slice tcps i))]
                       (and j (get em (+ i j)))))))
      (do (array/push spans [s i]) (set s nil))))
  spans)

(defn- case-like
  "w (lower case) in the case of model: all capitals, a first capital, or
  lower case."
  [w model]
  (cond
    (and (> (length model) 1) (= model (string/ascii-upper model))) (string/ascii-upper w)
    (= (string/slice model 0 1) (string/ascii-upper (string/slice model 0 1)))
    (string (string/ascii-upper (string/slice w 0 1)) (string/slice w 1))
    w))

(defn- respell
  "The table's :search-respell, word by word: (respell word helpers) gives
  a word's preferred spelling (lower case in, lower case out), or nil.
  helpers: :known? (the lexicon knows a word) and :same? (two words give
  the same braille). A change is kept only where the word gives the same
  braille, and the whole text too; emphasis spans move with the text."
  [t lex r]
  (def f (t :search-respell))
  (def text (r :text))
  (if (or (nil? f) (nil? text)) r
    (do
      (defn braille-of [s] ((tr/run t :forward s) :output))
      (def helpers {:known? |(search/lexicon-has? lex $)
                    :same? (fn [a b] (= (braille-of a) (braille-of b)))})
      (def cps (cells/utf8-decode text))
      (def out @[])
      # shift[i]: how far code point i of the old text moves
      (def shifts @[])
      (var moved 0)
      (var i 0)
      (def n (length cps))
      (while (< i n)
        (if (grammar/letter-cp? (in cps i))
          (do
            (var j i)
            (while (and (< j n) (grammar/letter-cp? (in cps j))) (++ j))
            (def w (cells/utf8-encode (array/slice cps i j)))
            (def lw (string/ascii-lower w))
            (def new (f lw helpers))
            (def chosen (if (and new (not= new lw) ((helpers :same?) lw new)) (case-like new w) w))
            (for k i j (array/push shifts moved))
            (array/push out chosen)
            (+= moved (- (length (cells/utf8-decode chosen)) (- j i)))
            (set i j))
          (do (array/push shifts moved)
              (array/push out (cells/utf8-encode [(in cps i)]))
              (++ i))))
      (array/push shifts moved)
      (def new-text (string ;out))
      (if (or (= new-text text) (not= (braille-of new-text) (braille-of text))) r
        (let [r2 (merge r {:text new-text})]
          (when-let [em (r :emphasis)]
            (put r2 :emphasis (map (fn [[s e]] [(+ s (in shifts s)) (+ e (in shifts e))]) em)))
          r2)))))

(defn back-search
  "Back-translate by search, verified by forward translation (see
  braille/search): for codes whose braille can't be read rule by rule.
  :lexicon is a lexicon, or false for none; by default, lexicon-for.
  Words in the table's word index (see build-word-index) are read by
  lookup, unless the table joins words; :index false reads everything
  by search."
  [t braille &named lexicon limit index]
  (def lex (if (nil? lexicon) (lexicon-for t) (if (= lexicon false) nil lexicon)))
  # A word source with no word list of its own borrows the table's, for
  # what a spellchecker can't say (see word-source).
  (when (and lex (lex :word-source) (nil? (lex :base)) (t :lexicon-file))
    (put lex :base (load-lexicon (t :lexicon-file))))
  # Not where words join (:search-space-ok): there a chunk may be two
  # words, which the search weighs against a word that looks the same
  # (in a for ina).
  (def ix (if (or (= index false) (t :search-space-ok)) nil (or index (word-index-for t lex))))
  (def read (fn [br &opt loose]
               (search/back-translate t br :lexicon lex :limit limit :index ix
                                      :memo (chunk-memo t lex ix) :loose-blanks loose)))
  (if-let [opts (t :emphasis)
           marks (emphasis-marks opts braille)]
    # Read the braille without the emphasis indicators, then find which
    # characters the emphasised cells stand for.
    (let [r (read (marks :braille) true)]
      (put r :emphasis (emphasis-spans t (r :text) (marks :braille) (marks :flags)))
      (respell t lex r))
    (respell t lex (read braille))))

(defn translate
  "Print to braille: @{:braille :cells :dots :input-pos :output-pos
  :cursor :segments}. :input-pos gives each cell's source code point,
  :output-pos each code point's first cell. modes: :no-contractions,
  :compbrl-at-cursor, {:uncontracted [[start end] ...]} (code point
  spans written without contractions), or anything your guards look
  for. emphasis:
  [start end] code-point spans of emphasised text (bold, italic or
  underline alike), for a table with the emphasis module."
  [t text &opt cursor modes emphasis]
  (def r (tr/run t :forward text cursor modes emphasis))
  (def cs (map |(or (cells/cp->cell $) 0) (r :units)))
  (put r :braille (r :output))
  (put r :cells cs)
  (put r :dots (buffer ;(map |(string/from-bytes (band $ 0xFF)) cs)))
  r)

(defn back-translate-by-rules
  "Braille (a Unicode braille string, or cells) to print, rule by rule
  with the table's back rules, whatever the table prefers:
  @{:text :input-pos :output-pos :cursor :segments}."
  [t braille &opt cursor modes]
  (def text (if (bytes? braille) braille (cells/cells->unicode braille)))
  (def r (tr/run t :back text cursor modes))
  (put r :text (r :output))
  r)

(defn back-translate
  "Braille (a Unicode braille string, or cells) to print, the way the
  table reads it: by search for a table with :back-by-search (see
  back-search), else rule by rule (back-translate-by-rules).
  @{:text :input-pos :output-pos :cursor ...}. A reading by search has
  no position maps (they are empty) and no cursor, since it isn't made
  sign by sign, and has :emphasis, the spans emphasised."
  [t braille &opt cursor modes]
  (if (t :back-by-search)
    (let [text (if (bytes? braille) braille (cells/cells->unicode braille))
          r (back-search t text)]
      @{:text (r :text) :input-pos @[] :output-pos @[] :emphasis (r :emphasis)})
    (back-translate-by-rules t braille cursor modes)))

(defn- translate-line [t line dir cursor modes &opt emphasis]
  # One line: @{:output :input-pos :output-pos :in-length :out-length};
  # positions are nil when back-translation by search gives none.
  (def [o ip op em]
    (cond
      (= dir :forward)
      (let [r (translate t line cursor modes emphasis)] [(r :braille) (r :input-pos) (r :output-pos)])
      (let [r (back-translate t line cursor modes)]
        (if (t :back-by-search)
          [(r :text) nil nil (r :emphasis)]
          [(r :text) (r :input-pos) (r :output-pos)]))))
  @{:output o :input-pos ip :output-pos op :emphasis em
    :in-length (length (cells/utf8-decode line)) :out-length (length (cells/utf8-decode o))})

(defn translate-text
  ``Translate a document line by line: what an editor showing print and
  braille side by side calls on every change. Each line is translated
  on its own, so nothing joins across a line break (no sequencing, no
  capital phrase), and line breaks come out as they went in.

  Pass the same :cache (an empty table to start) each time and only the
  lines that changed are translated again; a cache belongs to one
  table and direction, and changing a table setting empties it. :back
  true reads braille back. :cursor (a code point index in text) and
  :modes work as for translate, on the line the cursor is in (not
  cached when there are modes). :emphasis is [start end] code-point
  spans in text, as for translate.

  Returns @{:output :lines :cursor :emphasis}: reading back, :emphasis
  is the [start end] spans of emphasised output. Each of :lines is @{:start
  :out-start :output :input-pos :output-pos ...}: where the line starts
  in the text and in the output (code points), and its own position
  maps. output-pos-of and input-pos-of map whole positions. Lines read
  back by search (G3M) map within themselves to their start.``
  [t text &named cache back cursor modes emphasis]
  (def dir (if back :back :forward))
  (def cache (or cache @{}))
  (unless (and (= (cache :table) t) (= (cache :generation) settings-generation)
               (= (cache :dir) dir))
    (table/clear cache)
    (put cache :table t) (put cache :generation settings-generation) (put cache :dir dir)
    (put cache :lines @{}))
  (def lines-cache (cache :lines))
  # Lines not in this text are dropped afterwards, so the cache stays the
  # size of the document.
  (def used @{})
  (def out @"")
  (def lines @[])
  (var start 0) (var out-start 0) (var cursor-out nil)
  (def raw (string/split "\n" text))
  (eachp [k l] raw
    # A carriage return before the newline is kept, untranslated.
    (def cr (string/has-suffix? "\r" l))
    (def line (if cr (string/slice l 0 -2) l))
    (def len (length (cells/utf8-decode line)))
    (def here? (and cursor (<= start cursor (+ start len))))
    # The emphasis spans in this line, from its start
    (def em (when (and emphasis (= dir :forward))
              (seq [[s e] :in emphasis :when (and (< s (+ start len)) (> e start))]
                [(- (max s start) start) (- (min e (+ start len)) start)])))
    (def key (if (and em (not (empty? em))) (string line "\0" (string/format "%j" em)) line))
    (def r (if (and here? modes)
             (translate-line t line dir (- cursor start) modes em)
             (do (put used key true)
               (or (lines-cache key)
                   (let [r (translate-line t line dir nil nil em)] (put lines-cache key r) r)))))
    (when here?
      (set cursor-out (+ out-start (if (r :output-pos) (get (r :output-pos) (- cursor start) (r :out-length)) 0))))
    (array/push lines (merge r {:start start :out-start out-start}))
    (buffer/push out (r :output))
    (def ends (+ (if cr 1 0) (if (< k (dec (length raw))) 1 0)))
    (when cr (buffer/push out "\r"))
    (when (< k (dec (length raw))) (buffer/push out "\n"))
    (+= start (+ (r :in-length) ends))
    (+= out-start (+ (r :out-length) ends)))
  (each k (keys lines-cache) (unless (used k) (put lines-cache k nil)))
  @{:output (string out) :lines lines :cursor cursor-out
    :emphasis (when back
                (seq [l :in lines [s e] :in (get l :emphasis [])]
                  [(+ (l :out-start) s) (+ (l :out-start) e)]))})

(defn- line-at [lines key i]
  # The last line whose key is <= i (binary search).
  (var lo 0) (var hi (dec (length lines)))
  (while (< lo hi)
    (def mid (div (+ lo hi 1) 2))
    (if (<= ((in lines mid) key) i) (set lo mid) (set hi (dec mid))))
  (in lines lo))

(defn output-pos-of
  "Where text code point i starts in a translate-text result's output."
  [res i]
  (def l (line-at (res :lines) :start i))
  (def k (- i (l :start)))
  (+ (l :out-start) (if (and (l :output-pos) (< k (length (l :output-pos))))
                      (in (l :output-pos) k) (min k (l :out-length)))))

(defn input-pos-of
  "Which text code point output code point j of a translate-text result
  comes from."
  [res j]
  (def l (line-at (res :lines) :out-start j))
  (def k (- j (l :out-start)))
  (+ (l :start) (if (and (l :input-pos) (< k (length (l :input-pos))))
                  (in (l :input-pos) k) (min k (l :in-length)))))
