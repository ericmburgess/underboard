APP = build/Underboard.app

$(APP): main.swift Info.plist Makefile
	rm -rf $(APP)
	mkdir -p $(APP)/Contents/MacOS
	cp Info.plist $(APP)/Contents/
	swiftc -O main.swift -o $(APP)/Contents/MacOS/Underboard
	codesign --force --sign - $(APP)

install: $(APP)
	mkdir -p ~/Applications
	rm -rf ~/Applications/Underboard.app
	cp -R $(APP) ~/Applications/

clean:
	rm -rf build

.PHONY: install clean
