#!/bin/zsh
# Pravi mozgalice.json: 4 x 100 nivoa, svaki rešen računarom. Traje oko minut.
set -e
cd "$(dirname "$0")/../.."; T=$(mktemp -d)
swiftc -O -swift-version 5 mobile/ios/LibrumKviz/Mozgalice/MozgalicePravila.swift alati/mozgalice/main.swift -o $T/m
[[ $# == 0 ]] && set -- police lavirint put izvuci
for x in "$@"; do $T/m $x $T/$x.json; done
python3 - $T mobile/ios/LibrumKviz/Mozgalice/mozgalice.json <<'P'
import json,os,sys
t,c=sys.argv[1:]; s=json.load(open(c)) if os.path.exists(c) else {}
for x in ('police','lavirint','put','izvuci'):
    p=f'{t}/{x}.json'
    if os.path.exists(p): s[x]=json.load(open(p)); assert len(s[x])==100
json.dump(s,open(c,'w'),separators=(',',':'))
P
