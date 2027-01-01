#!/bin/sh
# Move image-owned runtimes out of the bind-mounted Hermes home.
set -eu

state=$1
assets=$2
relpath=$3
mkdir -p "$assets"
mv "$state/installs" "$state/tools" "$assets/"

# Resolve relative targets against their original locations before moving
# them into the new tree.  Keep targets outside installs/tools unchanged.
find "$assets/installs" "$assets/tools" -type l -exec sh -eu -c '
	state=$1 assets=$2 relpath=$3
	shift 3
	for link do
		target=$(readlink "$link")
		case $target in
			/*) ;;
			*)
				original=$state/${link#"$assets/"}
				target=${original%/*}/$target
				;;
		esac
		target=/$("$relpath" -b / "$target")
		case $target in
			"$state/installs"|"$state/installs/"*|"$state/tools"|"$state/tools/"*)
				target=$assets/${target#"$state/"}
				;;
		esac
		target=$("$relpath" -b "${link%/*}" "$target")
		ln -sfnT -- "$target" "$link"
	done
' sh "$state" "$assets" "$relpath" {} +
