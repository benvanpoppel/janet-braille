# braille/table.janet - tables and rules: building and compiling them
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

# Tables and rules.
#
# A rule is a struct or table:
#
#   {:here    "the"          what to match: a string or any PEG
#    :before  ~(set " (")    optional PEG that must end where :here starts
#    :after   :eow           optional PEG that must match where :here ends
#    :at      :word          optional word position (see `positions`)
#    :when    (fn [m] ...)   optional extra test in Janet
#    :to      "2346"         the output (see below)
#    :tags    [:wordsign]    recorded on the output, for hooks
#    :priority 5             optional; see `rank`
#    :length 2               optional: the length to rank by, when it
#                            isn't what :here matches (a rule that also
#                            takes the spaces after a word)
#    :back    false}         don't derive a back-translation rule
#
# :to is dot numbers ("2346", "1-15"), a string of Unicode braille, an
# array of cells, true (the match written out, character by character,
# through the table's character maps: no contractions), nil (no
# output), or (fn [m] ...) returning any of those, or false to decline
# (the next best match is used). In a back rule it is print text, true
# (the braille read cell by cell through the maps), nil, or a function. Dot numbers may
# name markers, "{joins}2346": no output, but the tag :joins on the
# segment, for hooks.
#
# A match m is a table: :text (the whole input), :match (what :here
# matched, in the original case), :start and :end (code point indices),
# :captures (from :here's PEG), :rule, :tags and :ctx.
#
# A table is made from options and modules by `table`:
#
#   (table :name "mine" :fold :lower :rules [...] :modules [...])
#
#   :rules / :back-rules    rules for each direction
#   :guards / :back-guards  (fn [m] ...) every match must pass
#   :hooks / :back-hooks    (fn [segments ctx] ...) after matching
#   :grammar                PEG rules added to braille/grammar's base
#   :back-grammar           more PEG rules, for back-translation only
#   :fold                   :lower, or (fn [cp] cp): what forward rules
#                           match against, e.g. lower case so that "The"
#                           matches "the" and a hook adds the capital
#   :back-fold              (fn [cp i cps] cp): what back rules match
#                           against, e.g. cells without dot 7 where a
#                           capital is a dot on its first cell, a hook
#                           adding it back; i and cps say where it is
#   :undefined / :back-undefined  (fn [m] ...) output for a character
#                           no rule matches
#   :passes                 lists of rules run over the forward output
#                           in turn (output passes); their :here sees
#                           braille and markers, their :to is literal
#   :keep-markers           don't strip markers from the final output
#   :contexts               :original to match backtracking :before and
#                           :after patterns (b/re) against the text as
#                           written rather than folded
#   :modules                tables of the same keys, merged in first (the
#                           lists joined, a table's own other keys winning)
#   :name                   the table's name, for people
#
# Where words are and how far rules look (all have defaults):
#
#   :word-cp? / :back-word-cp?  (fn [cp] ...): a word's characters, for
#                           :at positions (default letters; non-blank
#                           cells)
#   :alone                  what may surround a word standing alone
#                           (braille/words's default-alone, UEB's)
#   :reach                  how many bytes back a :before pattern may
#                           start (64)
#   :max-depth              how deep lookahead from a :when may nest (4)
#   :emphasis               the emphasis module's indicators
#                           (braille/modules/emphasis), for reading back
#
# Reading back by search (braille/search), for codes rules can't read:
#
#   :back-by-search         true: back-translate reads by search
#   :lexicon-file           the word list search prefers readings from
#   :search-pieces          [[braille print] ...]: more readings for cells
#   :search-variants        (fn [piece]) -> more prints for a piece
#   :search-pieces-at       (fn [cells i]) -> [[n print] ...]: pieces of
#                           any length, read by the table itself
#   :search-space-ok        (fn [left right]): may a space between these
#                           pieces leave no blank? (default never)
#   :search-spans           [{:open :close :print :respell}]: braille
#                           read on its own, then transformed; :literal
#                           true for braille quoted verbatim, with
#                           :stand-ins
#   :search-caps-dot / :search-caps-skip  capitals as a dot, on the
#                           first cell past these cells
#   :search-inside          [[typed written] ...]: braille a writer may
#                           type between cells for what the table writes
#   :search-escape          [escape letter-sign]: an escape typed where
#                           a run of letters starts that the table
#                           wouldn't write there
#   :search-respell         (fn [word helpers]): a word's preferred
#                           spelling, where the braille allows either
#
# At each position every rule is tried, and of those that match the
# longest match wins: see `rank` for ties and for :priority, which
# lets a rule win over longer ones.

(import ./cells)
(import ./grammar :as g)
(import ./regex)
(import ./words)

(def positions
  "Values of :at, as [before after]: what must be next to the match.
  :boundary means the grammar's :bow matches where the match starts (or
  :eow where it ends); :word means it doesn't. Override :bow and :eow
  with :grammar or :back-grammar to change what a word is."
  {:anywhere [nil nil]
   :word [:boundary :boundary]          # a whole word
   :word-start [:boundary nil]          # starts a word (may be all of it)
   :word-end [nil :boundary]            # ends a word (may be all of it)
   :begins [:boundary :word]            # starts a word, more follows
   :ends [:word :boundary]              # ends a word, some came before
   :inside [:word :word]                # inside a word
   :not-start [:word nil]
   :not-end [nil :word]
   # These three are tested in their own ways (braille/words):
   :alone [nil nil]                     # a word on its own, perhaps with
                                        # punctuation or 's (UEB §2.6)
   :part [nil nil]                      # part of a longer word
   :spaced [nil nil]})                  # a space or the text's edge on
                                        # both sides

(def- dot-notation
  (peg/compile ~(* (some (+ (range "09" "af") "-" (* "{" (some (+ (range "az" "AZ" "09") (set "-_"))) "}"))) -1)))

(def- named-marker (peg/compile ~(any (+ (* "{" (/ (<- (to "}")) ,keyword) "}") 1))))

(defn units+tags
  "Output units and tags for a static :to in direction dir: [units tags].
  Dot notation may name markers in braces, \"1235-14-1236{e-stem}\",
  which add tags (:e-stem) to the segment rather than output. In
  :literal direction (output passes) strings are taken as they are."
  [to dir]
  (cond
    (indexed? to) [(if (= dir :forward) (map cells/unit to) (cells/utf8-decode (string ;to))) nil]
    (index-of dir [:back :literal]) [(cells/utf8-decode to) nil]
    (and (not (empty? to)) (peg/match dot-notation to)
         (or (some |(<= (chr "0") $ (chr "9")) to) (string/has-prefix? "{" to)))
    (if (string/find "{" to)
      (let [tags (peg/match named-marker to)
            plain (string/join (filter |(not (empty? $))
                                       (string/split "-" (peg/replace-all ~(* "{" (to "}") "}") "-" to)))
                               "-")]
        [(if (empty? plain) @[] (cells/units-of plain)) tags])
      [(cells/units-of to) nil])
    [(cells/utf8-decode to) nil]))

(defn units
  "Output units (code points) for a static :to in direction dir; named
  markers are dropped (see `units+tags`)."
  [to dir]
  (first (units+tags to dir)))

(defn- literal? [r]
  (and (string? (r :here)) (not (empty? (r :here)))))

(defn rank
  "How a match ranks against others at the same place; higher wins.
  :priority first (default 0), then the length matched, then whether
  the rule has conditions (:at :before :after :when), then the earlier
  rule."
  [m]
  (def r (m :rule))
  [(r :priority) (or (r :length) (- (m :end) (m :start))) (r :specific) (- (r :order))])

(defn rules
  "Many rules sharing options: (rules {:at :word} \"but\" \"12\" \"can\" \"14\")."
  [opts & pairs]
  (seq [[here to] :in (partition 2 pairs)] (merge opts {:here here :to to})))

(defn rule
  "A rule from positional :here and :to and keyword options:
  (rule \"the\" \"2346\" :at :word :tags [:wordsign])"
  [here to & opts]
  (merge {:here here :to to} (struct ;opts)))

# ------------------------------------------------------------------
# Building

(def- list-keys [:rules :back-rules :guards :back-guards :hooks :back-hooks])

(defn- merge-modules [opts]
  (def out @{})
  (each k list-keys (put out k @[]))
  (put out :grammar @{})
  (put out :back-grammar @{})
  (defn add [m]
    (each sub (get m :modules []) (add sub))
    (each k list-keys (array/concat (out k) (get m k [])))
    (merge-into (out :grammar) (get m :grammar {}))
    (merge-into (out :back-grammar) (get m :back-grammar {}))
    (eachp [k v] m
      (unless (or (index-of k list-keys) (index-of k [:grammar :back-grammar :modules]))
        (put out k v))))
  (add opts)
  out)

(def- context-keys
  "Rule keys giving context as words (see `lexical-contexts`)."
  [:not-before :not-after :word-starts :word-ends :previous-word :next-word])

(defn- reverse-rule
  "The back rule a forward rule implies, or nil."
  [r]
  (cond
    (= (r :back) false) nil
    (dictionary? (r :back)) (r :back)
    (r :reverse) (r :reverse)
    (and (string? (r :here)) (not (function? (r :to))) (not (nil? (r :to)))
         (not (index-of (r :at) [:alone :part :spaced]))
         (nil? (r :before)) (nil? (r :after)) (nil? (r :when))
         (not (some |(r $) context-keys)))
    {:here (cells/utf8-encode (units (r :to) :forward))
     :to (r :here) :at (r :at) :tags (r :tags) :priority (r :priority) :derived true}))

(defn- word-list?
  "Is x a list of strings (a context given as words)?"
  [x]
  (and (indexed? x) (not (empty? x)) (all string? x)))

(defn- alternatives [x]
  (if (word-list? x) ~(+ ,;x) (if (regex/re? x) (x :regex) x)))

(defn- lexical-contexts
  "Backtracking patterns for a rule's lexical contexts, as two lists of
  [form negated?]: those that must end where the match starts, and
  those that must start where it ends.

    :before [\"here\" \"round\"]   one of these comes just before
    :after [\"a\" \"e\" \"i\"]       one of these comes just after
    :not-before, :not-after      none of these does
    :word-starts [\"\" \"un\"]     the word starts with one of these, then
                                 the match (\"\" for the start itself)
    :word-ends [\"\" \"s\" \"ly\"]   after the match the word ends with one
    :previous-word [\"could\"]     the word before (past spaces) is one
    :next-word [\"still\"]         the word after (past spaces) is one

  A list may be any PEG form instead, for what words can't say."
  [r]
  (def bs @[])
  (def as @[])
  (when (word-list? (r :before)) (array/push bs [(alternatives (r :before)) false]))
  (when (word-list? (r :after)) (array/push as [(alternatives (r :after)) false]))
  (when-let [x (r :not-before)] (array/push bs [(alternatives x) true]))
  (when-let [x (r :not-after)] (array/push as [(alternatives x) true]))
  (when-let [x (r :word-starts)] (array/push bs [~(* :bow ,(alternatives x)) false]))
  (when-let [x (r :word-ends)] (array/push as [~(* ,(alternatives x) :eow) false]))
  (when-let [x (r :previous-word)] (array/push bs [~(* :bow ,(alternatives x) (some :space)) false]))
  (when-let [x (r :next-word)] (array/push as [~(* (some :space) ,(alternatives x) :eow) false]))
  [bs as])

(defn- compile-dir
  "Rules, PEG and settings for one direction."
  [t dir rules guards hooks]
  (def grammar (merge g/base (t :grammar) (if (= dir :back) (t :back-grammar) {})))
  (def rs (map (fn [r i]
                 (def r (table/clone (if (struct? r) (table ;(kvs r)) r)))
                 (put r :order i)
                 (put r :priority (get r :priority 0))
                 (when (r :at) (assert (positions (r :at)) (string "unknown :at " (r :at))))
                 # The positions with tests of their own
                 (case (r :at)
                   :alone (put r :at-check words/alone?)
                   :part (put r :at-check words/part?)
                   :spaced (do (put r :before (regex/re '(+ :bot :space)))
                             (put r :after (regex/re '(+ :space :eot)))))
                 # Rules that join their neighbours (see modules/joining):
                 # where they apply
                 (when (r :between-words)
                   (put r :before (regex/re '(* :letter :space)))
                   (put r :after (regex/re '(* :space :letter))))
                 (when (r :needs-next-word)
                   (put r :after (regex/re '(* (some :space) :letter))))
                 (put r :specific (if (or (r :at) (r :before) (r :after) (r :when)
                                          (some |(r $) context-keys)) 1 0))
                 (unless (or (function? (r :to)) (= true (r :to)))
                   (def [us mt] (units+tags (or (r :to) "") (if (t :literal) :literal dir)))
                   (put r :units us)
                   # Named markers become tags on the rule's segments.
                   (when mt (put r :tags (tuple ;(get r :tags []) ;mt))))
                 # Word lists and the other lexical contexts: backtracking
                 # patterns, checked before or after the match.
                 (def [bs as] (lexical-contexts r))
                 (put r :before-res (seq [[f neg] :in bs] [(regex/compile f grammar) neg]))
                 (put r :after-res (seq [[f neg] :in as] [(regex/compile f grammar) neg]))
                 (when (and (r :before) (not (word-list? (r :before))))
                   (if (regex/re? (r :before))
                     (put r :before-re (regex/compile ((r :before) :regex) grammar))
                     (put r :before-peg (peg/compile (merge grammar {:main ~(* ,(r :before) ($))})))))
                 (when (and (regex/re? (r :after)) (not (word-list? (r :after))))
                   (put r :after-re (regex/compile ((r :after) :regex) grammar)))
                 r)
               rules (range (length rules))))
  # Every rule is tried; translate picks the longest match (see `rank`).
  (def alts
    (seq [[i r] :pairs rs]
      ~(? (look 0 (cmt (* (constant ,i) ($) (group ,(r :here)) ($)
                          ,;(if (and (r :after) (not (regex/re? (r :after))) (not (word-list? (r :after))))
                              [~(if ,(r :after) 0)] []))
                       ,(fn [i s caps e] ((dyn :braille/check) i s caps e)))))))
  @{:dir dir
   :rules rs
   :guards guards
   :hooks hooks
   # Every rule that matches at a byte offset, checked (see translate's
   # check): literal rules found by walking a trie of their :here
   # strings, pattern rules by one PEG of them all.
   :find (let [trie @{}
               patterns (seq [[i r] :pairs rs :unless (literal? r)] (in alts i))
               ppeg (unless (empty? patterns) (peg/compile (merge grammar {:main ~(* ,;patterns)})))
               afters @{}]
           (defn add [key i caps]
             (var node trie)
             (each b key
               (set node (or (node b) (let [n @{}] (put node b n) n))))
             (put node :rules (array/push (or (node :rules) @[]) [i caps])))
           (eachp [i r] rs
             (when (literal? r)
               (add (r :here) i [])
               (when (and (r :after) (not (regex/re? (r :after))) (not (word-list? (r :after))))
                 (put afters i (peg/compile (merge grammar {:main (r :after)}))))))
           (fn [text bpos check]
             (def out @[])
             (var node trie)
             (var j bpos)
             (def n (length text))
             (while (and node (< j n))
               (set node (node (in text j)))
               (++ j)
               (when-let [is (and node (node :rules))]
                 (each [i caps] is
                   (when (or (nil? (afters i)) (peg/match (afters i) text j))
                     (when-let [m (check i bpos (array ;caps) j)] (array/push out m))))))
             (when ppeg
               (when-let [ms (peg/match ppeg text bpos)] (array/concat out ms)))
             out))
   # Word positions for :at, from the grammar, so tables can redefine
   # what a word boundary is in each direction.
   :bow (peg/compile (merge grammar {:main :bow}))
   :eow (peg/compile (merge grammar {:main :eow}))
   :undefined (t (if (= dir :forward) :undefined :back-undefined))})

(defn plain
  "The output for text written out, character by character, through the
  character maps (`char-map` rules) among rules: what `:to true` means.
  dir :back reads braille through the maps' reverse. nil for a character
  no map has."
  [rules text dir &opt fold]
  (def maps (seq [r :in rules
                  :let [ps (if (= dir :back) (get-in r [:reverse :pairs]) (r :pairs))]
                  :when ps] ps))
  (def out @"")
  (if (= dir :back)
    # Braille: longest key first at each place.
    (let [cps (cells/utf8-decode text)]
      (var i 0)
      (while (< i (length cps))
        (var found nil)
        (loop [n :down-to [(min 4 (- (length cps) i)) 1] :until found]
          (def k (cells/utf8-encode (slice cps i (+ i n))))
          (when-let [v (some |($ k) maps)] (set found [n v])))
        (unless found (break))
        (buffer/push out (found 1))
        (+= i (found 0)))
      (when (= i (length cps)) (string out)))
    (do
      (var ok true)
      (each c (cells/utf8-decode text)
        (def k (cells/utf8-encode [(if fold (fold c) c)]))
        (if-let [v (some |($ k) maps)] (buffer/push out v) (set ok false)))
      (when ok (string out)))))

(defn table
  "Build a table from keyword options: every one is listed at the top
  of braille/table.janet."
  [& options]
  (def t (merge-modules (struct ;options)))
  # :to true on a fixed :here: written out through the character maps,
  # worked out now so the rule reverses and searches like any other.
  (def fold (case (t :fold) :lower g/lower-cp nil nil (t :fold)))
  (put t :rules
       (map (fn [r]
              (if (and (= true (r :to)) (string? (r :here)))
                (let [b (plain (t :rules) (r :here) :forward fold)]
                  (assert b (string "no character map writes out " (r :here)))
                  (merge r {:to b :plain true}))
                r))
            (t :rules)))
  (def back-rules (array/concat (keep reverse-rule (t :rules)) (t :back-rules)))
  (put t :forward (compile-dir t :forward (t :rules) (t :guards) (t :hooks)))
  (put t :back (compile-dir t :back back-rules (t :back-guards) (t :back-hooks)))
  (put t :fold fold)
  # Output passes: each a list of rules run over the output in turn.
  (put t :pass-tables (seq [p :in (get t :passes [])] (table :rules p :literal true :keep-markers true)))
  t)

# ------------------------------------------------------------------
# Rules for whole sets of characters at once.

(defn char-map
  "One rule translating single characters by a dictionary of character
  -> output (dots, braille string or cells), with its back-translation.
  For a table of hundreds of characters this is much faster than a rule
  each. Options as for `rule`; the first character for a cell wins in
  back-translation."
  [dict & opts]
  (def o (struct ;opts))
  (def fwd @{})
  (def back @{})
  (eachp [k v] dict
    (def u (cells/utf8-encode (units v :forward)))
    (put fwd k u))
  # Back: first in sorted order wins, so the result doesn't depend on
  # hash order; lower case and letters come before others.
  (each k (sort (keys dict) (fn [a b]
                              (def la (g/letter-cp? (first (cells/utf8-decode a))))
                              (def lb (g/letter-cp? (first (cells/utf8-decode b))))
                              (if (= la lb) (< a b) la)))
    (def u (fwd k))
    (unless (back u) (put back u k)))
  (def tags (get o :tags [:char]))
  (merge
    {:here ~(cmt (<- :char) ,(fn [c] (when (fwd c) c)))
     :to (fn [m] (fwd (m :match-folded)))
     :pairs fwd                     # character -> braille, for search
     :tags tags
     # Longest output first, so multi-cell signs back-translate whole.
     :reverse {:here ~(<- (+ ,;(sort (keys back) |(> (length $0) (length $1)))))
               :to (fn [m] (back (m :match-folded)))
               :pairs back                  # braille -> character, for :to true
               :tags tags}}
    o))
