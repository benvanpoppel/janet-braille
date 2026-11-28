# janet-braille: install it for Dot, in your Dot folder, with no sudo.
#
#   make install     the library, its tables and word lists in
#                    ~/.dot.d/janet, where Dot looks for modules first,
#                    and the braille command in ~/.dot.d/bin
#   make uninstall   take them out again
#
# DOT_HOME sets another Dot folder. To install for every Janet program
# on the machine instead, use jpm install (as root if need be).

DOT_HOME ?= $(HOME)/.dot.d
DEST = $(DOT_HOME)/janet
BIN = $(DOT_HOME)/bin

install:
	mkdir -p $(DEST)/bin $(BIN)
	rm -rf $(DEST)/braille $(DEST)/tables $(DEST)/data
	cp braille.janet $(DEST)/
	cp -R braille tables data $(DEST)/
	cp bin/braille $(DEST)/bin/braille
	printf '#!/bin/sh\nexec janet "%s/bin/braille" "$$@"\n' "$(DEST)" > $(BIN)/braille
	chmod 755 $(BIN)/braille

uninstall:
	rm -rf $(DEST)/braille $(DEST)/tables $(DEST)/data $(DEST)/braille.janet $(DEST)/bin/braille
	rm -f $(BIN)/braille

.PHONY: install uninstall
