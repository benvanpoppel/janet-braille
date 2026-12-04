# braille/modules/indicators.janet - numbers and the grade 1 indicator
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

# Numbers and the grade 1 indicator, as modules. Defaults are UEB's.
#
# numbers: a rule for whole numbers (digits with . or , between them),
# which outputs the numeric indicator and the digits; and a hook that
# tags a letter straight after a number with :needs-grade-1 when it
# could be read as a digit.
#
# grade-1: a hook that puts the grade 1 indicator before every segment
# tagged :needs-grade-1, whoever tagged it, and the back rule that reads
# an indicated cell as a plain letter. Rules mark single letters that
# would otherwise read as wordsigns by tagging them too.

(import ../cells)
(import ../grammar :as g)
(import ../segments :as sg)
(import ../table :as tb)

(defn- braille [dots] (cells/utf8-encode (tb/units dots :forward)))

(def ueb-digits
  {"1" "1" "2" "12" "3" "14" "4" "145" "5" "15" "6" "124" "7" "1245"
   "8" "125" "9" "24" "0" "245" "." "256" "," "2"})

(defn numbers
  "Numbers module. opts: :sign (numeric indicator), :digits (character
  -> dots, including separators), :separators, :letters (that need a
  grade 1 indicator after a number)."
  [&opt opts]
  (def o (merge {:sign "3456" :digits ueb-digits :separators ".,"
                 :letters "abcdefghij"} (or opts {})))
  (def fwd (tabseq [[k v] :pairs (o :digits)] k (braille v)))
  (def back (tabseq [[k v] :pairs fwd] v k))
  (def sign (braille (o :sign)))
  (def digit-cells ~(+ ,;(seq [[k v] :pairs fwd :when (not (string/check-set (o :separators) k))] v)))
  (def sep-cells ~(+ ,;(seq [[k v] :pairs fwd :when (string/check-set (o :separators) k)] v)))
  (def letters (cells/utf8-decode (o :letters)))
  {:rules [{:here ~(* :d (any (+ :d (* (set ,(o :separators)) (if :d 0)))))
            :to (fn [m] (string sign ;(map |(fwd (string/from-bytes $)) (m :match-folded))))
            :tags [:number]}]
   :hooks [(fn [segs ctx]
             (def cps (ctx :cps))
             (for i 1 (length segs)
               (def seg (segs i))
               (when (and (sg/tagged? (segs (dec i)) :number)
                          (< (seg :start) (length cps))
                          (index-of (in cps (seg :start)) letters))
                 (sg/tag! seg :needs-grade-1)))
             segs)]
   :back-rules [{:here ~(* ,sign (some (+ ,digit-cells (* ,sep-cells (if ,digit-cells 0)))))
                 :to (fn [m]
                       (def cs (slice (cells/utf8-decode (m :match)) 1))
                       (string ;(map |(back (cells/utf8-encode [$])) cs)))
                 :tags [:number]}]})

(defn grade-1
  "Grade 1 indicator module. letter-of: (fn [cell-string] letter-or-nil),
  for back-translating an indicated cell. dots: the indicator (default
  UEB's, 56). number-sign: the numeric indicator, after which the
  indicator can only be this one (default UEB's, 3456; false for a
  code without one)."
  [letter-of &opt dots number-sign]
  (def ind (braille (or dots "56")))
  # The numeric indicator's last cell: where a number starts.
  (def num (unless (= number-sign false)
             (last (cells/utf8-decode (braille (or number-sign "3456"))))))
  {:hooks [(fn [segs ctx]
             # Before any capital indicator already there: UEB writes ⠰⠠.
             (each seg (filter |(sg/tagged? $ :needs-grade-1) segs)
               (sg/insert-before segs (seg :start)
                                 (sg/indicator (seg :start) ind [:indicator :grade-1])))
             segs)]
   :back-rules [{:here ~(* ,ind (? (<- (* ,(braille "6") (? ,(braille "6"))))) (<- :cell))
                 :when (fn [m] (letter-of (last (m :captures))))
                 :to (fn [m]
                       (def l (letter-of (last (m :captures))))
                       (if (= 2 (length (m :captures))) (string/ascii-upper l) l))
                 :tags [:grade-1]}
                # Straight after a number it can only be this indicator,
                # whatever longer sign the cells could also start.
                ;(if num
                   [{:here ~(* ,ind (<- :cell))
                     :when (fn [m]
                             (def cps (get-in m [:ctx :cps]))
                             (var i (dec (m :start)))
                             (while (and (>= i 0) (not= (in cps i) 0x2800) (not= (in cps i) num))
                               (-- i))
                             (and (>= i 0) (= (in cps i) num)
                                  (letter-of (last (m :captures)))))
                     :to (fn [m] (letter-of (last (m :captures))))
                     :tags [:grade-1] :priority 1}]
                   [])]})
