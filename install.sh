#!/usr/bin/env bash
# Installe packfind dans ~/.local (utilisateur) ou $PREFIX, et le raccourci
# du lanceur dans share/applications.
set -euo pipefail

root=$(cd -- "$(dirname -- "$0")" && pwd)
if [[ -n "${PREFIX:-}" ]]; then
  prefix=$PREFIX
elif [[ "${EUID:-$(id -u)}" -eq 0 ]]; then
  prefix=/usr/local
else
  prefix=${HOME}/.local
fi
bindir=${prefix}/bin
appdir=${prefix}/share/applications

mkdir -p -- "$bindir" "$appdir"
install -m 755 -- "${root}/packfind" "${bindir}/packfind"
sed "s|^Exec=packfind|Exec=${bindir}/packfind|" "${root}/packfind.desktop" >"${appdir}/packfind.desktop"
chmod 644 -- "${appdir}/packfind.desktop"

printf 'packfind installé : %s\n' "${bindir}/packfind"
printf 'raccourci du lanceur : %s\n' "${appdir}/packfind.desktop"
case ":${PATH}:" in
  *":${bindir}:"*) ;;
  *)
    printf 'Ajoutez %s au PATH, par exemple dans ~/.bashrc :\n' "$bindir"
    printf "  export PATH=\"%s:\$PATH\"\n" "$bindir"
    ;;
esac

if command -v update-desktop-database >/dev/null 2>&1; then
  update-desktop-database -- "$appdir" 2>/dev/null || true
fi

# Ancienne installation sous le nom aurfind : on ne la touche pas.
if [[ -e "${bindir}/aurfind" ]]; then
  printf "Ancien binaire trouvé : %s/aurfind. Pour le retirer : rm '%s/aurfind'\n" "$bindir" "$bindir"
fi
