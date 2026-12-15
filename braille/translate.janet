# braille/translate.janet - running a table over text, in either
# direction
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

# Running a table over text.
#
# Translation works the same in both directions. At each position every
# rule is tried; of those whose :here matches and whose position,
# contexts, guards and :when pass, the best (see table/rank: :priority,
# then the longest match) makes a segment:
#
#   @{:start :end   code point range of the input it covers
#     :out          its output, as code points
#     :tags         the rule's tags
#     :rule :m}     the rule and its match
#
# Hooks then see the whole list of segments and may add, remove or
# change them; indicators are usually inserted as segments that cover
# nothing (:start = :end) just before what they mark. Last, the segments
# are joined into the output and its position maps.

(import ./cells)
(import ./unicode)
(import ./grammar :as g)
(import ./table :as tb)
(import ./regex)

(defn- byte->cp [s]
  # For each byte offset (and the end), the index of its code point.
  (def out (array/new (inc (length s))))
  (var i -1)
  (each b s
    (unless (= (band b 0xC0) 0x80) (++ i))
    (array/push out i))
  (array/push out (inc i))
  out)

(defn- cp->byte [s]
  # For each code point index (and the end), its byte offset.
  (def out @[])
  (eachp [i b] s
    (unless (= (band b 0xC0) 0x80) (array/push out i)))
  (array/push out (length s))
  out)

(defn- side-ok? [d ctx kind which pos]
  # which is :bow or :eow; pos a byte offset.
  (case kind
    nil true
    :boundary (truthy? (peg/match (d which) (ctx :matched) pos))
    :word (not (peg/match (d which) (ctx :matched) pos))))

(defn- before-ok? [ctx r s]
  # Does r's :before match a span ending exactly at byte s?
  (def text (ctx :matched))
  (def reach (get-in ctx [:table :reach] 64))
  (var j s)
  (var ok false)
  (while (and (not ok) (>= j (max 0 (- s reach))))
    (when (or (= j (length text)) (not= (band (in text j) 0xC0) 0x80))
      (when-let [res (peg/match (r :before-peg) text j)]
        (when (= (last res) s) (set ok true))))
    (-- j))
  ok)

(defn- output-units [r m dir]
  (if (r :units) (r :units)
    (let [v ((r :to) m)] (when v (tb/units v dir)))))

(defn- default-guard [m]
  # Modes: no contractions anywhere, or not in the word at the cursor,
  # or not over the characters a caller marks {:uncontracted spans}.
  (def ctx (m :ctx))
  (def tags (get m :tags []))
  (def contraction (index-of :contraction tags))
  (and
    (not (and contraction
              (or (index-of :no-contractions (ctx :modes))
                  (when-let [cw (ctx :cursor-word)]
                    (and (< (m :start) (cw 1)) (> (m :end) (cw 0)))))))
    # Not every table tags its contractions, but every contraction
    # writes more than one character: so none of those may touch a
    # marked character, except a run of letters written as letters.
    (not (when-let [u (ctx :uncontracted)]
           (and (> (- (m :end) (m :start)) 1)
                (not (index-of :letters tags))
                (some |(in u $) (range (m :start) (m :end))))))))

(defn- make-check [d]
  # Called from the PEG for each rule whose :here (and :after) matched.
  # Runs the cheap checks and :when; output is made later, for the
  # winner only.
  (def rules (d :rules))
  (def guards [default-guard ;(d :guards)])
  (fn [i s caps e]
    (def ctx (dyn :braille/ctx))
    (def r (in rules i))
    (def matched (ctx :matched))
    # How far back a :before pattern may start, in bytes
    (def reach (get-in ctx [:table :reach] 64))
    # A match must end on a character boundary: PEG's set and range work
    # on bytes, and one taking part of a character would cover no whole
    # character, so translation would never move past it.
    (when (and (> e s)
               (or (= e (length matched)) (not= 0x80 (band (in matched e) 0xC0))))
      (def cs (g/cp-index ctx s))
      (def ce (g/cp-index ctx e))
      (def [bk ak] (tb/positions (get r :at :anywhere)))
      (when (and (side-ok? d ctx bk :bow s)
                 (side-ok? d ctx ak :eow e)
                 (or (nil? (r :before-peg)) (before-ok? ctx r s))
                 (or (nil? (r :before-re))
                     (regex/ends-at? (r :before-re) (ctx :context-text) s reach))
                 (or (nil? (r :after-re)) (regex/match-at (r :after-re) (ctx :context-text) e))
                 (all (fn [[re neg]]
                        (not= neg (truthy? (regex/ends-at? re (ctx :context-text) s reach))))
                      (r :before-res))
                 (all (fn [[re neg]] (not= neg (truthy? (regex/match-at re (ctx :context-text) e))))
                      (r :after-res)))
        (def m @{:text (ctx :text) :start cs :end ce
                 :match (cells/utf8-encode (slice (ctx :orig-cps) cs ce))
                 :match-folded (string/slice (ctx :matched) s e)
                 :end-byte e :captures caps :rule r :tags (get r :tags []) :ctx ctx})
        (when (and (all |($ m) guards)
                   (or (nil? (r :at-check)) ((r :at-check) m))
                   (or (nil? (r :when)) ((r :when) m)))
          m)))))

# ------------------------------------------------------------------
# Matching at a position. These are also for rules and hooks to call:
# a :when can ask what would match after it, before deciding.

(defn candidates
  "Every match at code point index pos of the text in ctx (or in match
  m's text), best first. Outputs aren't made yet. Inside a :when, this
  looks ahead; lookahead nests up to the table's :max-depth (default 4),
  past which it returns an empty list. The matches are remembered for
  the position and handed out again, so read them but don't change
  them."
  [ctx-or-m pos]
  (def ctx (get ctx-or-m :ctx ctx-or-m))
  (def d (ctx :dirtable))
  (def depth (get ctx :depth 0))
  (def len (length (ctx :matched)))
  (def bpos (get (ctx :c2b) pos len))
  (def cache (ctx :candidates))
  (cond
    (or (>= bpos len) (> depth (get-in ctx [:table :max-depth] 4)))
    (do (put ctx :cut (inc (get ctx :cut 0))) @[])
    # The same position asked again (the main loop after a lookahead, or
    # two lookaheads): the same answer, unless working it out ran into
    # the lookahead limit, when a shallower call might see further.
    (and cache (cache pos)) (cache pos)
    (do
      (def cut (get ctx :cut 0))
      (put ctx :depth (inc depth))
      (def ms (try
                (with-dyns [:braille/ctx ctx :braille/check (d :check)]
                  ((d :find) (ctx :matched) bpos (d :check)))
                ([err f] (put ctx :depth depth) (propagate err f))))
      (put ctx :depth depth)
      (def ms (or ms @[]))
      (sort-by tb/rank ms)
      (reverse! ms)
      (when (and cache (= cut (get ctx :cut 0))) (put cache pos ms))
      ms)))

(defn- realise [m dir]
  # Make a match's output. nil if its :to declines.
  (def r (m :rule))
  (when (r :units) (put m :out (r :units)) (break m))
  (def to (r :to))
  (def v (cond (function? to) (to m) to))
  (cond
    (= v false) nil
    (nil? v) (do (put m :out @[]) m)
    # Written out through the character maps
    (= v true)
    (let [t (get-in m [:ctx :table])
          text (m :match-folded)
          p (tb/plain (t :rules) text dir)]
      (when p (put m :out (cells/utf8-decode p)) m))
    (and (dictionary? v) (v :segments)) (do (put m :segments (v :segments)) m)
    (let [[us mt] (tb/units+tags v dir)]
      (put m :out us)
      (when mt (put m :tags (tuple ;(get m :tags []) ;mt)))
      m)))

(defn match-at
  "The match that wins at code point index pos, with its output; nil if
  no rule matches."
  [ctx-or-m pos]
  (def ctx (get ctx-or-m :ctx ctx-or-m))
  (find |(realise $ (ctx :dir)) (candidates ctx pos)))

(defn next-match
  "What would win straight after match m, if m wins."
  [m]
  (match-at m (m :end)))

(defn following
  "Up to n (default 1) matches that would follow m, in turn."
  [m &opt n]
  (def out @[])
  (var cur m)
  (while (and cur (< (length out) (or n 1)))
    (set cur (next-match cur))
    (when cur (array/push out cur)))
  out)

(defn sub
  "Translate code points start to end of m's text as their own run, in
  the full text's context, for a :to that builds output from parts.
  Returns {:segments ...}, which a :to may return as its output so the
  parts keep their positions."
  [m start end]
  (def ctx (m :ctx))
  (def segs @[])
  (var pos start)
  (while (< pos end)
    (def x (find |(and (<= ($ :end) end) (realise $ (ctx :dir))) (candidates ctx pos)))
    (if x
      (do (if (x :segments)
            (array/concat segs (x :segments))
            (array/push segs @{:start (x :start) :end (x :end) :out (x :out)
                               :tags (x :tags) :rule (x :rule) :m x}))
        (set pos (x :end)))
      (let [u ((ctx :undefined-fn) pos)]
        (array/push segs u)
        (set pos (max (inc pos) (u :end))))))
  {:segments segs})

(defn- undefined [d ctx cs ce]
  (def m @{:text (ctx :text) :start cs :end ce :ctx ctx :tags [:undefined]
           :match (cells/utf8-encode (slice (ctx :orig-cps) cs ce))})
  (def out (if-let [f (d :undefined)]
             (tb/units (f m) (d :dir))
             (slice (ctx :orig-cps) cs ce)))
  @{:start cs :end ce :out out :tags [:undefined] :m m})

(defn- compact-cells
  "The compact form of code points cps: each as ⢥ and then its value in
  three bytes, high first, each byte the cell of that number (byte |
  U+2800), so a zero byte is a blank cell and the value always ends
  three cells on (é ⢥⠀⠀⣩, 🎉 ⢥⠁⣳⢉)."
  [cps]
  (def out @[])
  (each cp cps
    (array/push out 0x28A5)
    (each shift [16 8 0]
      (array/push out (bor 0x2800 (band (brshift cp shift) 0xFF)))))
  out)

(defn- undefined-at
  "The segment for a character no rule writes, at code point cs. With
  the mode {:unhandled ...} (forward): :mark, the full cell ⣿; :omit,
  nothing; :compact, ⢥ and its value in three cells (see
  compact-cells); each for
  the whole character as typed (an emoji with its skin tone, a flag:
  unicode/cluster-end). A variation selector or skin tone left on its
  own, after a character the table writes, is dropped by :mark and
  :omit. Otherwise (:code, or no mode) the table's own :undefined."
  [d ctx cs]
  (def mode (ctx :unhandled))
  (if (or (nil? mode) (= mode :code))
    (undefined d ctx cs (inc cs))
    (let [orig (ctx :orig-cps)
          ce (unicode/cluster-end orig cs)
          cps (slice orig cs ce)
          m @{:text (ctx :text) :start cs :end ce :ctx ctx :tags [:undefined]
              :match (cells/utf8-encode cps)}
          out (case mode
                :compact (compact-cells cps)
                :omit @[]
                (if (all unicode/invisible? cps) @[] @[0x28FF]))]
      @{:start cs :end ce :out out :tags [:undefined] :m m})))

(defn- join [segs n]
  # Segments -> output units and position maps.
  (def out @[])
  (def in-pos @[])
  (def out-pos (array/new-filled n nil))
  (each sg segs
    (def first-unit (length out))
    (def src (min (sg :start) (max 0 (dec n))))
    (each u (sg :out) (array/push out u) (array/push in-pos src))
    # Every character a segment covers maps to where its output starts,
    # or to an indicator written just before it.
    (def s (sg :start))
    (when (and (< s n) (nil? (in out-pos s))) (put out-pos s first-unit))
    (for c (inc s) (sg :end)
      (when (and (< c n) (nil? (in out-pos c))) (put out-pos c (in out-pos s)))))
  (var next-val (length out))
  (loop [i :down-to [(dec n) 0]]
    (if (nil? (in out-pos i)) (put out-pos i next-val) (set next-val (in out-pos i))))
  [out in-pos out-pos])

(defn- positions-from
  "Output positions (each input character's first unit) from input
  positions, after passes have moved things."
  [in-pos n nout]
  (def op (array/new-filled n nil))
  (eachp [u c] in-pos (when (and (< c n) (nil? (in op c))) (put op c u)))
  # A character with no unit of its own (inside a contraction, or a space
  # a pass removed) maps where the one before it does.
  (var prev 0)
  (for i 0 n
    (if (nil? (in op i)) (put op i (min prev nout)) (set prev (in op i))))
  op)

(defn- word-around [cps i word?]
  (var s i) (var e i)
  (while (and (> s 0) (word? (in cps (dec s)))) (-- s))
  (while (and (< e (length cps)) (word? (in cps e))) (++ e))
  [s e])

(defn run
  "Translate text with table t in direction dir (:forward or :back).
  Returns @{:output :units :input-pos :output-pos :segments :cursor}."
  [t dir text &opt cursor modes emphasis]
  (def d (t dir))
  (def orig (if (bytes? text) (cells/utf8-decode text) text))
  # Rules match folded text: print with :fold (lower case), braille with
  # :back-fold (dot 7 off, for codes whose capitals are a dot); hooks
  # see the original in :orig-cps.
  (def fold (if (= dir :forward) (t :fold) (t :back-fold)))
  # A back fold sees where it is: (fn [cp i cps]).
  (def cps (cond (nil? fold) orig
                 (= dir :forward) (map fold orig)
                 (seq [[i c] :pairs orig] (fold c i orig))))
  (def matched (cells/utf8-encode cps))
  (def word? (or (t (if (= dir :forward) :word-cp? :back-word-cp?))
                 (if (= dir :forward) g/letter-cp?
                   |(and (g/braille-cp? $) (not= $ 0x2800)))))
  (def n (length cps))
  (def ctx @{:table t :dir dir :text (cells/utf8-encode orig) :orig-cps orig
             :cps cps :matched matched :b2c (byte->cp matched)
             # What :before/:after patterns see: the folded text, or with
             # :contexts :original, the text as written (same byte layout
             # when folding keeps each character's length).
             :context-text (if (= (t :contexts) :original)
                             # the folded text, but with case as written
                             (let [o (cells/utf8-encode (map (fn [a c] (if (= (g/lower-cp a) c) a c)) orig cps))]
                               (if (= (length o) (length matched)) o matched))
                             matched)
             :modes (or modes []) :cursor cursor :word-cp? word?
             # emphasis: [start end] code-point spans the caller marks
             # (see braille/modules/emphasis); per code point, emphasised?
             :emphasis (when (and emphasis (not (empty? emphasis)))
                         (let [a (array/new-filled n false)]
                           (each [s e] emphasis (for i (max 0 s) (min n e) (put a i true)))
                           a))})
  (when (and cursor (index-of :compbrl-at-cursor (ctx :modes)) (> n 0))
    (put ctx :cursor-word (word-around cps (min cursor (dec n)) word?)))
  # {:uncontracted [[start end] ...]} among the modes: code point spans
  # written without contractions (what a braille writer chose to spell
  # out). Forward only.
  (when (= dir :forward)
    (when-let [u (find |(and (dictionary? $) ($ :uncontracted)) (ctx :modes))]
      (def a (array/new-filled n false))
      (each [s e] (u :uncontracted) (for i (max 0 s) (min n e) (put a i true)))
      (put ctx :uncontracted a)))
  (unless (d :check) (put d :check (make-check d)))
  (put ctx :dirtable d)
  (put ctx :candidates @{})
  (put ctx :c2b (cp->byte matched))
  # {:unhandled :mark} (or :omit, :compact, :code) among the modes: how
  # a character no rule writes is shown (see undefined-at). Forward only.
  (when (= dir :forward)
    (when-let [u (find |(and (dictionary? $) (has-key? $ :unhandled)) (ctx :modes))]
      (put ctx :unhandled (u :unhandled))))
  (put ctx :undefined-fn (fn [cs] (undefined-at d ctx cs)))
  (def segs @[])
  (var pos 0)
  (while (< pos n)
    (if-let [m (match-at ctx pos)]
      (do (if (m :segments)
            (array/concat segs (m :segments))
            (array/push segs @{:start (m :start) :end (m :end) :out (m :out)
                               :tags (m :tags) :rule (m :rule) :m m}))
        (set pos (m :end)))
      (let [u (undefined-at d ctx pos)]
        (array/push segs u)
        (set pos (max (inc pos) (u :end))))))
  (put ctx :segments segs)
  (var segs segs)
  (each h (d :hooks)
    (def r (h segs ctx))
    (when (indexed? r) (set segs r)))
  (var [out in-pos out-pos] (join segs n))
  (when (and (= dir :forward)
             (or (not (empty? (get t :pass-tables [])))
                 (and (not (t :keep-markers)) (some cells/marker? out))))
    # Output passes: each rewrites the output, and its own position map is
    # composed with the one so far.
    (each pt (get t :pass-tables [])
      (def r (run pt :forward (cells/utf8-encode out)))
      (set in-pos (map |(get in-pos $ (if (empty? in-pos) 0 (last in-pos))) (r :input-pos)))
      (set out (r :units)))
    (unless (t :keep-markers)
      (def keep @[])
      (def kpos @[])
      (eachp [i u] out
        (def c (if (cells/marker? u)
                 (let [real (band (cells/unit->cell u) 0xFF)] (when (pos? real) (cells/cell->cp real)))
                 u))
        (when c (array/push keep c) (array/push kpos (in in-pos i))))
      (set out keep)
      (set in-pos kpos))
    (set out-pos (positions-from in-pos n (length out))))
  (def res @{:output (cells/utf8-encode out) :units out
             :input-pos in-pos :output-pos out-pos :segments segs :ctx ctx})
  # A cursor past the last character is past the last cell.
  (when cursor (put res :cursor (get out-pos cursor (length out))))
  res)
