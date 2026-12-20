# Shared settings and helpers for the shell scripts. Source it, do not run it:
#   . "$(dirname "$0")/common.sh"
#
# Settings come from toolchain.env at the repo root; an exported variable with the
# same name wins. Model tags come from modelfiles/Modelfile.<tag>, and each tag's
# base model is that file's FROM line, so adding a size needs no script edit.

CS_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

while IFS= read -r line || [ -n "$line" ]; do
  line="${line%$'\r'}"
  case "$line" in '' | '#'*) continue ;; esac
  key="${line%%=*}"
  [ -n "${!key+x}" ] || export "$key=${line#*=}"
done < "$CS_ROOT/toolchain.env"
unset line key

CS_MODELFILES="${CHIPSUTRA_VLSI_MODELFILES:-$CS_ROOT/modelfiles}"
CS_VERSION="$(tr -d '[:space:]' < "$CS_ROOT/VERSION")"

# Every buildable tag, one per line.
cs_tags() {
  local f
  for f in "$CS_MODELFILES"/Modelfile.*; do
    [ -f "$f" ] || continue
    case "$f" in *.example) continue ;; esac
    echo "${f##*/Modelfile.}"
  done
}

cs_model() { echo "${CHIPSUTRA_VLSI_MODEL}:$1"; }
cs_modelfile() { echo "$CS_MODELFILES/Modelfile.$1"; }

# Base model of a tag: the first FROM line of its Modelfile.
cs_base() {
  sed -n 's/^FROM[[:space:]][[:space:]]*//p' "$(cs_modelfile "$1")" | head -n 1 | tr -d '\r'
}

# Fail unless the tag has a Modelfile with a FROM line and a header matching VERSION.
cs_check_tag() {
  local tag="$1" file
  file="$(cs_modelfile "$tag")"
  if [ ! -f "$file" ]; then
    echo "ERROR: no Modelfile for tag '$tag'. Available: $(cs_tags | tr '\n' ' ')" >&2
    return 1
  fi
  if ! head -n 1 "$file" | grep -qF "v${CS_VERSION} "; then
    echo "ERROR: $file header does not match VERSION=${CS_VERSION}" >&2
    return 1
  fi
  if [ -z "$(cs_base "$tag")" ]; then
    echo "ERROR: $file has no FROM line" >&2
    return 1
  fi
}
