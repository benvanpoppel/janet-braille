# braille/tables/g3m-flat.janet - G3M without sequencing (experimental)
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

# G3M without sequencing (experimental): no sign joins another word.
# Lower word signs stand only with a space or the line's edge on both
# sides, and is, at and an are written out. Everything else is G3M's,
# built by g3m.janet's make-table, so the two can't drift apart.
#
# G3M's settings are this table's too, set apart from G3M's own: each
# table loaded has its own copy of g3m.janet.

(import ./g3m :prefix "" :export true)

(def table (make-table :sequencing false))
