#!/usr/bin/env bash
# Runs the eval suite in evals/ against a temporary copy of the plugin. The suite lives outside
# plugins/fortrabbit/ so the directory scan reads only what users install, and `claude plugin eval`
# only reads an eval dir inside the plugin root.
# Usage: .github/scripts/eval.sh [--skill-off] [claude plugin eval options], e.g. --case list-apps --runs 1
#   --skill-off  copy the plugin without skills/ and run one arm: MCP server only, no skill
#   --bash       add the cases in evals/bash/, which grant Bash with a stub frbit. The eval sandbox
#                refuses Bash when ~/.aws holds a credential_process or credential_source: run it on a
#                machine or as a macOS user without that AWS setup.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/../.."
root=$PWD

skill_off=false
bash_cases=false
args=()
for arg in "$@"; do
  case $arg in
    --skill-off) skill_off=true ;;
    --bash) bash_cases=true ;;
    --output-dir* | --report*) echo "eval.sh sets --output-dir and --report itself" >&2; exit 2 ;;
    *) args+=("$arg") ;;
  esac
done

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

cp -RL plugins/fortrabbit "$tmp/fortrabbit"
excludes=(--exclude /results/)
$bash_cases || excludes+=(--exclude /bash/)
rsync -aL "${excludes[@]}" evals/ "$tmp/fortrabbit/evals/"

suffix=$$
if $skill_off; then
  rm -rf "$tmp/fortrabbit/skills"
  args+=(--ablation none)
  suffix="skill-off-$$"
fi

# The scaffolds are the suite's own scripts: they build the project folder of a case.
args+=(--scaffold)
$bash_cases && args+=(--allow-tools Bash)

out="$root/evals/results/$(date -u +%Y-%m-%dT%H-%M-%SZ)-$suffix"
mkdir -p "$out"
claude plugin eval "$tmp/fortrabbit" --output-dir "$out" --report "$out/report.html" ${args[@]+"${args[@]}"}
