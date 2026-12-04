# braille/cells.janet - cells, Unicode braille, dot notation and UTF-8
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

# Cells: dot patterns, Unicode braille and dot notation.
#
# A cell is an integer, bit 0 = dot 1 ... bit 7 = dot 8, the same as
# BRLAPI, liblouis's dotsIO and Dot's cells module. A blank cell is 0.

(def- dot-names "123456789abcdef")

(defn dots
  "Cell from dot numbers: (dots \"145\") -> 0x19. \"0\" is blank.
  As in liblouis, 9 and a-f are virtual dots 9-15 (bits 8-14): they
  never reach a display, but let rules tell apart cells that look alike."
  [s]
  (var m 0)
  (each c s
    (unless (= c (chr "0"))
      (def d (string/find (string/from-bytes c) dot-names))
      (assert d (string "bad dot number in " s))
      (set m (bor m (blshift 1 d)))))
  m)

(defn dots->string
  "Dot numbers for a cell: 0x19 -> \"145\", 0 -> \"0\"."
  [m]
  (def out @"")
  (for d 0 15
    (unless (zero? (band m (blshift 1 d)))
      (buffer/push-byte out (in dot-names d))))
  (if (empty? out) "0" (string out)))

(defn real "The cell without virtual dots." [m] (band m 0xFF))

(defn parse-cells
  "Cells from liblouis dot notation: \"1-145-0\" -> @[0x01 0x19 0x00]."
  [s]
  (map dots (string/split "-" s)))

(defn cells->string
  "Dot notation for cells: @[1 25] -> \"1-145\"."
  [cs]
  (string/join (map dots->string cs) "-"))

(defn cell->cp [m] (+ 0x2800 (band m 0xFF)))

# Cells with virtual dots (9, a-f) can't be Unicode braille. As output
# units they become markers: code points U+F0000 plus the whole dot
# pattern, in a private-use plane. Passes can match and rewrite them like
# any other unit, and translation strips them at the end (keeping a cell's
# real dots, if it has any).
(def marker-base 0xF0000)

(defn unit
  "The output unit for a cell: Unicode braille, or a marker if the cell
  has virtual dots."
  [m]
  (if (zero? (band m 0x7F00)) (+ 0x2800 (band m 0xFF)) (+ marker-base m)))

(defn marker? "Is code point u a marker?" [u] (>= u marker-base))

(defn unit->cell
  "The cell for an output unit (braille or marker), or nil."
  [u]
  (cond (marker? u) (- u marker-base)
        (<= 0x2800 u 0x28FF) (- u 0x2800)))

(defn units-of
  "Output units for dot notation, keeping virtual dots as markers:
  (units-of \"9-1-19\")."
  [s]
  (map unit (parse-cells s)))
(defn cp->cell "Cell for a Unicode braille code point, or nil." [cp]
  (when (<= 0x2800 cp 0x28FF) (- cp 0x2800)))

# ------------------------------------------------------------------
# UTF-8 <-> code points, so the library needs nothing native.

(defn utf8-decode
  "Code points of a UTF-8 string. Bad bytes become U+FFFD."
  [s]
  (def out @[])
  (def n (length s))
  (var i 0)
  (while (< i n)
    (def b (in s i))
    (def [len init]
      (cond
        (< b 0x80) [1 b]
        (= (band b 0xE0) 0xC0) [2 (band b 0x1F)]
        (= (band b 0xF0) 0xE0) [3 (band b 0x0F)]
        (= (band b 0xF8) 0xF0) [4 (band b 0x07)]
        [1 nil]))
    (if (or (nil? init) (> (+ i len) n))
      (do (array/push out 0xFFFD) (++ i))
      (do
        (var cp init)
        (var ok true)
        (for k 1 len
          (def c (in s (+ i k)))
          (if (= (band c 0xC0) 0x80)
            (set cp (bor (blshift cp 6) (band c 0x3F)))
            (set ok false)))
        (array/push out (if ok cp 0xFFFD))
        (+= i (if ok len 1)))))
  out)

(defn utf8-push
  "Append code point cp to buffer b as UTF-8."
  [b cp]
  (cond
    (< cp 0x80) (buffer/push-byte b cp)
    (< cp 0x800) (buffer/push-byte b (bor 0xC0 (brshift cp 6)) (bor 0x80 (band cp 0x3F)))
    (< cp 0x10000) (buffer/push-byte b (bor 0xE0 (brshift cp 12))
                                     (bor 0x80 (band (brshift cp 6) 0x3F))
                                     (bor 0x80 (band cp 0x3F)))
    (buffer/push-byte b (bor 0xF0 (brshift cp 18))
                      (bor 0x80 (band (brshift cp 12) 0x3F))
                      (bor 0x80 (band (brshift cp 6) 0x3F))
                      (bor 0x80 (band cp 0x3F))))
  b)

(defn utf8-encode
  "UTF-8 string from code points."
  [cps]
  (def b @"")
  (each cp cps (utf8-push b cp))
  (string b))

(defn cells->unicode "Unicode braille string for cells." [cs]
  (utf8-encode (map cell->cp cs)))

(defn unicode->cells
  "Cells for a string of Unicode braille. Other characters are an error
  unless `other` is given, which is then used for them."
  [s &opt other]
  (map |(or (cp->cell $)
            (if (nil? other) (errorf "not braille: U+%04X" $) other))
       (utf8-decode s)))

(defn braille
  "Unicode braille for dot notation: (braille \"1-12\") -> \"⠁⠃\". Virtual
  dots make markers, as in units-of."
  [dots]
  (utf8-encode (units-of dots)))
