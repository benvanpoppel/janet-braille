# Write en-g3m.ctb's rules for short forms before -able, -ably, -ability
# and -abilities (or the same with i), from the G3M table's able-rules,
# so the two tables say the same thing:
#
#   janet tables/g3m/make-able-ctb.janet > able-rules.ctb
#
# Each rule is a liblouis `match`: what may come before the short form
# (the start of a word, a letter, or one of its prefixes), the short form
# with its a or i, then b and le, ly or ilit.

(import ../../braille :as b)
(import ../g3m :as g3m)

(defn- either-case
  "A liblouis pattern for s in either case: [aA][bB]..."
  [s]
  (string ;(map |(let [c (string/from-bytes $)]
                   (string "[" c (string/ascii-upper c) "]")) s)))

(defn- prefixes
  "A pre-pattern for a word starting with one of ps (\"\" for none)."
  [ps]
  (def some (filter |(not (empty? $)) ps))
  (cond
    (empty? some) "^|!%a"
    (string "(^|!%a)(" (string/join (map either-case some) "|") ")"
            (if (index-of "" ps) "?" ""))))

(defn- pre-pattern [sn]
  (cond
    (sn :before) (string/join (map either-case (sn :before)) "|")
    (sn :word-starts) (prefixes (sn :word-starts))
    (= (sn :at) :word-start) "^|!%a"
    (= (sn :at) :not-start) "%a"
    "-"))

(def post "[bB]([lL][eEyY]|[iI][lL][iI][tT])")

(def seen @{})
(each r g3m/able-rules
  (def sn (r :sign))
  (def line (string/format "match %s %s %s %s" (pre-pattern sn) (sn :here) post (sn :to)))
  (unless (seen line)
    (put seen line true)
    (print line)))
