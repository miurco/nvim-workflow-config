#!/bin/sh
cd "$(dirname "$0")/../../.." || exit 1
nvim_dir=$PWD
repo=$(mktemp -d)
states=$(mktemp -d)
trap 'rm -rf "${repo:?}" "${states:?}"' EXIT

git_() { git -C "$repo" -c user.email=spec@diff -c user.name=spec "$@"; }
git_ init -q
printf 'one\ntwo\nthree\nfour\n' > "$repo/f.txt"
git_ add f.txt && git_ commit -qm init && git_ tag v1
printf 'one\nTWO\nthree\nfour\n' > "$repo/f.txt"
git_ commit -qam second

nvim --clean --cmd 'set rtp^=.' -l lua/diff/spec/hunks_spec.lua
for drive in lua/*/spec/drives/*.lua; do
	echo "--- $drive"
	out=$(cd "$repo" && XDG_STATE_HOME=$(mktemp -d "$states/XXXXXX") nvim --headless --clean \
		--cmd "set rtp^=$nvim_dir noswapfile" \
		--cmd "set rtp^=$nvim_dir/lua/diff/spec/stub" \
		--cmd "let g:border_style='rounded' | let mapleader=' '" \
		-c "luafile $nvim_dir/$drive" 2>&1 | tr -d '\r')
	echo "$out" | grep -a '^ok\|^FAIL\|^  \|E5'
	echo "$out" | grep -aq '^FAIL\|E5' && failed=1
done
[ -z "$failed" ] && echo "all green" || { echo "FAILURES"; exit 1; }
