#!/bin/sh
# Exercise Hermes runtime relocation and launchers without downloading tools.
set -eu

repo_root=$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)
scratch=$(mktemp -d "${TMPDIR:?}/hermes-layout.XXXXXX")
trap 'rm -rf "$scratch"' EXIT HUP INT TERM

home="$scratch/home with spaces"
HOME=$home
export HOME
unset HERMES_HOME
state="$home/.hermes"
assets="$home/.local/share/hermes"
bin="$home/.local/bin"
mkdir -p "$state/installs/environment/bin" "$state/tools/python/bin" "$bin"
printf 'runtime\n' > "$state/tools/python/bin/python3"
ln -s "$state/tools/python/bin/python3" "$state/installs/environment/bin/python"
ln -s ../../../tools/python/bin/python3 "$state/installs/environment/bin/relative"
ln -s "$state/tools/python" "$state/installs/python-dir"
mkdir -p "$scratch/custom checkout"
printf 'outside\n' > "$scratch/custom checkout/target"
ln -s "$scratch/custom checkout/target" "$state/installs/external"

sh "$repo_root/hermes/relocate.sh" "$state" "$assets" \
	"$repo_root/tools/relpath.sh"
for link in environment/bin/python environment/bin/relative; do
	test "$(readlink -f "$assets/installs/$link")" = "$assets/tools/python/bin/python3"
	test "$(cat "$assets/installs/$link")" = runtime
	case $(readlink "$assets/installs/$link") in
		/*) echo 'error: runtime link is still absolute' >&2; exit 1 ;;
	esac
done
test "$(readlink -f "$assets/installs/python-dir")" = "$assets/tools/python"
test ! -e "$assets/tools/python/python-dir"
test "$(cat "$assets/installs/external")" = outside
echo 'ok: absolute, relative, directory and external runtime links'

mkdir -p "$assets/launchers"
for name in hermes hermes-acp; do
	# Preserve variables for the generated launcher's execution.
	# shellcheck disable=SC2016
	printf '#!/bin/sh\nprintf "%%s\\n" "$0" "$@"\n' > "$assets/launchers/$name"
	chmod 755 "$assets/launchers/$name"
	cp "$repo_root/hermes/container-launcher.sh" "$bin/$name"
	chmod 755 "$bin/$name"
done

# Model a full-home mount hiding all image-owned links.
mv "$state" "$home/image-state"
mkdir "$state"
printf 'keep\n' > "$state/config.yaml"
"$bin/hermes" 'one argument' '' > "$scratch/actual"
printf '%s\n' "$assets/launchers/hermes" 'one argument' '' > "$scratch/expected"
cmp "$scratch/expected" "$scratch/actual"
for name in installs tools; do
	test -L "$state/$name"
	test "$(readlink -f "$state/$name")" = "$assets/$name"
done
test "$(cat "$state/config.yaml")" = keep
"$bin/hermes-acp" --help > "$scratch/actual"
printf '%s\n' "$assets/launchers/hermes-acp" --help > "$scratch/expected"
cmp "$scratch/expected" "$scratch/actual"
echo 'ok: empty mounted home, repeated launch and argument forwarding'

# Image-created relative links must also be accepted.
rm "$state/installs" "$state/tools"
ln -s ../.local/share/hermes/installs "$state/installs"
ln -s ../.local/share/hermes/tools "$state/tools"
custom_state="$scratch/custom data home"
HERMES_HOME="$custom_state" "$bin/hermes" --help > /dev/null
for name in installs tools; do
	test "$(readlink -f "$custom_state/$name")" = "$assets/$name"
done
profile_root="$scratch/profile root"
HERMES_HOME="$profile_root/profiles/work" "$bin/hermes" --help > /dev/null
for name in installs tools; do
	test "$(readlink -f "$profile_root/$name")" = "$assets/$name"
done
test ! -e "$profile_root/profiles/work/installs"
trailing_root="$scratch/trailing profile root"
HERMES_HOME="$trailing_root/profiles/work///" "$bin/hermes" --help > /dev/null
for name in installs tools; do
	test "$(readlink -f "$trailing_root/$name")" = "$assets/$name"
done
(
	cd "$scratch"
	HERMES_HOME='./relative root/profiles/work/./' "$bin/hermes" --help > /dev/null
)
for name in installs tools; do
	test "$(readlink -f "$scratch/relative root/$name")" = "$assets/$name"
done
rm "$custom_state/installs"
mkdir "$custom_state/installs"
printf 'keep\n' > "$custom_state/installs/sentinel"
if HERMES_HOME="$custom_state" "$bin/hermes" --help > "$scratch/actual" 2> "$scratch/error"; then
	echo 'error: launcher accepted custom-home obstruction' >&2
	exit 1
fi
test ! -s "$scratch/actual"
test "$(cat "$custom_state/installs/sentinel")" = keep
echo 'ok: image links, custom data homes and named-profile roots'

# Never overwrite user-owned runtime directories, files or foreign links.
for kind in directory file symlink dangling; do
	rm "$state/installs"
	case $kind in
		directory) mkdir "$state/installs"; printf 'keep\n' > "$state/installs/sentinel" ;;
		file) printf 'keep\n' > "$state/installs" ;;
		symlink) ln -s "$scratch/custom checkout" "$state/installs" ;;
		dangling) ln -s "$scratch/missing" "$state/installs" ;;
	esac
	if "$bin/hermes" --help > "$scratch/actual" 2> "$scratch/error"; then
		echo "error: launcher accepted $kind obstruction" >&2
		exit 1
	fi
	test ! -s "$scratch/actual"
	test -s "$scratch/error"
	case $kind in
		directory) test "$(cat "$state/installs/sentinel")" = keep; rm -r "$state/installs" ;;
		file) test "$(cat "$state/installs")" = keep; rm "$state/installs" ;;
		symlink) test "$(readlink "$state/installs")" = "$scratch/custom checkout"; rm "$state/installs" ;;
		dangling) test "$(readlink "$state/installs")" = "$scratch/missing"; rm "$state/installs" ;;
	esac
	ln -s "$assets/installs" "$state/installs"
done
echo 'ok: existing directories, files and foreign links preserved'

# Force a competing launch to publish a link just after a missing-link
# check.  Instrument only the predicate; preserve its observed result.
rm "$state/installs" "$state/tools"
awk '
	/^set -eu$/ {
		print
		print "is_runtime_link() {"
		print "  if [ -e \"$1\" ] || [ -L \"$1\" ]; then"
		print "    test -L \"$1\""
		print "  else"
		print "    ln -sT -- \"$target\" \"$1\""
		print "    return 1"
		print "  fi"
		print "}"
		next
	}
	{ gsub(/\[ -L "\$link" \]/, "is_runtime_link \"$link\""); print }
' "$repo_root/hermes/container-launcher.sh" > "$bin/hermes"
"$bin/hermes" --help > /dev/null
cp "$repo_root/hermes/container-launcher.sh" "$bin/hermes"
echo 'ok: competing publication after a missing-link observation'

# Concurrent first launches must not create nested links.
rm "$state/installs" "$state/tools"
"$bin/hermes" --help > "$scratch/first" &
first=$!
"$bin/hermes" --help > "$scratch/second" &
second=$!
wait "$first"
wait "$second"
test ! -e "$assets/installs/installs"
test ! -e "$assets/tools/tools"
echo 'ok: concurrent initialisation'
