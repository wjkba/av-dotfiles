#!/bin/sh
# AV cloud dotfiles: config panel -> Dotfiles -> Script, path install.sh.
# av-dotfiles runs it from a checkout in ~/.dotfiles, in the coordinator's home (every
# 30 minutes) and in each new sandbox image as `dev`. It installs:
#   skills/*   -> ~/.agents/skills/<name>   (the coordinator's opencode reads this path)
#   AGENTS.md  -> ~/.config/opencode/AGENTS.md (global instructions)
# Only the skills this repository installed are replaced or removed; others stay.
set -eu

# On a laptop this would overwrite ~/.agents/skills and the global AGENTS.md.
if ! command -v av-dotfiles > /dev/null 2>&1 && [ -z "${AV_DOTFILES_FORCE:-}" ]; then
  echo "install.sh: not an AV coordinator or sandbox (no av-dotfiles); set AV_DOTFILES_FORCE=1 to run anyway" >&2
  exit 1
fi

here=$(cd "$(dirname "$0")" && pwd)
skills=$HOME/.agents/skills
manifest=$skills/.av-dotfiles
mkdir -p "$skills" "$HOME/.config/opencode"

# Remove what the previous run installed, so a skill deleted here disappears there too.
if [ -f "$manifest" ]; then
  while IFS= read -r name; do
    case $name in '' | */* | . | ..) continue ;; esac
    rm -rf "${skills:?}/$name"
  done < "$manifest"
fi

: > "$manifest.new"
for dir in "$here"/skills/*/; do
  name=$(basename "$dir")
  rm -rf "${skills:?}/$name"
  cp -R "$dir" "$skills/$name"
  echo "$name" >> "$manifest.new"
done
mv "$manifest.new" "$manifest"

cp "$here/AGENTS.md" "$HOME/.config/opencode/AGENTS.md"
echo "av-dotfiles: installed $(wc -l < "$manifest") skills and AGENTS.md"
