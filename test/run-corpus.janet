# For check.py: translate each line of CORPUS with the table module at
# TABLE; print braille TAB back-translation.
(import ../braille :as b)
(def [_ path corpus] (dyn :args))
(def t (b/load-table path))
(each line (string/split "\n" (slurp corpus))
  (unless (empty? line)
    (def r (try (b/translate t line) ([e] (eprint line ": " e) @{:braille "ERROR"})))
    (def back (try ((b/back-translate t (r :braille)) :text) ([e] "ERROR")))
    (print (r :braille) "\t" (string/replace-all "\t" " " back))))
