(declare-project
  :name "braille"
  :description "Braille translation in Janet, with tables that are Janet data."
  :version "0.3.0")

(declare-source :source ["braille.janet" "braille" "tables" "data"])

(declare-binscript :main "bin/braille")
