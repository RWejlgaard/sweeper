clean:
	rm -rf .tmp dist

love-pkg:
	mkdir -p dist/
	LUA_PATHS=$(find . -name "*.lua")
	zip -r dist/sweeper.love *.lua

win64-pkg: love-pkg
	mkdir -p .tmp
	if [ ! -f .tmp/love-win64.zip ]; then curl -L "https://github.com/love2d/love/releases/download/11.5/love-11.5-win64.zip" -o .tmp/love-win64.zip; fi
	unzip .tmp/love-win64.zip -d .tmp/
	mkdir .tmp/sweeper
	cat .tmp/love-11.5-win64/love.exe dist/sweeper.love > .tmp/sweeper/sweeper.exe
	cp .tmp/love-11.5-win64/*.dll .tmp/sweeper/
	zip -jr dist/sweeper-win64.zip .tmp/sweeper

linux-pkg: love-pkg
	mkdir -p .tmp
	if [ ! -f .tmp/love-11.5-x86_64.AppImage ]; then curl -L "https://github.com/love2d/love/releases/download/11.5/love-11.5-x86_64.AppImage" -o .tmp/love-11.5-x86_64.AppImage; fi
	chmod +x .tmp/love-11.5-x86_64.AppImage
	cd .tmp && ./love-11.5-x86_64.AppImage --appimage-extract
	cat .tmp/squashfs-root/bin/love dist/sweeper.love > .tmp/squashfs-root/bin/sweeper
	chmod +x .tmp/squashfs-root/bin/sweeper
	rm .tmp/squashfs-root/bin/love
	sed -i 's/Exec=love %f/Exec=sweeper %f/' .tmp/squashfs-root/love.desktop
	sed -i 's/Name=LÖVE/Name=Sweeper/' .tmp/squashfs-root/love.desktop
	sed -i 's|exec "$$APPDIR/bin/love"|exec "$$APPDIR/bin/sweeper"|' .tmp/squashfs-root/AppRun
	if [ ! -f .tmp/appimagetool-x86_64.AppImage ]; then curl -L "https://github.com/AppImage/AppImageKit/releases/download/continuous/appimagetool-x86_64.AppImage" -o .tmp/appimagetool-x86_64.AppImage; fi
	chmod +x .tmp/appimagetool-x86_64.AppImage
	ARCH=x86_64 .tmp/appimagetool-x86_64.AppImage .tmp/squashfs-root dist/sweeper-x86_64.AppImage

macos-pkg: love-pkg
	mkdir -p .tmp
	if [ ! -f .tmp/love-11.5-macos.zip ]; then curl -L "https://github.com/love2d/love/releases/download/11.5/love-11.5-macos.zip" -o .tmp/love-11.5-macos.zip; fi
	unzip -o .tmp/love-11.5-macos.zip -d .tmp/
	mv .tmp/love.app .tmp/sweeper.app
	cp dist/sweeper.love .tmp/sweeper.app/Contents/Resources/
	sed -i.bak 's|<string>org.love2d.love</string>|<string>com.pez.sweeper</string>|' .tmp/sweeper.app/Contents/Info.plist
	sed -i.bak 's|<string>LÖVE</string>|<string>Sweeper</string>|' .tmp/sweeper.app/Contents/Info.plist
	sed -i.bak '/<key>UTExportedTypeDeclarations<\/key>/,/<\/array>/d' .tmp/sweeper.app/Contents/Info.plist
	rm .tmp/sweeper.app/Contents/Info.plist.bak
	cd .tmp && zip -ry ../dist/sweeper-macos.zip sweeper.app

steamdeck: clean linux-pkg
	ssh deck@192.168.1.137 -- "rm -rf Games/sweeper; mkdir Games/sweeper"
	scp dist/sweeper-x86_64.AppImage deck@192.168.1.137:Games/sweeper/

run:
	love .

dist: clean win64-pkg linux-pkg macos-pkg
	rm dist/*.love
	scp -r dist/* root@helsinki-a:/srv/pez.sh/public/sweeper/