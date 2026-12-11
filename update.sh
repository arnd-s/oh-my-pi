#!/bin/bash
#
#
VER="$1"
if [ -z "$VER" ]; then
    VER="auto"
    # echo
    # echo "$0 <VERSION>"
    # echo
    # exit
fi

set -e
set -x

cd "$( dirname "$0" )"

# Baut die nativen Module und löscht danach alle Cargo-Artefakte, die dieser
# Build nicht mehr angefasst hat (cargo-sweep im Stamp-Modus). Schlägt der Build
# fehl, bricht `set -e` vor dem Aufräumen ab.
build_native() {
    if command -v cargo-sweep >/dev/null; then
        cargo sweep --stamp
    else
        echo "cargo-sweep fehlt (cargo install cargo-sweep), Aufräumen wird übersprungen"
    fi
    bun run build:native
    if command -v cargo-sweep >/dev/null; then
        cargo sweep --file || echo "cargo sweep fehlgeschlagen, wird ignoriert"
    fi
}

build() {
    git rebase "$VER"
    build_native
    git tag -f arnd-$VER
    git push --force-with-lease origin
    git push --tags origin
}

case "$VER" in
    auto)
        OLD_HEAD=$( git rev-parse HEAD )
        git pull origin
        if [ "$( git rev-parse HEAD )" != "$OLD_HEAD" ]; then
            build_native
            exit
        fi
        ;;
    rebuild)
        VER=$( git describe --tags --abbrev=0 --match="v*" )
        build
        exit
        ;;
esac

git fetch upstream

if [ "$VER" == "auto" ]; then
    VER=$( git tag -l 'v*' --sort=v:refname | grep -v -- -canary | tail -n1 )
    #exit
fi

#CUR=$( git describe --tags | cut -d- -f1 )
CUR=$( git describe --tags --abbrev=0 --match="v*" )
if [ "$CUR" == "$VER" ]; then
    echo
    echo $VER already installed
    echo
    exit
fi

build
