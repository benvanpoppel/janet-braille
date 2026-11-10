# G3M's verbatim layer: one cell per character, both ways.
(import ../braille :as b)
(def t (b/load-table "tables/g3m-verbatim.janet"))

(def cases
  [["Hello, World!" "⡓⠑⠇⠇⠕⠂⠀⡺⠕⠗⠇⠙⠖"]
   ["https://example.com/a?b=1&c=2" "⠓⠞⠞⠏⠎⠒⣌⣌⠑⠭⠁⠍⠏⠇⠑⠲⠉⠕⠍⣌⠁⢦⠃⣶⢁⣯⠉⣶⢃"]
   ["if (x > 5) { y[i] = \"z\"; }" "⠊⠋⠀⢆⠭⠀⡢⠀⢑⡰⠀⣏⠀⠽⣦⠊⣴⠀⣶⠀⠶⠵⠶⠆⠀⣹"]
   ["Ben_van-Poppel@gmail.com" "⡃⠑⠝⣤⠧⠁⠝⠤⡏⠕⠏⠏⠑⠇⣁⠛⠍⠁⠊⠇⠲⠉⠕⠍"]
   # nothing contracts: and, the, ing, -ation
   ["and the singing nation" "⠁⠝⠙⠀⠞⠓⠑⠀⠎⠊⠝⠛⠊⠝⠛⠀⠝⠁⠞⠊⠕⠝"]
   # ? is plain only after a letter or digit, and not before one; ⠦
   # starting a word is “
   ["“Hi?” a?b x ? y (q?) x?1" "⠦⡓⠊⠦⠴⠀⠁⢦⠃⠀⠭⠀⢦⠀⠽⠀⢆⠟⠦⡰⠀⠭⢦⢁"]
   ["regex (?:a|b)?" "⠗⠑⠛⠑⠭⠀⢆⢦⠒⠁⢸⠃⡰⢦"]
   ["--“there” “_You_”" "⠤⠤⠦⠞⠓⠑⠗⠑⠴⠀⠦⣤⡽⠕⠥⣤⠴"]])

(var failures 0)
(defn check [what got want]
  (unless (= got want) (++ failures) (eprintf "%s: want %j got %j" what want got)))
(each [print-text braille] cases
  (check (string "forward " print-text) ((b/translate t print-text) :braille) braille)
  (check (string "back " braille) ((b/back-translate t braille) :text) print-text))
# Every printable ASCII character, one cell each but the backtick (⠈⢀,
# two cells in §2), and back.
(def ascii (string/from-bytes ;(range 33 127)))
(def br ((b/translate t ascii) :braille))
(check "one cell per ASCII character" (length (b/cells/utf8-decode br)) (inc (length ascii)))
(check "ASCII back" ((b/back-translate t br) :text) ascii)
# — is two hyphens' cells: it reads back as --, so code reads back exactly.
(check "— forward" ((b/translate t "a—b") :braille) "⠁⠤⠤⠃")
(check "-- back" ((b/back-translate t "⠁⠤⠤⠃") :text) "a--b")
(if (zero? failures)
  (printf "g3m-verbatim: %d cases and ASCII passed both ways" (length cases))
  (do (eprint failures " failed") (os/exit 1)))
