# braille/regex.janet - backtracking patterns, written like PEG forms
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

# Backtracking patterns, written like PEG forms.
#
# Janet's PEG commits to the first alternative that matches: in
# (* (+ "a" "ab") "c") the "ab" branch is never tried for "abc". That is
# usually what you want, but table authors often think in regular
# expressions, where alternatives and repeats backtrack. (b/re form)
# marks a form to be matched that way:
#
#   {:here "ag" :after (b/re '(* (+ "e" (* "e" (set "drs")) "ely" "ing") (! :letter)))}
#
# Forms: strings, (set "abc"), (range "az"), (* ...), (+ ...), (? x),
# (any x), (some x), (! x) (lookahead, takes nothing), (if x 0), 1 or
# :char (any character), and keywords from the table's grammar (:letter,
# :sp, :bot, :eot ...), which are matched with PEG as single units.
#
# As :before, a pattern must match a span ending exactly where the match
# starts; with backtracking that is exact, whatever the pattern.

(defn re "Mark a form as a backtracking pattern." [form] @{:regex form})
(defn re? [x] (and (dictionary? x) (has-key? x :regex)))

(defn compile
  "A matcher for a backtracking form: (fn [text pos k]) calls k with each
  end position it can reach, stopping at the first truthy result."
  [form grammar]
  (def kw-pegs @{})
  (defn kw [k]
    (or (kw-pegs k)
        (let [p (peg/compile (merge grammar {:main ~(* ,k ($))}))] (put kw-pegs k p) p)))
  (defn node [f]
    (cond
      (or (string? f) (buffer? f))
      (let [s (string f) n (length s)]
        (fn [text pos k]
          (and (<= (+ pos n) (length text))
               (= s (string/slice text pos (+ pos n)))
               (k (+ pos n)))))
      (keyword? f)
      (let [p (kw f)]
        (fn [text pos k]
          (when-let [r (peg/match p text pos)] (k (last r)))))
      (= f 1) (node :char)
      (= f 0) (fn [text pos k] (k pos))
      (indexed? f)
      (let [[op & args] f]
        (case op
          '* (let [ms (map node args)]
               (fn [text pos k]
                 (defn go [i p] (if (= i (length ms)) (k p) ((in ms i) text p |(go (inc i) $))))
                 (go 0 pos)))
          '+ (let [ms (map node args)]
               (fn [text pos k] (some |($ text pos k) ms)))
          '? (let [m (node (first args))]
               (fn [text pos k] (or (m text pos k) (k pos))))
          'any (let [m (node (first args))]
                 (fn [text pos k]
                   (defn go [p] (or (m text p |(and (> $ p) (go $))) (k p)))
                   (go pos)))
          'some (let [m (node (first args))]
                  (fn [text pos k]
                    (defn go [p] (m text p |(and (> $ p) (or (go $) (k $)))))
                    (go pos)))
          '! (let [m (node (first args))]
               (fn [text pos k] (and (not (m text pos (fn [_] true))) (k pos))))
          'if (let [m (node (first args))]
                (fn [text pos k] (and (m text pos (fn [_] true)) (k pos))))
          'set (let [cs (string (first args))]
                 (fn [text pos k]
                   (and (< pos (length text)) (string/find (string/from-bytes (in text pos)) cs)
                        (k (inc pos)))))
          'range (let [[lo hi] (string (first args))]
                   (fn [text pos k]
                     (and (< pos (length text)) (<= lo (in text pos) hi) (k (inc pos)))))
          (errorf "regex: unknown form %q" f)))
      (errorf "regex: unknown form %q" f)))
  (node form))

(defn match-at
  "The first end position the matcher reaches from pos, or nil."
  [m text pos]
  (var end nil)
  (m text pos (fn [p] (set end p) true))
  end)

(defn ends-at?
  "Does the matcher match some span of text ending exactly at pos? Tries
  starts from pos backwards, up to reach bytes, on character boundaries."
  [m text pos reach]
  (var j pos)
  (var ok false)
  (while (and (not ok) (>= j (max 0 (- pos reach))))
    (when (or (= j (length text)) (not= (band (in text j) 0xC0) 0x80))
      (when (m text j |(= $ pos)) (set ok true)))
    (-- j))
  ok)
