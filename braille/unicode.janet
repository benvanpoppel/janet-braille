# braille/unicode.janet - what a character is: its name, and the extent
# of an emoji or other sequence typed as one character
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

# Characters a table has no braille for: how far one reaches (an emoji
# with a skin tone, a flag's two letters, people joined into a family
# are one), and, for an editor's describe-char, what one is called.
#
# The names come from Unicode's own files (braille/data/UnicodeData.txt
# and emoji-test.txt), searched only when a name is asked for: nothing
# is read when a table loads or translates.

(import ./cells)

# braille/data, found from this file as it loads
(def- data-dir
  (string (let [f (dyn :current-file)
                i (last (string/find-all "/" f))]
            (if i (string/slice f 0 i) "."))
          "/data/"))

(defn- data-path [file] (string data-dir file))

# ------------------------------------------------------------------
# One character as typed

(defn- joins-previous?
  "Does code point cp belong to the character before it? Variation
  selectors (U+FE0E, U+FE0F ...), skin tones, the keycap's U+20E3, and
  the tag characters of a subdivision flag."
  [cp]
  (or (<= 0xFE00 cp 0xFE0F) (<= 0xE0100 cp 0xE01EF)
      (<= 0x1F3FB cp 0x1F3FF) (= cp 0x20E3) (<= 0xE0020 cp 0xE007F)))

(defn- regional? [cp] (<= 0x1F1E6 cp 0x1F1FF))

(defn invisible?
  "Is cp something that only changes the character before it, with
  nothing to show of its own: a variation selector, a skin tone, a
  joiner (U+200D), a tag character?"
  [cp]
  (or (joins-previous? cp) (= cp 0x200D)))

(defn cluster-end
  "Where the character starting at index i of cps (code points) ends,
  taken as a reader takes it: an emoji with its skin tone or variation
  selector, people joined by U+200D, a flag's two regional letters or
  its tag characters. Exclusive."
  [cps i]
  (def n (length cps))
  (var e (inc i))
  (when (and (regional? (in cps i)) (< e n) (regional? (in cps e)))
    (++ e))
  (var more true)
  (while (and more (< e n))
    (def cp (in cps e))
    (cond
      (joins-previous? cp) (++ e)
      (and (= cp 0x200D) (< (inc e) n)) (+= e 2)
      (set more false)))
  e)

# ------------------------------------------------------------------
# Names

(var- unicode-data nil)
(var- ranges nil)

(defn- unicode-data-text []
  (or unicode-data (set unicode-data (string "\n" (slurp (data-path "UnicodeData.txt"))))))

(def- hangul-l ["G" "GG" "N" "D" "DD" "R" "M" "B" "BB" "S" "SS" "" "J" "JJ" "C" "K" "T" "P" "H"])
(def- hangul-v ["A" "AE" "YA" "YAE" "EO" "E" "YEO" "YE" "O" "WA" "WAE" "OE" "YO" "U" "WEO" "WE" "WI"
                "YU" "EU" "YI" "I"])
(def- hangul-t ["" "G" "GG" "GS" "N" "NJ" "NH" "D" "L" "LG" "LM" "LB" "LS" "LT" "LP" "LH" "M"
                "B" "BS" "S" "SS" "NG" "J" "C" "K" "T" "P" "H"])

(defn- range-name
  "The name of a code point in one of UnicodeData's ranges (CJK
  ideographs, Hangul syllables ...), or nil."
  [cp]
  (unless ranges
    (set ranges @[])
    (def text (unicode-data-text))
    (var at 0)
    (while (def i (string/find ", First>" text at))
      (def start (inc (last (string/find-all "\n" (string/slice text 0 i)))))
      (def [hex what] (string/split ";" (string/slice text start i)))
      (def j (string/find "\n" text i))
      (def k (string/find "\n" text (inc j)))
      (def last-hex (first (string/split ";" (string/slice text (inc j) k))))
      (array/push ranges [(scan-number hex 16) (scan-number last-hex 16) (string/slice what 1)])
      (set at k)))
  (when-let [[lo hi what] (find (fn [[lo hi]] (<= lo cp hi)) ranges)]
    (cond
      (string/has-prefix? "Hangul Syllable" what)
      (let [s (- cp 0xAC00)]
        (string "HANGUL SYLLABLE " (in hangul-l (div s 588)) (in hangul-v (div (% s 588) 28))
                (in hangul-t (% s 28))))
      (string/has-prefix? "CJK Ideograph" what)
      (string/format "CJK UNIFIED IDEOGRAPH-%04X" cp)
      (string/has-prefix? "Tangut Ideograph" what)
      (string/format "TANGUT IDEOGRAPH-%04X" cp)
      (string/ascii-lower what))))

(defn char-name
  "Unicode's name for code point cp, in lower case (\"latin small letter
  e with acute\"); a control character's old name (\"line feed (lf)\");
  nil if it has none."
  [cp]
  (def text (unicode-data-text))
  (def i (string/find (string/format "\n%04X;" cp) text))
  (def name
    (if i
      (let [line (string/slice text (inc i) (or (string/find "\n" text (inc i)) -1))
            fields (string/split ";" line)
            name (in fields 1)]
        (cond
          # The first or last of a range (U+AC00): named as the range is
          (or (string/has-suffix? ", First>" name) (string/has-suffix? ", Last>" name))
          (range-name cp)
          (string/has-prefix? "<" name)
          (let [old (get fields 10 "")] (if (empty? old) (string/slice name 1 -2) old))
          name))
      (range-name cp)))
  (when name (string/ascii-lower name)))

(var- emoji-names nil)
(var- longest-emoji 0)

(defn- emoji-table []
  (unless emoji-names
    (set emoji-names @{})
    (each line (string/split "\n" (slurp (data-path "emoji-test.txt")))
      (unless (or (empty? line) (string/has-prefix? "#" line))
        (when-let [semi (string/find ";" line)
                   hash (string/find "#" line semi)]
          (def cps (map |(scan-number $ 16)
                        (filter |(not (empty? $)) (string/split " " (string/trim (string/slice line 0 semi))))))
          # "# 😀 E1.0 grinning face": the name follows the version
          (def note (string/trim (string/slice line (inc hash))))
          (def name (if-let [m (peg/match ~(* (thru (* "E" (some (range "09")) "." (some (range "09")) " ")) (<- (any 1))) note)]
                      (first m) note))
          (when (> (length cps) longest-emoji) (set longest-emoji (length cps)))
          (def k (cells/utf8-encode cps))
          (unless (emoji-names k) (put emoji-names k name))))))
  emoji-names)

(defn describe
  "What is at index i of cps (code points, a line): [start end name],
  end exclusive. An emoji, however many characters it takes, by its
  emoji name (\"thumbs up: medium skin tone\"), the line read from its
  start, longest first, so the cursor on a skin tone names the whole;
  anything else by its own name. Nil past the end."
  [cps i]
  (when (< i (length cps))
    (def names (emoji-table))
    (defn longest-at [s]
      (var found nil)
      (loop [e :down-to [(min (length cps) (+ s longest-emoji)) (inc s)] :while (nil? found)]
        (when-let [name (names (cells/utf8-encode (array/slice cps s e)))]
          (set found [s e name])))
      found)
    (var s 0)
    (var result nil)
    (while (and (nil? result) (<= s i))
      (if-let [hit (longest-at s)]
        (do (when (> (hit 1) i) (set result hit))
          (set s (hit 1)))
        (++ s)))
    (or result [i (inc i) (or (char-name (in cps i)) "unnamed")])))
