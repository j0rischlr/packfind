#!/usr/bin/env bash
# Installe packfind dans ~/.local (utilisateur) ou $PREFIX, le raccourci
# du lanceur dans share/applications, et l'icône dans le thème hicolor.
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
hicolor=${prefix}/share/icons/hicolor
icondir=${hicolor}/scalable/apps

mkdir -p -- "$bindir" "$appdir" "$icondir"
install -m 755 -- "${root}/packfind" "${bindir}/packfind"
install -m 644 -- "${root}/packfind.svg" "${icondir}/packfind.svg"
# Exec et Icon en chemin absolu : Walker (et d'autres lanceurs) ne
# résolvent pas toujours Icon=packfind dans ~/.local/share/icons.
sed -e "s|^Exec=packfind|Exec=${bindir}/packfind|" \
    -e "s|^Icon=packfind\$|Icon=${icondir}/packfind.svg|" \
    "${root}/packfind.desktop" >"${appdir}/packfind.desktop"
chmod 644 -- "${appdir}/packfind.desktop"

printf 'packfind installé : %s\n' "${bindir}/packfind"
printf 'raccourci du lanceur : %s\n' "${appdir}/packfind.desktop"
printf 'icône : %s\n' "${icondir}/packfind.svg"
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
if command -v gtk-update-icon-cache >/dev/null 2>&1; then
  gtk-update-icon-cache -q -t -f -- "$hicolor" 2>/dev/null || true
fi

# Ancienne installation sous le nom aurfind : on ne la touche pas.
if [[ -e "${bindir}/aurfind" ]]; then
  printf "Ancien binaire trouvé : %s/aurfind. Pour le retirer : rm '%s/aurfind'\n" "$bindir" "$bindir"
fi
