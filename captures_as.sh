#!/bin/zsh
# Captures App Store de L'Immeuble : vraies captures (test UI AppStoreTests), FR et EN, iPhone 6.9" et iPad 13".
# sortie ~/usine/immeuble/cap_as/<fr|en>/<ASiPhone|ASiPad>/*.png
export PATH="$HOME/bin:$PATH"; eval "$(/opt/homebrew/bin/brew shellenv)"
until mkdir /tmp/usine-lock 2>/dev/null; do sleep 5; done; trap "rmdir /tmp/usine-lock" EXIT
cd ~/usine/immeuble/app && xcodegen generate -q
OUT=~/usine/immeuble/cap_as; rm -rf $OUT
for paire in "4DB3B936-9F46-44A0-9C2D-9B00AF823372 ASiPhone" "5839967A-88AE-4689-B509-419FDB2DB0A3 ASiPad"; do
  sim=${paire% *}; typ=${paire#* }
  xcrun simctl boot $sim >/dev/null 2>&1; xcrun simctl bootstatus $sim -b >/dev/null
  xcrun simctl status_bar $sim override --time 9:41 --batteryState charged --batteryLevel 100 --cellularBars 4 --wifiBars 3 >/dev/null 2>&1
  for lg in fr en; do
    TEST_RUNNER_LANGUE=$lg TEST_RUNNER_DOSSIER=$OUT/$lg/$typ xcodebuild test -project Immeuble.xcodeproj -scheme Immeuble -destination "id=$sim" \
      -derivedDataPath /tmp/usine-dd-immeuble-as -only-testing:ImmeubleUITests/AppStoreTests CODE_SIGNING_ALLOWED=NO > /tmp/imm_as_${typ}_${lg}.log 2>&1
    echo "$typ $lg : $(grep -E 'TEST (SUCCEEDED|FAILED)' /tmp/imm_as_${typ}_${lg}.log | tail -1) $(ls $OUT/$lg/$typ 2>/dev/null | tr '\n' ' ')"
  done
  xcrun simctl status_bar $sim clear >/dev/null 2>&1
done
for f in $OUT/*/*/*.png; do echo "$(sips -g pixelWidth -g pixelHeight $f | tail -2 | awk '{print $2}' | tr '\n' 'x') ${f#$HOME/usine/immeuble/}"; done
echo FIN
