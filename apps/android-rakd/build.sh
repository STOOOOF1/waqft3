#!/usr/bin/env bash
# يبني تطبيق أندرويد (APK) للعبة «ركض الوقف» من games/qafilat-alwaqf دون Gradle.
# يحتاج: ANDROID_HOME (فيه platforms/android-35 و build-tools/35.0.0)، و JDK، و Node/npm، و Python مع Pillow.
# مفتاح التوقيع: KEYSTORE (افتراضيًا ~/.android/rakd-alwaqf.jks) — احتفظ به خارج المستودع، فكل تحديث يجب أن يُوقَّع بالمفتاح نفسه.
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"; ROOT="$(cd "$HERE/../.." && pwd)"
SDK="${ANDROID_HOME:?ضع مسار Android SDK في ANDROID_HOME}"
BT="$SDK/build-tools/35.0.0"; JAR="$SDK/platforms/android-35/android.jar"
OUT="${1:-$ROOT/files/rakd-alwaqf.apk}"
KEYSTORE="${KEYSTORE:-$HOME/.android/rakd-alwaqf.jks}"; KSPASS="${KSPASS:-rakdalwaqf}"
B="$HERE/build"; rm -rf "$B"; mkdir -p "$B/assets/game/fonts" "$B/res" "$B/classes" "$B/tmp"

echo "١) ملفات اللعبة"
G="$B/assets/game"
cp "$ROOT/games/qafilat-alwaqf/data.js" "$G/"
( cd "$B/tmp" && npm pack three@0.187.0 --silent >/dev/null && tar xzf three-0.187.0.tgz )
cp "$B/tmp/package/build/three.module.js" "$B/tmp/package/build/three.core.js" "$G/"
# خط Tajawal محليًا ليعمل التطبيق دون إنترنت
UA="Mozilla/5.0 (Linux; Android 14) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130 Mobile Safari/537.36"
curl -fsS -A "$UA" "https://fonts.googleapis.com/css2?family=Tajawal:wght@500;700;800;900&display=swap" -o "$B/tmp/fonts.css"
i=0; cp "$B/tmp/fonts.css" "$G/fonts.css"
for u in $(grep -o 'https://fonts.gstatic.com/[^)]*' "$B/tmp/fonts.css" | sort -u); do i=$((i+1)); curl -fsS "$u" -o "$G/fonts/f$i.woff2"; sed -i "s#$u#fonts/f$i.woff2#g" "$G/fonts.css"; done
python3 - "$ROOT/games/qafilat-alwaqf/index.html" "$G/index.html" <<'PY'
import sys,re
s=open(sys.argv[1],encoding='utf8').read()
s=s.replace('https://cdnjs.cloudflare.com/ajax/libs/three.js/0.187.0/three.module.min.js','./three.module.js')
s=re.sub(r'<link rel="preconnect"[^>]*>','',s)
s=re.sub(r'<link href="https://fonts.googleapis.com[^>]*>','<link rel="stylesheet" href="fonts.css">',s)
assert 'cdnjs' not in s and 'fonts.googleapis' not in s
open(sys.argv[2],'w',encoding='utf8').write(s)
PY

echo "٢) الموارد والأيقونة"
cp -r "$HERE/res/." "$B/res/"; python3 "$HERE/icon.py" "$B/res"; mv "$B/res/icon-512.png" "$B/icon-512.png"
"$BT/aapt2" compile --dir "$B/res" -o "$B/res.zip"
"$BT/aapt2" link -o "$B/unsigned.apk" -I "$JAR" --manifest "$HERE/AndroidManifest.xml" -A "$B/assets" "$B/res.zip" --min-sdk-version 24 --target-sdk-version 35

echo "٣) الشيفرة"
javac -nowarn -source 11 -target 11 -encoding UTF-8 -classpath "$JAR" -d "$B/classes" $(find "$HERE/src" -name '*.java') 2>&1 | grep -v "bootstrap class path\|^1 warning\|source value 11\|target value 11\|To suppress" || true
"$BT/d8" --release --min-api 24 --lib "$JAR" --output "$B" $(find "$B/classes" -name '*.class')
( cd "$B" && zip -q -u unsigned.apk classes.dex )

echo "٤) المحاذاة والتوقيع"
if [ ! -f "$KEYSTORE" ]; then mkdir -p "$(dirname "$KEYSTORE")"
  keytool -genkeypair -keystore "$KEYSTORE" -storepass "$KSPASS" -keypass "$KSPASS" -alias rakd -keyalg RSA -keysize 2048 -validity 10000 -dname "CN=Rakd Alwaqf, O=waqft3" >/dev/null 2>&1; fi
"$BT/zipalign" -f -p 4 "$B/unsigned.apk" "$B/aligned.apk"
"$BT/apksigner" sign --ks "$KEYSTORE" --ks-pass "pass:$KSPASS" --ks-key-alias rakd --out "$OUT" "$B/aligned.apk"
"$BT/apksigner" verify "$OUT" && rm -f "$OUT.idsig" && echo "تم: $OUT ($(du -h "$OUT" | cut -f1))"
