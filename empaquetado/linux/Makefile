# Instalación de GymFit Manager en Linux.
# checkinstall ejecuta "make install", apunta qué ficheros se copian y con eso crea el .deb.

PREFIX ?= /usr
APPDIR ?= /opt/gymfit-manager
JAR    ?= ../../dist/gymfit-manager.jar

.PHONY: install uninstall

install:
	install -D -m 644 $(JAR)                  $(DESTDIR)$(APPDIR)/gymfit-manager.jar
	install -D -m 755 gymfit-manager          $(DESTDIR)$(PREFIX)/bin/gymfit-manager
	install -D -m 644 gymfit.conf             $(DESTDIR)/etc/gymfit-manager/gymfit.conf
	install -D -m 644 gymfit-manager.desktop  $(DESTDIR)$(PREFIX)/share/applications/gymfit-manager.desktop
	install -D -m 644 ../icono/gymfit.png     $(DESTDIR)$(PREFIX)/share/pixmaps/gymfit-manager.png
	install -D -m 644 ../../LICENSE           $(DESTDIR)$(PREFIX)/share/doc/gymfit-manager/copyright

uninstall:
	rm -rf $(DESTDIR)$(APPDIR) $(DESTDIR)/etc/gymfit-manager $(DESTDIR)$(PREFIX)/share/doc/gymfit-manager
	rm -f  $(DESTDIR)$(PREFIX)/bin/gymfit-manager \
	       $(DESTDIR)$(PREFIX)/share/applications/gymfit-manager.desktop \
	       $(DESTDIR)$(PREFIX)/share/pixmaps/gymfit-manager.png
