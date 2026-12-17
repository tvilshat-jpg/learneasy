name: Build IPA
on: [push, workflow_dispatch]
jobs:
  build:
    runs-on: macos-15-intel
    steps:
      - uses: actions/checkout@v4
      - name: Build
        run: |
          APP=Payload/Cards.app
          mkdir -p $APP
          xcrun -sdk iphoneos swiftc -target arm64-apple-ios16.0 -parse-as-library App.swift -o $APP/Cards
          cat > $APP/Info.plist <<'EOF'
          <?xml version="1.0" encoding="UTF-8"?>
          <!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
          <plist version="1.0"><dict>
          <key>CFBundleExecutable</key><string>Cards</string>
          <key>CFBundleIdentifier</key><string>com.ilshat.cards</string>
          <key>CFBundleName</key><string>Cards</string>
          <key>CFBundleDisplayName</key><string>Карточки</string>
          <key>CFBundlePackageType</key><string>APPL</string>
          <key>CFBundleShortVersionString</key><string>1.0</string>
          <key>CFBundleVersion</key><string>1</string>
          <key>CFBundleSupportedPlatforms</key><array><string>iPhoneOS</string></array>
          <key>MinimumOSVersion</key><string>16.0</string>
          <key>UIDeviceFamily</key><array><integer>1</integer></array>
          <key>UILaunchScreen</key><dict/>
          </dict></plist>
          EOF
          codesign --force --sign - $APP
          zip -r Cards.ipa Payload
      - uses: actions/upload-artifact@v4
        with:
          name: Cards
          path: Cards.ipa
