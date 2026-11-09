# Braille translation in Janet, with tables that are Janet data.
#
#   (import braille :as b)
#   (def t (b/table :rules [(b/rule "the" "2346" :at :word)] ...))
#   (b/translate t "the")        # -> @{:braille "⠮" ...}
#   (b/back-translate t "⠮")     # -> @{:text "the" ...}
#
# See README.md.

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
(var- chosen-lexicon nil)

(defn load-lexicon
  "The lexicon in a word-list file (see read-lexicon), loaded once."
  [path]
  (or (lexicons path)
      (let [lex (search/read-lexicon (slurp path))]
        (put lexicons path lex)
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

(defn back-search
  "Back-translate by search, verified by forward translation (see
  braille/search): for codes whose braille can't be read rule by rule.
  :lexicon is a lexicon, or false for none; by default, lexicon-for."
  [t braille &named lexicon limit]
  (def lex (if (nil? lexicon) (lexicon-for t) (if (= lexicon false) nil lexicon)))
  # A word source with no word list of its own borrows the table's, for
  # what a spellchecker can't say (see word-source).
  (when (and lex (lex :word-source) (nil? (lex :base)) (t :lexicon-file))
    (put lex :base (load-lexicon (t :lexicon-file))))
  (search/back-translate t braille :lexicon lex :limit limit))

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

(defn load-table
  "Load a table module: a Janet source file that defines `table`.
  Loaded modules are cached by path; pass :fresh true to reload."
  [path &named fresh]
  (def cache (or (dyn :braille/tables) (setdyn :braille/tables @{})))
  (def envs (or (dyn :braille/table-envs) (setdyn :braille/table-envs @{})))
  (when fresh (put cache path nil))
  (or (cache path)
      (let [env (dofile path)
            t (get-in env ['table :value])]
        (unless (and (dictionary? t) (t :forward))
          (errorf "%s doesn't define a table" path))
        (put cache path t)
        (put envs path env)
        t)))

(defn- table-env [path]
  (load-table path)
  ((dyn :braille/table-envs) path))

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

(defn translate
  "Print to braille: @{:braille :cells :dots :input-pos :output-pos
  :cursor :segments}. :input-pos gives each cell's source code point,
  :output-pos each code point's first cell. modes: :no-contractions,
  :compbrl-at-cursor, or anything your guards look for."
  [t text &opt cursor modes]
  (def r (tr/run t :forward text cursor modes))
  (def cs (map |(or (cells/cp->cell $) 0) (r :units)))
  (put r :braille (r :output))
  (put r :cells cs)
  (put r :dots (buffer ;(map |(string/from-bytes (band $ 0xFF)) cs)))
  r)

(defn back-translate
  "Braille (a Unicode braille string, or cells) to print:
  @{:text :input-pos :output-pos :cursor :segments}."
  [t braille &opt cursor modes]
  (def text (if (bytes? braille) braille (cells/cells->unicode braille)))
  (def r (tr/run t :back text cursor modes))
  (put r :text (r :output))
  r)

(defn- translate-line [t line dir cursor modes]
  # One line: @{:output :input-pos :output-pos :in-length :out-length};
  # positions are nil when back-translation by search gives none.
  (def [o ip op]
    (cond
      (= dir :forward)
      (let [r (translate t line cursor modes)] [(r :braille) (r :input-pos) (r :output-pos)])
      (t :back-by-search)
      [((back-search t line) :text) nil nil]
      (let [r (back-translate t line cursor modes)] [(r :text) (r :input-pos) (r :output-pos)])))
  @{:output o :input-pos ip :output-pos op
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
  cached when there are modes).

  Returns @{:output :lines :cursor}. Each of :lines is @{:start
  :out-start :output :input-pos :output-pos ...}: where the line starts
  in the text and in the output (code points), and its own position
  maps. output-pos-of and input-pos-of map whole positions. Lines read
  back by search (G3M) map within themselves to their start.``
  [t text &named cache back cursor modes]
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
    (def here? (and cursor (<= start cursor (+ start (length (cells/utf8-decode line))))))
    (def r (if (and here? modes)
             (translate-line t line dir (- cursor start) modes)
             (do (put used line true)
               (or (lines-cache line)
                   (let [r (translate-line t line dir nil nil)] (put lines-cache line r) r)))))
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
  @{:output (string out) :lines lines :cursor cursor-out})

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
