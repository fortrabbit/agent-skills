#!/usr/bin/env bash
# Checks every frbit command and flag named in Markdown files against the help of the installed
# frbit CLI, so a renamed or removed command fails CI instead of reaching an agent or a reader.
# It reads inline code spans and fenced code blocks only, never prose.
# Usage: .github/scripts/check-frbit-commands.sh <file or folder>...
#   Allowed exceptions (older CLI versions the docs still name): .github/frbit-commands-allow.txt
set -euo pipefail

if [ "$#" -eq 0 ]; then
  echo "usage: $0 <file or folder>..." >&2
  exit 2
fi
command -v frbit >/dev/null || { echo "frbit is not installed" >&2; exit 2; }

allow_file="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/frbit-commands-allow.txt"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
children="$tmp/children"   # "<parent>\t<name or alias>\t<child>", by canonical path
groups="$tmp/groups"       # canonical paths that have subcommands
: >"$children"
: >"$groups"
mkdir "$tmp/flags"

flag_file() { printf '%s/flags/_%s' "$tmp" "${1// /_}"; }

# Walks the command tree from the help output: subcommands, aliases and flags of each command.
walk() {
  local canonical=$1 help subs sub child aliases alias
  # shellcheck disable=SC2086
  help=$(frbit $canonical --help 2>/dev/null) || { echo "frbit $canonical --help failed" >&2; exit 2; }
  printf '%s\n' "$help" | awk '/^(Flags|Global Flags):/{f=1;next} /^[^ ]/{f=0} f' \
    | grep -oE '(^|[ ,])-(-[a-z0-9-]+|[a-zA-Z])' | tr -d ' ,' | sort -u >"$(flag_file "$canonical")"
  subs=$(printf '%s\n' "$help" | awk '/^Available Commands:/{f=1;next} /^[^ ]/{f=0} f && NF {print $1}')
  [ -n "$subs" ] || return 0
  printf '%s\n' "$canonical" >>"$groups"
  for sub in $subs; do
    child="${canonical:+$canonical }$sub"
    # shellcheck disable=SC2086
    aliases=$(frbit $child --help 2>/dev/null | awk '/^Aliases:/{getline; print; exit}' | tr ',' ' ')
    for alias in $sub $aliases; do
      printf '%s\t%s\t%s\n' "$canonical" "$alias" "$child" >>"$children"
    done
    walk "$child"
  done
}
walk ""

child_of() { awk -F '\t' -v p="$1" -v n="$2" '$1 == p && $2 == n {print $3; exit}' "$children"; }
is_group() { grep -qxF "$1" "$groups"; }
allowed() { [ -f "$allow_file" ] && grep -qxF "$1" < <(grep -v '^#' "$allow_file"); }

# Prints "file:line:text" for every code span or fenced code line that names frbit.
extract() {
  awk '
    /^[ \t]*(```|~~~)/ { fence = !fence; next }
    fence { if ($0 ~ /frbit /) print FILENAME ":" FNR ":" $0; next }
    {
      line = $0
      while (match(line, /`[^`]*`/)) {
        span = substr(line, RSTART + 1, RLENGTH - 2)
        if (span ~ /frbit /) print FILENAME ":" FNR ":" span
        line = substr(line, RSTART + RLENGTH)
      }
    }' "$@"
}

errors=0
report() {
  if allowed "$3"; then return; fi
  echo "$1: $2 in: $3"
  errors=$((errors + 1))
}

files=()
while IFS= read -r file; do files+=("$file"); done < <(find "$@" -type f -name '*.md' | sort)
[ "${#files[@]}" -gt 0 ] || { echo "no Markdown files in $*" >&2; exit 2; }

while IFS= read -r hit; do
  location=${hit%%:*}; rest=${hit#*:}; location="$location:${rest%%:*}"; text=${rest#*:}
  # One command per segment: split on pipes, semicolons and &&.
  while IFS= read -r segment; do
    case $segment in *frbit\ *) ;; *) continue ;; esac
    segment="frbit ${segment#*frbit }"
    segment=${segment%% #*}
    # A quoted argument is a value, such as the command of a job: its flags are not frbit's.
    segment=$(sed -E "s/\"[^\"]*\"/value/g; s/'[^']*'/value/g" <<<"$segment")
    read -r -a tokens <<<"$segment"
    canonical="" walking=true resolved=true
    for token in "${tokens[@]:1}"; do
      [ "$token" = "--" ] && break
      case $token in
        -*)
          walking=false
          # A placeholder such as <group> leaves the command unknown, so its flags can't be checked.
          $resolved || continue
          flag=${token%%=*}
          grep -qxF -- "$flag" "$(flag_file "$canonical")" \
            || report "$location" "unknown flag $flag for 'frbit${canonical:+ $canonical}'" "$segment"
          ;;
        *)
          $walking || continue
          walking=false
          if [ -n "$canonical" ] && ! is_group "$canonical"; then
            continue
          fi
          if [[ $token =~ ^[a-z][a-z0-9-]*$ ]]; then
            child=$(child_of "$canonical" "$token")
            if [ -n "$child" ]; then
              canonical=$child walking=true
            elif [ -n "$canonical" ]; then
              report "$location" "unknown command 'frbit $canonical $token'" "$segment"
              resolved=false
            else
              report "$location" "unknown command 'frbit $token'" "$segment"
              resolved=false
            fi
          else
            resolved=false
          fi
          ;;
      esac
    done
  done < <(printf '%s\n' "$text" | sed 's/&&/;/g' | tr ';|' '\n')
done < <(extract "${files[@]}")

if [ "$errors" -gt 0 ]; then
  echo "$errors frbit command(s) do not match frbit $(frbit version | awk 'NR==1{print $2}')" >&2
  exit 1
fi
echo "All frbit commands match frbit $(frbit version | awk 'NR==1{print $2}')"
