#!/bin/sh
program=${0##*/}

usage() {
	cat <<-EOF
	Usage: $program -b basedir absolute_path ...

	  -b basedir: base directory to calculate relative path based on
	EOF
}

# relpath TARGET [BASE]
# Print absolute path TARGET relative to directory BASE (default: $PWD).
# Purely lexical: paths need not exist, and symlinks are not resolved.
relpath() (
	if [ $# -lt 1 ] || [ $# -gt 2 ]; then
		return 1
	fi

	# Resolve ".", ".." and repeated slashes. "/" becomes "".
	normalize() {
		rest=${1#/}/ out=
		while [ -n "$rest" ]; do
			part=${rest%%/*} rest=${rest#*/}
			case $part in
				''|.) ;;
				..)   out=${out%/*} ;;
				*)	out=$out/$part ;;
			esac
		done
	}
	target=$1 base=${2-$PWD}
	for p in "$target" "$base"; do
		case $p in
			/*) ;;
			*) return 2;;
		esac
	done

	normalize "$target"; target=$out
	normalize "$base";   base=$out

	# Climb from BASE until it is an ancestor of TARGET.
	up=
	while :; do
		case $target/ in "$base"/*) break ;; esac
		base=${base%/*} up=../$up
	done

	rel=${target#"$base"}
	rel=$up${rel#/}
	rel=${rel%/}
	printf '%s' "${rel:-.}"
)

report_error() {
	case "$3" in
		2)
			echo "$program: not an absolute path: $2" >&2
			exit 2
			;;
		*)
			echo "$program: error: $1" >&2
			;;
	esac
}

basedir=

while getopts "b:hH" opt; do
	case "$opt" in
		b) basedir="$OPTARG";;
		h|H) usage; exit;;
	esac
done

shift $((OPTIND - 1))

if [ -z "$basedir" ]; then
	usage
	exit
fi

error=0

while [ "$1" ]; do
	relative_path=$(relpath "$1" "$basedir") || { report_error "$1" "$basedir" $?; error=$((error + 1)); }
	printf "%s\n" "$relative_path"
	shift
done

exit $error
