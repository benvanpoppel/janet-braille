# Words a table writes the same way: braille that can't be read back
# without knowing which word is meant. usage: TABLE WORDLIST
(import ../braille :as b)
(def [_ path words] (dyn :args))
(def t (b/load-table path))
(def by @{})
(each w (filter |(not (empty? $)) (string/split "\n" (slurp words)))
  (def br ((b/translate t w) :braille))
  (array/push (or (by br) (do (def a @[]) (put by br a) a)) w))
(def groups (sort (filter |(> (length $) 1) (values by)) (fn [a b] (< (string/join a) (string/join b)))))
(each g groups (print ((b/translate t (first g)) :braille) "\t" (string/join g " ")))
(eprintf "%d words, %d written alike in %d groups" (length (string/split "\n" (slurp words))) (sum (map length groups)) (length groups))
