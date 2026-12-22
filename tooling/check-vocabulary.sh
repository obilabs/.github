#!/bin/sh
# check-vocabulary.sh - refuse names that VOCABULARY.md has replaced.
#
# Usage:
#   sh check-vocabulary.sh [--list FILE] [--dir PATH] [--rev REV] [--summary]
#
#   --list FILE  replaced-names list (default: ../vocabulary/replaced-names.txt
#                next to this script)
#   --dir PATH   repository to check (default: the current directory)
#   --rev REV    check a commit (e.g. origin/main) instead of the working
#                tree. Read-only: nothing is checked out.
#   --summary    print only the hit count for each name, not every line
#
# A hit is an old name used as a whole word (case-sensitive) in a tracked file.
# Skipped: Markdown, docs/, CHANGELOG*, UPGRADING*, archived migrations, the
# vocabulary files themselves, and any line carrying `vocabulary-allow`.
#
# Recorded vendor data (a saved Google or Microsoft reply) keeps the vendor's
# own field names and, being JSON, cannot carry the marker. A repository lists
# such paths in `.vocabulary-ignore` at its root: one git glob per line, `#`
# for comments. Each pattern must name a directory or file below the root; a
# pattern that would skip the whole repository is refused.
#
# Exit: 0 no hits, 1 hits found, 2 could not run.
set -eu

here=$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd)
list="$here/../vocabulary/replaced-names.txt"
dir=.
rev=
summary=0

while [ $# -gt 0 ]; do
  case $1 in
    --list) [ $# -ge 2 ] || { echo "check-vocabulary: --list needs a file" >&2; exit 2; }; list=$2; shift 2 ;;
    --dir) [ $# -ge 2 ] || { echo "check-vocabulary: --dir needs a path" >&2; exit 2; }; dir=$2; shift 2 ;;
    --rev) [ $# -ge 2 ] || { echo "check-vocabulary: --rev needs a revision" >&2; exit 2; }; rev=$2; shift 2 ;;
    --summary) summary=1; shift ;;
    -h | --help) sed -n '2,20p' "$0"; exit 0 ;;
    *) echo "check-vocabulary: unknown argument '$1'" >&2; exit 2 ;;
  esac
done

[ -r "$list" ] || { echo "check-vocabulary: cannot read list '$list'" >&2; exit 2; }
git -C "$dir" rev-parse --git-dir >/dev/null 2>&1 || { echo "check-vocabulary: '$dir' is not a git repository" >&2; exit 2; }
if [ -n "$rev" ]; then
  git -C "$dir" rev-parse -q --verify "$rev^{commit}" >/dev/null || { echo "check-vocabulary: unknown revision '$rev'" >&2; exit 2; }
fi

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT HUP INT TERM
: >"$tmp/counts"
: >"$tmp/hits"

# The repository's own skip list, read from the same place as the files.
: >"$tmp/ignore"
if [ -n "$rev" ]; then
  git -C "$dir" show "$rev:.vocabulary-ignore" >"$tmp/ignore" 2>/dev/null || : >"$tmp/ignore"
else
  top=$(git -C "$dir" rev-parse --show-toplevel)
  [ -f "$top/.vocabulary-ignore" ] && cat "$top/.vocabulary-ignore" >"$tmp/ignore"
fi
ignored=0
set --
while IFS= read -r pat || [ -n "$pat" ]; do
  pat=$(printf '%s' "$pat" | sed 's/\r$//; s/^[[:space:]]*//; s/[[:space:]]*$//')
  case $pat in '' | '#'*) continue ;; esac
  case $pat in
    *[[:space:]]* | :* | /* | *..* | '*' | '**' | '**/*' | '*/**' | '**/**')
      echo "check-vocabulary: .vocabulary-ignore: refusing pattern '$pat'" >&2
      exit 2
      ;;
  esac
  set -- "$@" ":(exclude,glob)$pat"
  ignored=$((ignored + 1))
done <"$tmp/ignore"

names=0
# Each entry: old name, then the replacement text (the rest of the line).
while IFS= read -r line || [ -n "$line" ]; do
  line=$(printf '%s' "$line" | sed 's/\r$//; s/^[[:space:]]*//')
  case $line in '' | '#'*) continue ;; esac
  old=${line%%[[:space:]]*}
  new=$(printf '%s' "${line#"$old"}" | sed 's/^[[:space:]]*//')
  [ -n "$new" ] || { echo "check-vocabulary: '$old' has no replacement in $list" >&2; exit 2; }
  names=$((names + 1))

  rc=0
  # shellcheck disable=SC2086 # $rev is empty or a single revision
  git -C "$dir" grep -I -n -w -F -e "$old" $rev -- . \
    ':(exclude,glob)**/*.md' \
    ':(exclude,glob)**/*.mdx' \
    ':(exclude,glob)docs/**' \
    ':(exclude,glob)**/CHANGELOG*' \
    ':(exclude,glob)**/UPGRADING*' \
    ':(exclude,glob)**/archived_migrations/**' \
    ':(exclude,glob)vocabulary/**' \
    "$@" \
    >"$tmp/raw" 2>"$tmp/err" || rc=$?
  # git grep: 0 = matches, 1 = none, anything else = it failed.
  if [ "$rc" -gt 1 ]; then
    cat "$tmp/err" >&2
    echo "check-vocabulary: git grep failed for '$old'" >&2
    exit 2
  fi
  [ -s "$tmp/raw" ] || continue
  if [ -n "$rev" ]; then
    # Strip the "<rev>:" prefix git grep adds when searching a commit.
    sed "s|^$rev:||" "$tmp/raw" >"$tmp/raw2" && mv "$tmp/raw2" "$tmp/raw"
  fi
  grep -v 'vocabulary-allow' "$tmp/raw" >"$tmp/kept" || true
  n=$(wc -l <"$tmp/kept" | tr -d ' ')
  [ "$n" -gt 0 ] || continue
  printf '%s\t%s\t%s\n' "$n" "$old" "$new" >>"$tmp/counts"
  while IFS= read -r hit; do
    file=${hit%%:*}
    rest=${hit#*:}
    lno=${rest%%:*}
    printf '%s\t%s\t%s\t%s\n' "$file" "$lno" "$old" "$new" >>"$tmp/hits"
  done <"$tmp/kept"
done <"$list"

[ "$names" -gt 0 ] || { echo "check-vocabulary: no names in $list" >&2; exit 2; }

[ "$ignored" -eq 0 ] || echo "Skipped by .vocabulary-ignore: $ignored pattern(s)."

if [ ! -s "$tmp/counts" ]; then
  echo "Vocabulary: no replaced names in use ($names names checked)."
  exit 0
fi

if [ "$summary" -eq 0 ]; then
  while IFS="$(printf '\t')" read -r file lno old new; do
    if [ "${GITHUB_ACTIONS:-}" = true ]; then
      echo "::error file=$file,line=$lno,title=Replaced name::'$old' was replaced by $new (VOCABULARY.md). Quoting it on purpose? Add vocabulary-allow on the line."
    else
      echo "$file:$lno: '$old' -> $new"
    fi
  done <"$tmp/hits"
  echo
fi

total=0
echo "Replaced names in use (hits, name, replacement):"
sort -t "$(printf '\t')" -k1,1nr -k2,2 "$tmp/counts" | while IFS="$(printf '\t')" read -r n old new; do
  printf '  %5s  %s -> %s\n' "$n" "$old" "$new"
done
while IFS="$(printf '\t')" read -r n _ _; do total=$((total + n)); done <"$tmp/counts"
echo "Total: $total hits across $(wc -l <"$tmp/counts" | tr -d ' ') names ($names names checked)."
exit 1
