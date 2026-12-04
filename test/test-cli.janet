# test/test-cli.janet - tests: the command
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

# The command-line front end: bin/braille, as a pipe and with files.
(var failures 0)
(defn run [input & args]
  (def p (os/spawn ["janet" "bin/braille" ;args] :p {:in :pipe :out :pipe :err :pipe}))
  (when input (:write (p :in) input))
  (:close (p :in))
  (def out (string (or (:read (p :out) :all) "")))
  (def err (string (or (:read (p :err) :all) "")))
  [(os/proc-wait p) out err])
(defn check [what got want]
  (unless (deep= got want) (++ failures) (eprintf "FAIL %s\n  want %q\n  got  %q" what want got)))

(check "pipe" (run "The cat.\n") [0 "⠠⠮⠀⠉⠁⠞⠲\n" ""])
(check "lines kept" (run "a\n\ni") [0 "⠁\n\n⠊" ""])
(check "back" (run "⠠⠮⠀⠉⠁⠞⠲\n" "-b") [0 "The cat.\n" ""])
(check "g3m" (run "she is a dog\n" "-t" "g3m") [0 "⠈⠩⠒⠁⠀⠙⠕⠛\n" ""])
(check "g3m back" (run "⠈⠩⠒⠁⠀⠙⠕⠛\n" "--table" "g3m" "--back") [0 "she is a dog\n" ""])
# A word in the list given: a short form drops -able's a or -ible's i
# alike, so a word not in it (lovable, lovible: ⠸⠇⠘) could read either way.
(check "g3m back, own words" (run "⠙⠏⠘\n" "-t" "g3m" "-b" "-w" "test/data/words-20k.txt") [0 "dependable\n" ""])
(check "g3m back, no words" (run "⠸⠇⠘\n" "-t" "g3m" "-b" "-w" "none") [0 "loveble\n" ""])
(def dir (or (os/getenv "TMPDIR") "/tmp"))
(def in-file (string dir "/braille-cli-in.txt"))
(def out-file (string dir "/braille-cli-out.txt"))
(spit in-file "The cat.\n")
(check "files" (run nil "-i" in-file "-o" out-file) [0 "" ""])
(check "file written" (slurp out-file) @"⠠⠮⠀⠉⠁⠞⠲\n")
(check "bad table" (first (run "" "-t" "nope")) 1)
(check "list" (run nil "--list") [0 "g3m\ng3m-flat\ng3m-verbatim\nueb-g2\nueb-g2-g3m\n" ""])
(os/rm in-file) (os/rm out-file)
(if (zero? failures) (print "cli: all passed") (do (eprint failures " failed") (os/exit 1)))
