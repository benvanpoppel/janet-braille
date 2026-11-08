# For check-search: translate each line forward with the table, then
# back-translate that braille by search; print the result.
# usage: TABLE CORPUS [LEXICON]
(import ../braille :as b)
(def [_ path corpus lexpath] (dyn :args))
(def t (b/load-table path))
(def lexicon (when lexpath (b/read-lexicon (slurp lexpath))))
(each line (filter |(not (empty? $)) (string/split "\n" (slurp corpus)))
  (def braille ((b/translate t line) :braille))
  (def r (b/back-search t braille :lexicon lexicon))
  (print (string/replace-all "\n" " " (r :text))))
