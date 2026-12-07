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

OLD_HEAD=$( git rev-parse HEAD )
git pull
if [ "$( git rev-parse HEAD )" != "$OLD_HEAD" ]; then
    bun run build:native
    exit
fi

git fetch upstream

if [ "$VER" == "auto" ]; then
    VER=$( git tag -l 'v*' --sort=v:refname | tail -n1 )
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

git rebase "$VER"
bun run build:native
git tag -f arnd-$VER
git push --force-with-lease origin
git push --tags origin
