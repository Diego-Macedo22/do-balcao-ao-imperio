#!/bin/sh
cat do-balcao-ao-imperio.apk.parte*.b64 | base64 -d > do-balcao-ao-imperio.apk
echo APK pronto: do-balcao-ao-imperio.apk
