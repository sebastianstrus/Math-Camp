#!/bin/zsh
# Captures App Store screenshots of Math Camp in every language on one simulator.
# usage: capture_screenshots.sh <simulator-udid> <device-tag> <screen-set> [lang ...]
#   device-tag: iphone61 | ipad13 | duo     screen-set: phone | duo
# Needs a DEBUG build installed (it reads -screenshotRoute). Output: fastlane/screenshots/<locale>/
set -u
DEV=$1; TAG=$2; SET=$3; shift 3
BID=com.sebastianstrus.mathcamp
# iPhone Duo has two displays; App Store wants the 1398x2034 one.
DISPLAY_ARG=""; [[ $TAG == duo ]] && DISPLAY_ARG="--display=1"
OUT=${0:A:h}/screenshots

# App language -> App Store locale
typeset -A STORE=(ar ar-SA bn bn-BD ca ca cs cs da da el el fi fi gu gu-IN he he hi hi hr hr hu hu id id
  kn kn-IN ko ko ml ml-IN mr mr-IN ms ms nl nl-NL or or-IN pa pa-IN ro ro ru ru sk sk sl sl-SI ta ta-IN
  te te-IN th th tr tr ur ur-PK vi vi zh-Hans zh-Hans zh-Hant zh-Hant)
LANGS=(${@:-${(k)STORE}})

if [[ $SET == duo ]]; then
  ROUTES=(home section:s1 category:s1.counting task:s2.brackets:1 task:s5.addfractions:33)
else
  ROUTES=(home section:s1 category:s1.counting task:s2.brackets:1 task:s5.fractionpics:1 task:s7.magic:1)
fi

xcrun simctl status_bar $DEV override --time "9:41" --dataNetwork wifi --wifiMode active --wifiBars 3 \
  --cellularMode active --cellularBars 4 --batteryState charged --batteryLevel 100 2>/dev/null

for lang in $LANGS; do
  dir=$OUT/${STORE[$lang]}; mkdir -p $dir
  n=1
  for route in $ROUTES; do
    xcrun simctl terminate $DEV $BID >/dev/null 2>&1
    args=(-AppleLanguages "($lang)" -appLanguage $lang -hasSeenOnboarding YES -premium.secretUnlock YES)
    [[ $route != home ]] && args+=(-screenshotRoute $route)
    # `home` still needs the splash skipped, so pass an empty route that opens nothing.
    [[ $route == home ]] && args+=(-screenshotRoute none)
    xcrun simctl launch $DEV $BID $args >/dev/null
    sleep 8
    # A plain background (app still starting) compresses to a tiny file; wait and take it again.
    for try in 1 2 3 4 5 6 7 8; do
      xcrun simctl io $DEV screenshot --type=jpeg $DISPLAY_ARG $dir/${n}_${TAG}.jpg >/dev/null 2>&1
      size=$(stat -f%z $dir/${n}_${TAG}.jpg 2>/dev/null || echo 0)
      (( size > 120000 )) && break
      sleep 2
    done
    n=$((n+1))
  done
  echo "$lang done"
done
