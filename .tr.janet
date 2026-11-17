(import ./braille :as b)
(def t (b/load-table "tables/g3m.janet"))
(loop [line :iterate (file/read stdin :line)]
  (print ((b/translate t (string/trimr line "\n")) :braille)))
