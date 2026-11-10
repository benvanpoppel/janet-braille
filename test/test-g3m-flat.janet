# The experimental no-sequencing G3M variant: lower word signs only with
# daylight; nothing joins; is, at, an written out. Checked both ways.
(import ../braille :as b)
(def t (b/load-table "tables/g3m-flat.janet"))

(def cases
  [["He was to be in it." "⡈⠦⠀⠴⠀⠖⠀⠆⠀⠔⠀⠭⠲"]
   ["in!" "⠊⠝⠖"] ["Come in!" "⡐⠤⠀⠊⠝⠖"]
   ["were--straw" "⠺⠻⠑⠤⠤⠌⠗⠁⠺"] ["well-to-do" "⠺⠇⠤⠞⠕⠤⠙"]
   ["Wow ! no" "⡺⠕⠺⠀⢖⠀⠈⠝"] ["Wow . no" "⡺⠕⠺⠀⢲⠀⠈⠝"] ["'to'" "⠄⠞⠕⠄"]
   ["It is at an end." "⡭⠀⠊⠎⠀⠁⠞⠀⠁⠝⠀⠢⠙⠲"]])

(var failures 0)
(each [print-text braille] cases
  (def got ((b/translate t print-text) :braille))
  (def back ((b/back-search t braille) :text))
  (unless (= got braille)
    (++ failures) (eprintf "forward %s: want %s got %s" print-text braille got))
  (unless (= back print-text)
    (++ failures) (eprintf "back %s: got %s" braille back)))
(if (zero? failures)
  (printf "g3m-flat: %d cases passed both ways" (length cases))
  (do (eprint failures " failed") (os/exit 1)))
