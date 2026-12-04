# project.janet - the package, for jpm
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

(declare-project
  :name "braille"
  :description "Braille translation in Janet, with tables that are Janet data."
  :license "GPL-3.0-or-later"
  :version "0.3.0")

# The tables and the word list are inside braille/, so nothing but
# braille.janet and braille/ goes in Janet's module folder.
(declare-source :source ["braille.janet" "braille"])

(declare-binscript :main "bin/braille")
