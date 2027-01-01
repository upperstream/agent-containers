#!/bin/sh
# Restore image-runtime links after a full-home mount, then launch Hermes.
set -eu

bin=$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd)
assets=$(CDPATH='' cd -- "$bin/../share/hermes" && pwd)
image_home=$(CDPATH='' cd -- "$bin/../.." && pwd)
default_state=$image_home/.hermes

# Original launchers still name the image home.  Dependency selection also
# consults the effective data root, or its parent for named profiles.
for state in "$default_state" "${HERMES_HOME:-${HOME:-$image_home}/.hermes}"; do
	mkdir -p "$state"
	# Normalise relative paths, dot components and trailing slashes before
	# deciding whether this is a profile below a shared data root.
	state=$(CDPATH='' cd -- "$state" && pwd -L)
	case $state in
		"$default_state"|"$default_state/"*) state=$default_state ;;
		*)
			parent=${state%/*}
			if [ "${parent##*/}" = profiles ]; then
				state=${parent%/*}
			fi
			;;
	esac
	mkdir -p "$state"
	for name in installs tools; do
		link=$state/$name
		target=$assets/$name
		# Publish first, then validate an existing link.  Checking for absence
		# first races with another launcher publishing the same correct link.
		# -T prevents ln from following a directory link into the runtime.
		if ln -sT -- "$target" "$link" 2>/dev/null; then
			continue
		fi
		if [ -L "$link" ] && [ "$(readlink -f -- "$link")" = "$target" ]; then
			continue
		fi
		if [ -e "$link" ] || [ -L "$link" ]; then
			printf 'hermes: %s hides the image runtime; back it up and move it aside before retrying\n' "$link" >&2
		else
			printf 'hermes: cannot initialise %s\n' "$link" >&2
		fi
		exit 1
	done
done

exec "$assets/launchers/${0##*/}" "$@"
