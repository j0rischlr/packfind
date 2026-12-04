#!/usr/bin/env bash
# Installe packfind dans ~/.local/bin (ou $PREFIX/bin).
set -euo pipefail

root=$(cd -- "$(dirname -- "$0")" && pwd)
prefix=${PREFIX:-$HOME/.local}
bindir=${prefix}/bin

mkdir -p -- "$bindir"
install -m 755 -- "${root}/packfind" "${bindir}/packfind"

printf 'packfind installé : %s\n' "${bindir}/packfind"
case ":${PATH}:" in
  *":${bindir}:"*) ;;
  *)
    printf 'Ajoutez %s au PATH, par exemple dans ~/.bashrc :\n' "$bindir"
    printf "  export PATH=\"%s:\$PATH\"\n" "$bindir"
    ;;
esac

# Ancienne installation sous le nom aurfind : on ne la touche pas.
if [[ -e "${bindir}/aurfind" ]]; then
  printf "Ancien binaire trouvé : %s/aurfind. Pour le retirer : rm '%s/aurfind'\n" "$bindir" "$bindir"
fi
