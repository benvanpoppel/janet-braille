# US computer braille (8 dots): one cell per character, nothing else.
# A single char-map rule does it, both ways.

(import ../braille :as b)

(def chars
  "Printable ASCII -> cells, as liblouis's en-us-comp8-ext.utb has them."
  (do
    (def here (dyn :current-file))
    (def dir (if-let [i (last (string/find-all "/" here))] (string/slice here 0 i) "."))
    (parse (slurp (string dir "/comp8-data.txt")))))

(def table
  (b/table
    :name "Computer braille"
    :rules [(b/char-map chars :tags [:char])
            # Braille in the text stays as it is.
            {:here :cell :to (fn [m] (m :match)) :tags [:braille]}]
    # Outside ASCII: show the code point, as \x4e2d.
    :undefined (fn [m]
                 (def hex (string/format "\\x%04x" (first (b/cells/utf8-decode (m :match)))))
                 (string ;(map |(get chars (string/from-bytes $)) hex)))))
