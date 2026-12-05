#!/bin/bash
# Exécuté dans l'image archlinux, en tant qu'utilisateur non root.
set -euo pipefail

packfind=/src/packfind
export PATH="/usr/bin:/usr/local/bin:$PATH"
export PACKFIND_CACHE_TTL="${PACKFIND_CACHE_TTL:-43200}"

fail() {
  printf 'ÉCHEC docker: %s\n' "$1" >&2
  exit 1
}

step() {
  printf '== %s\n' "$1"
}

step "assistants"
command -v yay >/dev/null || fail "yay absent"
command -v paru >/dev/null || fail "paru absent"
command -v fzf >/dev/null || fail "fzf absent"
command -v pacman >/dev/null || fail "pacman absent"

step "version et aide"
ver=$("$packfind" --version)
grep -q '^packfind 1.0.0$' <<< "$ver" || fail "version : $ver"
help=$("$packfind" --help)
grep -q -F -- '--review' <<< "$help" || fail "aide"
grep -q -F -- '--flatpak' <<< "$help" || fail "aide sans --flatpak"

step "yay -Siia (aperçu AUR)"
preview=$("$packfind" --preview yay)
grep -q '^Source' <<< "$preview" || fail "fiche yay sans source : $preview"
grep -q 'yay' <<< "$preview" || fail "fiche yay sans nom"

step "paru -Siia"
preview=$(AUR_HELPER=paru "$packfind" --preview yay)
grep -q '^Source' <<< "$preview" || fail "fiche paru : $preview"

step "yay -Sii dépôt officiel"
preview=$("$packfind" --preview core/filesystem)
grep -E -i -q 'filesystem' <<< "$preview" || fail "fiche filesystem : $preview"

step "PKGBUILD yay"
pkg=$("$packfind" --pkgbuild yay)
grep -q 'pkgname=yay' <<< "$pkg" || fail "PKGBUILD yay illisible : $(printf '%s\n' "$pkg" | head -n 20)"

step "PKGBUILD paru"
pkg=$(AUR_HELPER=paru "$packfind" --pkgbuild yay)
grep -q 'pkgname=yay' <<< "$pkg" || fail "PKGBUILD paru illisible : $(printf '%s\n' "$pkg" | head -n 20)"

step "liste AUR via yay"
"$packfind" --refresh --list > /tmp/aur-yay.list
n=$(wc -l < /tmp/aur-yay.list)
[[ "$n" -gt 10000 ]] || fail "liste AUR trop courte : $n"
awk -F '\t' '$1 == "yay" { found = 1 } END { exit !found }' /tmp/aur-yay.list \
  || fail "la liste AUR ne contient pas yay"
awk -F '\t' '$1 == "yay-bin" { found = 1 } END { exit !found }' /tmp/aur-yay.list \
  || fail "la liste AUR ne contient pas yay-bin"

step "marque des paquets installés"
marked=$(awk -F '\t' '$1 == "yay-bin" { print }' /tmp/aur-yay.list)
grep -q 'installé' <<< "$marked" || fail "yay-bin devrait être marqué installé : $marked"
plain=$(awk -F '\t' '$1 == "yay" { print }' /tmp/aur-yay.list)
[[ "$plain" == "yay" ]] || fail "yay (non installé) ne doit pas être marqué : $plain"

step "cache"
cache=${XDG_CACHE_HOME:-$HOME/.cache}/packfind/list-aur-yay.txt
[[ -s "$cache" ]] || fail "cache absent"
stamp=$(stat -c %Y "$cache")
sleep 1
"$packfind" --list >/dev/null
[[ "$(stat -c %Y "$cache")" == "$stamp" ]] || fail "le second appel a réécrit le cache"
sleep 1
"$packfind" --refresh --list >/dev/null
[[ "$(stat -c %Y "$cache")" != "$stamp" ]] || fail "--refresh n'a pas réécrit le cache"

step "filtre non interactif"
filtered=$("$packfind" --list yay-bin)
printf '%s\n' "$filtered" | awk -F '\t' '$1 == "yay-bin" { found = 1 } END { exit !found }' \
  || fail "fzf --filter n'a pas gardé yay-bin"

step "liste dépôts + AUR"
"$packfind" --all --refresh --list > /tmp/aur-all.list
grep -q -x 'aur/yay' /tmp/aur-all.list || grep -q '^aur/yay[[:space:]]' /tmp/aur-all.list \
  || fail "aur/yay absent du mode --all"
grep -E -q '^(core|extra)/filesystem([[:space:]]|$)' /tmp/aur-all.list \
  || fail "filesystem officiel absent"
marked_fs=$(awk -F '\t' '$1 ~ /\/filesystem$/ { print }' /tmp/aur-all.list)
grep -q 'installé' <<< "$marked_fs" || fail "filesystem installé non marqué : $marked_fs"

step "liste AUR via paru"
n=$(AUR_HELPER=paru "$packfind" --refresh --list | wc -l)
[[ "$n" -gt 10000 ]] || fail "liste paru trop courte : $n"

step "dry-run sans installer"
cmd=$("$packfind" --dry-run --select yay-bin)
[[ "$cmd" == "yay -S --noconfirm aur/yay-bin" ]] || fail "dry-run yay : $cmd"
cmd=$(AUR_HELPER=paru "$packfind" --dry-run --select yay-bin)
[[ "$cmd" == "paru -S --noconfirm aur/yay-bin" ]] || fail "dry-run paru : $cmd"
cmd=$("$packfind" --remove --dry-run --select bash)
[[ "$cmd" == "sudo pacman -Rns --noconfirm bash" ]] || fail "dry-run retrait : $cmd"
pacman -Qi bash >/dev/null || fail "le dry-run a retiré bash"

step "mode pacman"
cmd=$("$packfind" --pacman --dry-run --select bash)
[[ "$cmd" == "sudo pacman -S --noconfirm bash" ]] || fail "dry-run --pacman : $cmd"
preview=$("$packfind" --pacman --preview bash)
printf '%s
' "$preview" | grep -q -i bash || fail "aperçu --pacman bash"
"$packfind" --pacman --list >/tmp/pacman-list.txt
grep -q 'bash' /tmp/pacman-list.txt || fail "liste --pacman sans bash"

step "flatpak absent ou sans Flathub : message clair"
if ! command -v flatpak >/dev/null 2>&1; then
  sudo pacman -S --noconfirm --needed flatpak
fi
empty_home=$(mktemp -d)
err=$(HOME="$empty_home" XDG_CACHE_HOME="$empty_home/.cache" "$packfind" --flatpak --list 2>&1 >/dev/null) \
  && fail "--flatpak sans Flathub doit échouer"
grep -q "Flathub n'est pas configuré" <<< "$err" || fail "message Flathub absent : $err"
grep -q 'flatpak remote-add --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo' <<< "$err" \
  || fail "commande remote-add absente : $err"
rm -rf -- "$empty_home"

step "flatpak : liste Flathub (réseau requis)"
flatpak remote-add --user --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo
"$packfind" --flatpak --refresh --list > /tmp/flatpak.list
n=$(wc -l < /tmp/flatpak.list)
[[ "$n" -gt 500 ]] || fail "liste Flathub trop courte : $n"
awk -F '\t' '$1 == "org.mozilla.firefox" { found = 1 } END { exit !found }' /tmp/flatpak.list \
  || fail "la liste Flathub ne contient pas org.mozilla.firefox"
[[ -s "${XDG_CACHE_HOME:-$HOME/.cache}/packfind/list-flatpak.txt" ]] || fail "cache Flatpak absent"
rows=$("$packfind" --flatpak --list --rows)
grep -q 'Application:' <<< "${rows%%$'\n'*}" || fail "en-tête Flatpak"

step "flatpak : fiche remote-info"
preview=$("$packfind" --flatpak --preview org.mozilla.firefox)
grep -q 'Identifiant : org.mozilla.firefox' <<< "$preview" || fail "fiche Flatpak : $preview"
grep -q 'Installé    : non' <<< "$preview" || fail "fiche Flatpak : état : $preview"

step "flatpak : dry-run installation et retrait"
cmd=$("$packfind" --flatpak --dry-run --select org.mozilla.firefox)
[[ "$cmd" == "flatpak install --user -y flathub org.mozilla.firefox" ]] || fail "dry-run flatpak : $cmd"
cmd=$("$packfind" --remove --flatpak --dry-run --select org.mozilla.firefox)
[[ "$cmd" == "flatpak uninstall -y org.mozilla.firefox" ]] || fail "dry-run retrait flatpak : $cmd"

step "sélecteur fzf sur un terminal"
if ! command -v expect >/dev/null 2>&1; then
  sudo pacman -S --noconfirm --needed expect
fi
exp=$(mktemp)
cat >"$exp" <<EOF
set timeout 30
log_user 0
set stty_init "rows 40 cols 120"
spawn -noecho env TERM=xterm-256color $packfind --aur --dry-run yay-bin
expect {
  -re {[1-9][0-9]*/[1-9]} {}
  timeout {
    puts stderr "fzf sans résultat"
    puts stderr [string range \$expect_out(buffer) end-500 end]
    exit 2
  }
}
after 300
send "\\r"
set matched 0
expect {
  -re {yay -S --noconfirm aur/[^ \r\n]+} { set matched 1; exp_continue }
  eof {}
  timeout {
    if {!\$matched} {
      puts stderr "commande absente après Entrée"
      puts stderr [string range \$expect_out(buffer) end-500 end]
      exit 3
    }
  }
}
if {!\$matched} {
  puts stderr "commande absente après Entrée"
  exit 3
}
exit 0
EOF
expect "$exp" || fail "fzf réel n'a pas produit de commande"
rm -f -- "$exp"

step "makepkg"
work=$(mktemp -d)
cp /src/packfind /src/LICENSE /src/PKGBUILD "$work/"
(
  cd "$work"
  makepkg --noconfirm
)
sudo pacman -U --noconfirm "$work"/*.pkg.tar.zst
installed_ver=$(/usr/bin/packfind --version)
grep -q '^packfind 1.0.0$' <<< "$installed_ver" || fail "le paquet installé ne répond pas : $installed_ver"

printf 'tests docker : ok\n'
