#!/bin/bash
# Tests non interactifs d'packfind, avec de faux yay, paru, pacman, fzf et sudo.
set -euo pipefail

root=$(cd -- "$(dirname -- "$0")/.." && pwd)
packfind=${root}/packfind
sandbox=""

fail() {
  printf 'ÉCHEC: %s\n' "$1" >&2
  exit 1
}

cleanup() {
  if [[ -n "$sandbox" && -d "$sandbox" ]]; then
    rm -rf -- "$sandbox"
  fi
}
trap cleanup EXIT

assert_contains() {
  local haystack=$1
  local needle=$2
  local desc=$3
  if ! printf '%s\n' "$haystack" | grep -q -F -- "$needle"; then
    printf 'sortie :\n%s\n' "$haystack" >&2
    fail "$desc"
  fi
}

assert_not_contains() {
  local haystack=$1
  local needle=$2
  local desc=$3
  if printf '%s\n' "$haystack" | grep -q -F -- "$needle"; then
    printf 'sortie :\n%s\n' "$haystack" >&2
    fail "$desc"
  fi
}

count_exact() {
  local file=$1
  local needle=$2
  local n=0
  if [[ -s "$file" ]]; then
    n=$(grep -c -F -x -- "$needle" "$file" || true)
  fi
  printf '%s\n' "$n"
}

setup() {
  if [[ -n "$sandbox" && -d "$sandbox" ]]; then
    rm -rf -- "$sandbox"
  fi
  sandbox=$(mktemp -d)
  mkdir -p -- "$sandbox/bin" "$sandbox/home" "$sandbox/cache" "$sandbox/logs"
  export HOME="$sandbox/home"
  export XDG_CACHE_HOME="$sandbox/cache"
  export PACKFIND_YAY_LOG="$sandbox/logs/yay"
  export PACKFIND_PARU_LOG="$sandbox/logs/paru"
  export PACKFIND_PACMAN_LOG="$sandbox/logs/pacman"
  export PACKFIND_FZF_LOG="$sandbox/logs/fzf"
  export PACKFIND_SUDO_LOG="$sandbox/logs/sudo"
  export PACKFIND_MENU_LOG="$sandbox/logs/menu"
  export PACKFIND_FLATPAK_LOG="$sandbox/logs/flatpak"
  export PACKFIND_FLATPAK_MOCK="$sandbox/flatpak.mock"
  export PACKFIND_FLATPAK_BIN="$sandbox/bin/flatpak"
  export PACKFIND_FP_ADDED="$sandbox/logs/fp-added"
  export PACKFIND_PACMAN_REMOVED="$sandbox/logs/pacman-removed"
  export PACKFIND_FP_REMOVED="$sandbox/logs/fp-removed"
  export PACKFIND_FZF_PICKED="$sandbox/logs/fzf-picked"
  export PACKFIND_FZF_INPUT="$sandbox/logs/fzf-input"
  unset AUR_HELPER PACKFIND_PICK NO_COLOR PACKFIND_CACHE_TTL PACKFIND_FAKE_HEADER PACKFIND_NO_BANNER PACKFIND_YAY_SLEEP PACKFIND_MENU_PICK PACKFIND_PTY_ANSWERS PACKFIND_FZF_KEY PACKFIND_FP_REMOTES PACKFIND_FP_INFO_FAIL PACKFIND_FP_INFO_SLEEP PACKFIND_FP_LIST_FAIL PACKFIND_FP_NOT_INSTALLED PACKFIND_FLATPAK_SCOPE PACKFIND_FLATPAK_TIMEOUT PACKFIND_LAUNCHER PACKFIND_ALREADY_TERMINAL TERMINAL
  : >"$PACKFIND_YAY_LOG"
  : >"$PACKFIND_PARU_LOG"
  : >"$PACKFIND_PACMAN_LOG"
  : >"$PACKFIND_FZF_LOG"
  : >"$PACKFIND_SUDO_LOG"
  : >"$PACKFIND_MENU_LOG"
  : >"$PACKFIND_FLATPAK_LOG"
  : >"$PACKFIND_FP_ADDED"
  : >"$PACKFIND_PACMAN_REMOVED"
  : >"$PACKFIND_FP_REMOVED"
  rm -f -- "$PACKFIND_FZF_PICKED" "$PACKFIND_FZF_PICKED".*

  ln -sfn /bin/bash "$sandbox/bin/bash"
  local tool path
  for tool in awk sort mktemp mkdir mv rm sed grep head tail cat date stat readlink basename sleep kill cut timeout cp chmod tr; do
    path=$(command -v "$tool")
    [[ -n "$path" ]] || fail "outil système manquant : $tool"
    ln -sfn "$path" "$sandbox/bin/$tool"
  done

  cat >"$sandbox/bin/yay" <<'EOF'
#!/bin/bash
set -euo pipefail
printf '%s\n' "$*" >> "${PACKFIND_YAY_LOG:?}"
case "${1:-}" in
  -Slqa)
    if [[ -n "${PACKFIND_YAY_SLEEP:-}" ]]; then
      sleep "$PACKFIND_YAY_SLEEP"
    fi
    printf '%s\n' alpha beta yay firefox firejail 'pas un nom' 'foo;bar'
    ;;
  -Sl)
    if [[ -n "${PACKFIND_YAY_SLEEP:-}" ]]; then
      sleep "$PACKFIND_YAY_SLEEP"
    fi
    printf '%s\n' \
      'extra bash 5.2.1-1' \
      'aur yay 12.3.5-1' \
      'core filesystem 2024.09.1-1' \
      'aur firejail 1.2-1' \
      'bogus' \
      'extra bad$name 1-1'
    ;;
  -Siia)
    cat <<INFO
Repository      : aur
Name            : ${2:-}
Version         : 12.3.5-1
Description     : Yet another yogurt. Pacman wrapper and AUR helper
                  written in go.
URL             : https://github.com/Jguer/yay
AUR URL         : https://aur.archlinux.org/packages/${2:-}
Licenses        : GPL-3.0-or-later
Depends On      : pacman>5  git
Make Deps       : go
Optional Deps   : sudo
                  doas
Conflicts With  : yay
Maintainer      : jguer
Votes           : 2400
Popularity      : 18.42
First Submitted : Sat 01 Oct 2016
Last Modified   : Mon 01 Dec 2025
Out-of-date     : No
INFO
    ;;
  -Sii)
    printf 'Repository : extra\nName : %s\nVersion : 1-1\n' "${2:-}"
    ;;
  -Gpa)
    if [[ "${PACKFIND_FAKE_HEADER:-1}" == 0 ]]; then
      printf '# Maintainer: test\npkgname=%s\n' "${2:-}"
    else
      printf ':: téléchargement\nligne2\nligne3\nligne4\npkgname=%s\n' "${2:-}"
    fi
    ;;
  -Gp)
    printf 'pkgname=%s\n' "${2:-}"
    ;;
  -S)
    printf 'installé-faux %s\n' "$*"
    ;;
  *)
    printf 'yay inattendu : %s\n' "$*" >&2
    exit 1
    ;;
esac
EOF

  cat >"$sandbox/bin/paru" <<'EOF'
#!/bin/bash
set -euo pipefail
printf '%s\n' "$*" >> "${PACKFIND_PARU_LOG:?}"
case "${1:-}" in
  -Slqa)
    printf '%s\n' alpha paru-pkg
    ;;
  -Sl)
    printf '%s\n' 'extra bash 1-1' 'aur paru-pkg 1-1'
    ;;
  -Siia)
    printf 'Repository : aur-paru\nName : %s\n' "${2:-}"
    ;;
  -Sii)
    printf 'paru Repository : extra\nName : %s\n' "${2:-}"
    ;;
  -Gp)
    printf '# Maintainer: paru\npkgname=%s\n' "${2:-}"
    ;;
  -S)
    printf 'installé-faux %s\n' "$*"
    ;;
  *)
    printf 'paru inattendu : %s\n' "$*" >&2
    exit 1
    ;;
esac
EOF

  cat >"$sandbox/bin/pacman" <<'EOF'
#!/bin/bash
set -euo pipefail
printf '%s\n' "$*" >> "${PACKFIND_PACMAN_LOG:?}"
filter_pacman_removed() {
  if [[ ! -s "${PACKFIND_PACMAN_REMOVED:-}" ]]; then
    cat
    return 0
  fi
  grep -F -x -v -f "$PACKFIND_PACMAN_REMOVED" || true
}
package_was_removed() {
  local name=$1
  [[ -s "${PACKFIND_PACMAN_REMOVED:-}" ]] && grep -F -x -q -- "$name" "$PACKFIND_PACMAN_REMOVED"
}
filter_installed_query() {
  local line name
  while IFS= read -r line; do
    name=${line%% *}
    package_was_removed "$name" && continue
    printf '%s\n' "$line"
  done
}
case "${1:-}" in
  -Qq)
    { printf '%s\n' yay filesystem vim
    } | filter_pacman_removed
    ;;
  -Qqe)
    { printf '%s\n' yay vim
    } | filter_pacman_removed
    ;;
  -Qqen)
    { printf '%s\n' vim
    } | filter_pacman_removed
    ;;
  -Qqem)
    { printf '%s\n' yay
    } | filter_pacman_removed
    ;;
  -Qen)
    { printf '%s\n' 'vim 9.1-1'
    } | filter_installed_query
    ;;
  -Qem)
    { printf '%s\n' 'yay 12.3.5-1'
    } | filter_installed_query
    ;;
  -Qn)
    { printf '%s\n' 'bash 5.2.37-1' 'filesystem 2024.09.1-1' 'vim 9.1-1'
    } | filter_installed_query
    ;;
  -Qm)
    { printf '%s\n' 'yay 12.3.5-1'
    } | filter_installed_query
    ;;
  -Sl)
    printf '%s\n' \
      'extra bash 5.2.1-1' \
      'core filesystem 2024.09.1-1' \
      'extra vim 9.1-1' \
      'extra firejail 1.2-1' \
      'bogus' \
      'extra bad$name 1-1'
    ;;
  -Si)
    cat <<INFO
Dépôt                     : extra
Nom                       : ${2#*/}
Version                   : 5.2.37-1
Description               : The GNU Bourne Again shell
Architecture              : x86_64
URL                       : https://www.gnu.org/software/bash/bash.html
Licences                  : GPL-3.0-or-later
Groupes                   : Aucun
Dépend de                 : readline  libreadline.so=8-64  glibc  ncurses
Dépendances opt.          : bash-completion: for tab completion
Conflits avec             : Aucun
Taille du téléchargement  : 1,82 MiB
Taille installée          : 9,34 MiB
Paqueteur                 : Someone <x@archlinux.org>
INFO
    ;;
  -S)
    for a in "$@"; do
      if [[ "$a" == "flatpak" && -n "${PACKFIND_FLATPAK_BIN:-}" && -f "${PACKFIND_FLATPAK_MOCK:-}" ]]; then
        cp -- "$PACKFIND_FLATPAK_MOCK" "$PACKFIND_FLATPAK_BIN"
        chmod 755 "$PACKFIND_FLATPAK_BIN"
      fi
    done
    printf 'installé-faux %s\n' "$*"
    ;;
  -Q)
    case "${2:-}" in
      --) shift ;;
    esac
    case "${2:-}" in
      yay|vim|bash|filesystem)
        if package_was_removed "${2}"; then
          exit 1
        fi
        case "${2}" in
          yay) printf 'yay 12.3.5-1\n' ;;
          vim) printf 'vim 9.1-1\n' ;;
          bash) printf 'bash 5.2.37-1\n' ;;
          filesystem) printf 'filesystem 2024.09.1-1\n' ;;
        esac
        ;;
      *) exit 1 ;;
    esac
    ;;
  -Qi)
    printf 'Nom                       : %s\n' "${2:-}"
    printf 'Version                   : 9.1-1\n'
    printf 'Description               : paquet installé de test\n'
    ;;
  -Rns)
    for a in "$@"; do
      [[ "$a" == -* ]] && continue
      [[ -n "${PACKFIND_PACMAN_REMOVED:-}" ]] && printf '%s\n' "$a" >>"$PACKFIND_PACMAN_REMOVED"
    done
    printf 'retrait %s\n' "$*"
    ;;
  *)
    printf 'pacman inattendu : %s\n' "$*" >&2
    exit 1
    ;;
esac
EOF

  cat >"$sandbox/bin/sudo" <<'EOF'
#!/bin/bash
set -euo pipefail
printf '%s\n' "$*" >> "${PACKFIND_SUDO_LOG:?}"
if [[ "${1:-}" == "-v" || "${1:-}" == "-n" ]]; then
  exit 0
fi
exec "$@"
EOF

  cat >"$sandbox/bin/fzf" <<'EOF'
#!/bin/bash
set -euo pipefail
if [[ "${1:-}" == "--version" ]]; then
  printf '%s (test)\n' "${PACKFIND_FZF_VERSION:-0.75.0}"
  exit 0
fi
if [[ "${1:-}" == "--help" ]]; then
  printf '    --highlight-line\n    --gutter=CHAR\n    --wrap-sign=STR\n'
  exit 0
fi
if [[ "${1:-}" == "--filter" ]]; then
  query=${2:-}
  if [[ -z "$query" ]]; then
    cat
    exit 0
  fi
  grep -F -- "$query" || true
  exit 0
fi
is_menu=0
for arg in "$@"; do
  if [[ "$arg" == "source > " ]]; then
    is_menu=1
    break
  fi
done
if ((is_menu)); then
  {
    printf '%q ' "$@"
    printf '\n'
  } >> "${PACKFIND_FZF_LOG:?}"
  cat >"${PACKFIND_MENU_LOG:?}"
  if [[ -n "${PACKFIND_MENU_PICK:-}" ]]; then
    printf '%s\n' "$PACKFIND_MENU_PICK"
    exit 0
  fi
  exit 1
fi
{
  printf '%q ' "$@"
  printf '\n'
} >> "${PACKFIND_FZF_LOG:?}"
# Sauvegarde l'entrée (pour vérifier le rafraîchissement des marques).
if [[ -n "${PACKFIND_FZF_INPUT:-}" ]]; then
  cat >"$PACKFIND_FZF_INPUT"
  if [[ -r "$PACKFIND_FZF_INPUT" && -n "${PACKFIND_FZF_INPUT}.1" ]]; then
    if [[ -e "${PACKFIND_FZF_INPUT}.1" ]]; then
      cp -- "$PACKFIND_FZF_INPUT" "${PACKFIND_FZF_INPUT}.2"
    else
      cp -- "$PACKFIND_FZF_INPUT" "${PACKFIND_FZF_INPUT}.1"
    fi
  fi
else
  cat >/dev/null
fi
want_expect=0
prev=""
for arg in "$@"; do
  if [[ "$arg" == --expect || "$arg" == --expect=* || "$prev" == --expect ]]; then
    want_expect=1
  fi
  prev=$arg
done
if [[ -n "${PACKFIND_PICK:-}" ]]; then
  # $(fzf) tourne dans un sous-shell : le PPID change à chaque ouverture.
  # On identifie le processus packfind (grand-parent) pour n'offrir le choix qu'une fois.
  owner=$PPID
  if [[ -r "/proc/$PPID/stat" ]]; then
    owner=$(awk '{ print $4 }' /proc/$PPID/stat)
  fi
  if [[ -n "${PACKFIND_FZF_PICKED:-}" && -e "${PACKFIND_FZF_PICKED}.$owner" ]]; then
    exit 1
  fi
  [[ -n "${PACKFIND_FZF_PICKED:-}" ]] && : >"${PACKFIND_FZF_PICKED}.$owner"
  if ((want_expect)); then
    printf '%s\n' "${PACKFIND_FZF_KEY-}"
  fi
  printf '%s\n' "$PACKFIND_PICK"
  exit 0
fi
exit 1
EOF

  cat >"$sandbox/bin/flatpak" <<'EOF'
#!/bin/bash
# Faux flatpak : Flathub configuré en --system par défaut (PACKFIND_FP_REMOTES
# = « user », « system », « user system » ou vide), applications installées :
# org.mozilla.firefox et com.spotify.Client.
set -euo pipefail
printf '%s\n' "$*" >> "${PACKFIND_FLATPAK_LOG:?}"
remotes=${PACKFIND_FP_REMOTES-system}
if [[ -s "${PACKFIND_FP_ADDED:-}" ]]; then
  remotes="$remotes $(tr '\n' ' ' <"$PACKFIND_FP_ADDED")"
fi
orig=$*
cmd=${1:-}
shift || true
scope=""
args=()
for a in "$@"; do
  case "$a" in
    --user) scope=user ;;
    --system) scope=system ;;
    *) args+=("$a") ;;
  esac
done
set -- "${args[@]+"${args[@]}"}"
case "$cmd" in
  remotes)
    for r in $remotes; do
      if [[ "$r" == "$scope" ]]; then
        printf 'flathub\n'
      fi
    done
    ;;
  remote-ls)
    if [[ -n "${PACKFIND_FP_LIST_FAIL:-}" ]]; then
      printf 'error: pas de réseau\n' >&2
      exit 1
    fi
    printf '%s\t%s\t%s\t%s\n' \
      org.mozilla.firefox Firefox 133.0 'Fast, Private & Safe Web Browser' \
      com.spotify.Client Spotify 1.2.52 'Online music streaming service' \
      org.gimp.GIMP 'GNU Image Manipulation Program' 2.10.38 'Create images and edit photographs' \
      org.videolan.VLC VLC '' 'Multimedia player' \
      'pas un id' Intrus 1 'ligne invalide'
    ;;
  list)
    filter_fp() {
      if [[ ! -s "${PACKFIND_FP_REMOVED:-}" ]]; then
        cat
        return 0
      fi
      awk -F '\t' -v rem="$PACKFIND_FP_REMOVED" '
        BEGIN { while ((getline l < rem) > 0) if (l != "") skip[l] = 1; close(rem) }
        !($1 in skip) { print }
      '
    }
    case "$*" in
      *application,name,version*)
        printf '%s\t%s\t%s\n' org.mozilla.firefox Firefox 133.0 com.spotify.Client Spotify 1.2.52 | filter_fp
        ;;
      *application,version*)
        printf '%s\t%s\n' org.mozilla.firefox 133.0 com.spotify.Client 1.2.52 | filter_fp
        ;;
      *)
        printf '%s\n' org.mozilla.firefox com.spotify.Client | filter_fp
        ;;
    esac
    ;;
  remote-info | info)
    if [[ -n "${PACKFIND_FP_INFO_SLEEP:-}" ]]; then
      sleep "$PACKFIND_FP_INFO_SLEEP"
    fi
    if [[ -n "${PACKFIND_FP_INFO_FAIL:-}" ]]; then
      printf 'error: Flathub injoignable\n' >&2
      exit 1
    fi
    id=${args[${#args[@]} - 1]}
    cat <<INFO

Firefox - Fast, Private & Safe Web Browser

          ID: ${id}
         Ref: app/${id}/x86_64/stable
        Arch: x86_64
      Branch: stable
     Version: 133.0
     License: MPL-2.0
      Origin: flathub
  Collection: org.flathub.Stable
Installation: system
   Installed: 262,0 MB
     Runtime: org.freedesktop.Platform/x86_64/24.08
         Sdk: org.freedesktop.Sdk/x86_64/24.08

      Commit: 0123456789abcdef
     Subject: Update to 133.0 (abcdef01)
        Date: 2026-12-01 10:00:00 +0000
INFO
    ;;
  install)
    printf 'faux flatpak %s\n' "$orig"
    ;;
  uninstall)
    for a in "$@"; do
      [[ "$a" == -* ]] && continue
      [[ "$a" == flathub ]] && continue
      [[ -n "${PACKFIND_FP_REMOVED:-}" ]] && printf '%s\n' "$a" >>"$PACKFIND_FP_REMOVED"
    done
    printf 'faux flatpak %s\n' "$orig"
    ;;
  remote-add)
    if [[ -n "${PACKFIND_FP_ADDED:-}" ]]; then
      printf '%s\n' "${scope:-user}" >>"$PACKFIND_FP_ADDED"
    fi
    printf 'faux flatpak %s\n' "$orig"
    ;;
  *)
    printf 'flatpak inattendu : %s\n' "$cmd $*" >&2
    exit 1
    ;;
esac
EOF

  chmod 755 "$sandbox/bin/yay" "$sandbox/bin/paru" "$sandbox/bin/pacman" "$sandbox/bin/sudo" "$sandbox/bin/fzf" "$sandbox/bin/flatpak"
  cp -- "$sandbox/bin/flatpak" "$PACKFIND_FLATPAK_MOCK"
}


aur() {
  env PATH="$sandbox/bin" "$@"
}

stdout_of() {
  aur "$@" 2>"$sandbox/stderr"
}

expect_fail() {
  local needle=$1
  shift
  local err rc
  set +e
  err=$(aur "$@" 2>&1 1>/dev/null)
  rc=$?
  set -e
  if ((rc == 0)); then
    fail "réussite inattendue : $*"
  fi
  assert_contains "$err" "$needle" "message attendu pour : $*"
}

test_help_and_version() {
  setup
  local out
  out=$(stdout_of "$packfind" --version)
  [[ "$out" == "packfind 1.0.0" ]] || fail "version : $out"
  out=$(stdout_of "$packfind" --help)
  assert_contains "$out" "Tab" "l'aide doit décrire Tab"
  assert_contains "$out" "--review" "l'aide doit décrire --review"
  assert_contains "$out" "--no-banner" "l'aide doit décrire --no-banner"
  assert_contains "$out" "--pacman" "l'aide doit décrire --pacman"
  assert_contains "$out" "--aur" "l'aide doit décrire --aur"
  assert_contains "$out" "--installed" "l'aide doit décrire --installed"
  assert_contains "$out" "Paquets officiels (pacman)" "l'aide doit décrire le menu"
  assert_contains "$out" "Paquets installés" "l'aide doit décrire le 4e choix du menu"
  assert_contains "$out" "AUR_HELPER" "l'aide doit décrire AUR_HELPER"
  assert_contains "$out" "PACKFIND_NO_BANNER" "l'aide doit décrire PACKFIND_NO_BANNER"
  assert_contains "$out" "--from-launcher" "l'aide doit décrire --from-launcher"
  assert_contains "$out" "PACKFIND_LAUNCHER" "l'aide doit décrire PACKFIND_LAUNCHER"
}

test_missing_helper() {
  setup
  rm -f -- "$sandbox/bin/yay" "$sandbox/bin/paru"
  expect_fail "Aucun assistant AUR" "$packfind" --list
  expect_fail "yay-bin" "$packfind" --dry-run --select foo
}

test_missing_fzf_and_pacman() {
  setup
  rm -f -- "$sandbox/bin/fzf"
  expect_fail "fzf est introuvable" "$packfind"
  local out
  out=$(stdout_of "$packfind" --dry-run --select yay)
  assert_contains "$out" "aur/yay" "sans fzf, --select doit rester utilisable"

  rm -f -- "$sandbox/bin/pacman"
  expect_fail "pacman est introuvable" "$packfind" --list
}

test_bad_options() {
  setup
  expect_fail "Option inconnue" "$packfind" --nope
  expect_fail "incompatibles" "$packfind" --all --remove
  expect_fail "incompatibles" "$packfind" --remove --all
  expect_fail "incompatibles" "$packfind" --pacman --aur
  expect_fail "incompatibles" "$packfind" --aur --pacman
  expect_fail "incompatibles" "$packfind" --all --pacman
  expect_fail "incompatibles" "$packfind" --aur --all
  expect_fail "incompatibles" "$packfind" --installed --pacman
  expect_fail "incompatibles" "$packfind" --pacman --installed
  expect_fail "incompatibles" "$packfind" --installed --all
  expect_fail "incompatibles" "$packfind" --flatpak --installed
  expect_fail "--select" "$packfind" --list --select foo
  AUR_HELPER="sort" expect_fail "ni yay ni paru" "$packfind" --list
  AUR_HELPER=absent-helper expect_fail "introuvable" "$packfind" --list
  expect_fail "refusé" "$packfind" --dry-run --select 'foo;rm'
  PACKFIND_CACHE_TTL=abc expect_fail "nombre de secondes" "$packfind" --list
}

test_cache_and_markers() {
  setup
  local out n age_file
  out=$(stdout_of "$packfind" --list)
  n=$(count_exact "$PACKFIND_YAY_LOG" "-Slqa")
  [[ "$n" == 1 ]] || fail "premier appel -Slqa, obtenu $n"
  assert_contains "$out" $'yay\t' "yay installé doit être marqué"
  assert_contains "$out" $'\033[32minstallé' "la marque est en couleur"
  [[ $(printf '%s\n' "$out" | awk -F '\t' '$1 == "alpha" { print }') == "alpha" ]] || fail "alpha ne doit pas être marqué"
  assert_not_contains "$out" "pas un nom" "les lignes invalides sont écartées"
  assert_not_contains "$out" "foo;bar" "les noms dangereux sont écartés"

  out=$(stdout_of "$packfind" --list)
  n=$(count_exact "$PACKFIND_YAY_LOG" "-Slqa")
  [[ "$n" == 1 ]] || fail "le cache doit éviter un second -Slqa, obtenu $n"

  age_file=$XDG_CACHE_HOME/packfind/list-aur-yay.txt
  touch -d '3 days ago' "$age_file"
  out=$(stdout_of "$packfind" --list)
  n=$(count_exact "$PACKFIND_YAY_LOG" "-Slqa")
  [[ "$n" == 2 ]] || fail "un cache périmé doit être rechargé, obtenu $n"

  out=$(PACKFIND_CACHE_TTL=0 stdout_of "$packfind" --list)
  n=$(count_exact "$PACKFIND_YAY_LOG" "-Slqa")
  [[ "$n" == 3 ]] || fail "TTL 0 doit recharger, obtenu $n"

  out=$(stdout_of "$packfind" --refresh --list)
  n=$(count_exact "$PACKFIND_YAY_LOG" "-Slqa")
  [[ "$n" == 4 ]] || fail "--refresh doit recharger, obtenu $n"

  out=$(NO_COLOR=1 stdout_of "$packfind" --list)
  assert_contains "$out" $'yay\tinstallé' "NO_COLOR garde le mot installé"
  assert_not_contains "$out" $'\033[32m' "NO_COLOR retire la couleur"
}

test_filter_and_all_mode() {
  setup
  local out
  out=$(stdout_of "$packfind" --list fire)
  assert_contains "$out" "firefox" "le filtre garde firefox"
  assert_contains "$out" "firejail" "le filtre garde firejail"
  assert_not_contains "$out" "alpha" "le filtre écarte alpha"

  out=$(stdout_of "$packfind" --all --list)
  assert_contains "$out" "extra/bash" "le mode --all montre le dépôt"
  assert_contains "$out" "aur/yay" "le mode --all montre l'AUR"
  assert_contains "$out" "core/filesystem" "le mode --all montre core"
  assert_contains "$out" $'core/filesystem\t' "filesystem installé est marqué"
  assert_not_contains "$out" "bad\$name" "un nom invalide est écarté"
  local n
  n=$(count_exact "$PACKFIND_YAY_LOG" "-Sl")
  [[ "$n" == 1 ]] || fail "--all doit appeler -Sl, obtenu $n"
}

test_preview_and_pkgbuild() {
  setup
  local out
  out=$(stdout_of "$packfind" --preview yay)
  assert_contains "$out" "Nom         : yay" "l'aperçu AUR montre le nom"
  assert_contains "$out" "Version     : 12.3.5-1" "l'aperçu AUR montre la version"
  assert_contains "$out" "2400 votes · popularité 18.42" "l'aperçu AUR montre votes et popularité"
  assert_contains "$out" "Mainteneur  : jguer" "l'aperçu AUR montre le mainteneur"
  assert_contains "$out" "Mise à jour : Mon 01 Dec 2025" "l'aperçu AUR montre la date"
  assert_contains "$out" "Installé    : oui (12.3.5-1)" "l'aperçu AUR montre l'état installé"
  assert_contains "$out" "Dépendances : 2 (+2 optionnelles) · compilation : 1" "les dépendances sont résumées"
  assert_contains "$out" "written in go." "la description sur deux lignes est recollée"
  assert_not_contains "$out" "Licenses" "les licences sont retirées"
  assert_not_contains "$out" "Conflicts" "les conflits sont retirés"
  assert_not_contains "$out" "Périmé" "un paquet à jour n'est pas marqué périmé"
  [[ $(printf '%s\n' "$out" | wc -l) -le 12 ]] || fail "la fiche condensée doit rester courte"
  out=$(PACKFIND_PREVIEW_FULL=1 stdout_of "$packfind" --preview yay)
  assert_contains "$out" "Licenses" "PACKFIND_PREVIEW_FULL garde la fiche brute"
  [[ $(count_exact "$PACKFIND_YAY_LOG" "-Siia yay") == 2 ]] || fail "aperçu : -Siia yay"

  out=$(stdout_of "$packfind" --preview aur/yay)
  [[ $(count_exact "$PACKFIND_YAY_LOG" "-Siia yay") == 3 ]] || fail "aur/yay doit appeler -Siia sans le préfixe"

  out=$(stdout_of "$packfind" --preview extra/bash)
  assert_contains "$out" "Nom         : extra/bash" "l'aperçu dépôt garde dépôt/nom"
  [[ $(count_exact "$PACKFIND_YAY_LOG" "-Sii extra/bash") == 1 ]] || fail "aperçu dépôt : -Sii"

  out=$(stdout_of "$packfind" --remove --preview vim)
  assert_contains "$out" "Nom         : vim" "l'aperçu retrait utilise pacman -Qi"
  [[ $(count_exact "$PACKFIND_PACMAN_LOG" "-Qi vim") == 1 ]] || fail "pacman -Qi vim"
  [[ $(count_exact "$PACKFIND_YAY_LOG" "-Siia vim") == 0 ]] || fail "le retrait ne doit pas interroger l'AUR"

  out=$(stdout_of "$packfind" --pkgbuild yay)
  [[ "$out" == "pkgname=yay" ]] || fail "l'en-tête yay -Gpa doit être retiré, obtenu : $out"
  [[ $(count_exact "$PACKFIND_YAY_LOG" "-Gpa yay") == 1 ]] || fail "pkgbuild yay : -Gpa"

  out=$(PACKFIND_FAKE_HEADER=0 stdout_of "$packfind" --pkgbuild yay)
  assert_contains "$out" "# Maintainer: test" "un PKGBUILD propre est conservé"
  assert_contains "$out" "pkgname=yay" "le PKGBUILD propre garde pkgname"

  out=$(AUR_HELPER=paru stdout_of "$packfind" --pkgbuild paru-pkg)
  assert_contains "$out" "pkgname=paru-pkg" "paru -Gp imprime le PKGBUILD"
  [[ $(count_exact "$PACKFIND_PARU_LOG" "-Gp paru-pkg") == 1 ]] || fail "paru doit recevoir -Gp"
  [[ $(count_exact "$PACKFIND_YAY_LOG" "-Gpa paru-pkg") == 0 ]] || fail "paru ne doit pas appeler yay"
}

test_dry_run_and_fzf_args() {
  setup
  local out args
  PACKFIND_PICK=$'firefox\t\033[32minstallé\033[0m'
  export PACKFIND_PICK
  out=$(stdout_of "$packfind" --dry-run)
  [[ "$out" == "yay -S --noconfirm aur/firefox" ]] || fail "dry-run install : $out"
  args=$(cat "$PACKFIND_FZF_LOG")
  assert_contains "$args" "--multi" "fzf reçoit --multi"
  assert_contains "$args" "--preview" "fzf reçoit un aperçu"
  assert_contains "$args" "alt-b:change-preview\\(" "alt-b ouvre le PKGBUILD"
  assert_contains "$args" "ctrl-r:reload:" "ctrl-r rafraîchit"
  assert_contains "$args" "border:blue" "bordures en bleu ANSI (suit le thème du terminal)"
  assert_not_contains "$args" "#" "aucune couleur RVB codée en dur dans fzf"
  assert_contains "$args" "--height=100%" "le sélecteur prend le terminal"
  unset PACKFIND_PICK

  PACKFIND_PICK=$'alpha\nfirefox'
  export PACKFIND_PICK
  out=$(stdout_of "$packfind" --dry-run firefox)
  assert_contains "$out" "aur/alpha" "sélection multiple : alpha"
  assert_contains "$out" "aur/firefox" "sélection multiple : firefox"
  args=$(cat "$PACKFIND_FZF_LOG")
  assert_contains "$args" "--query" "la requête initiale est transmise à fzf"
  assert_contains "$args" "firefox" "le texte de la requête est transmis à fzf"
  unset PACKFIND_PICK

  out=$(stdout_of "$packfind" --all --dry-run --select 'extra/bash, aur/yay')
  [[ "$out" == "yay -S --noconfirm extra/bash aur/yay" ]] || fail "dry-run --all : $out"

  out=$(stdout_of "$packfind" --review --dry-run --select yay)
  [[ "$out" == "yay -S aur/yay" ]] || fail "dry-run --review : $out"

  out=$(stdout_of "$packfind" --remove --dry-run --select 'vim, filesystem')
  [[ "$out" == "sudo pacman -Rns --noconfirm vim filesystem" ]] || fail "dry-run retrait : $out"

  out=$(stdout_of "$packfind" --remove --review --dry-run --select vim)
  [[ "$out" == "sudo pacman -Rns vim" ]] || fail "retrait --review : $out"

  : >"$PACKFIND_FZF_LOG"
  PACKFIND_PICK=vim
  export PACKFIND_PICK
  out=$(stdout_of "$packfind" --remove --dry-run)
  args=$(cat "$PACKFIND_FZF_LOG")
  assert_contains "$args" "border:red" "le retrait est en rouge ANSI"
  assert_contains "$args" "--remove" "l'aperçu retrait passe par pacman"
  assert_contains "$args" "--preview" "l'aperçu retrait a une commande d'aperçu"
  assert_not_contains "$args" "alt-b:change-preview\\(" "le retrait n'ouvre pas de PKGBUILD"
  unset PACKFIND_PICK
}

test_cancel_and_execute() {
  setup
  local out n
  out=$(stdout_of "$packfind")
  [[ -z "$out" ]] || fail "annulation : stdout devrait être vide, obtenu $out"
  n=$(count_exact "$PACKFIND_YAY_LOG" "-S --noconfirm aur/beta")
  [[ "$n" == 0 ]] || fail "annulation : aucune installation"

  PACKFIND_PICK=beta
  export PACKFIND_PICK
  out=$(stdout_of "$packfind")
  unset PACKFIND_PICK
  n=$(count_exact "$PACKFIND_YAY_LOG" "-S --noconfirm aur/beta")
  [[ "$n" == 1 ]] || fail "l'installation doit appeler yay -S, obtenu $n"
  n=$(count_exact "$PACKFIND_SUDO_LOG" "-v")
  [[ "$n" == 1 ]] || fail "sudo -v doit être demandé, obtenu $n"
  assert_contains "$(cat "$sandbox/stderr")" "aur/beta" "la commande lancée est affichée"

  PACKFIND_PICK=vim
  export PACKFIND_PICK
  out=$(stdout_of "$packfind" --remove)
  unset PACKFIND_PICK
  assert_contains "$(cat "$PACKFIND_SUDO_LOG")" "pacman -Rns --noconfirm vim" "sudo pacman -Rns"
  assert_contains "$(cat "$PACKFIND_PACMAN_LOG")" "-Rns --noconfirm vim" "pacman a reçu -Rns"
}

test_prefer_yay_then_paru() {
  setup
  local out
  out=$(stdout_of "$packfind" --dry-run --select foo)
  [[ "$out" == "yay -S --noconfirm aur/foo" ]] || fail "yay est préféré : $out"
  out=$(AUR_HELPER=paru stdout_of "$packfind" --dry-run --select foo)
  [[ "$out" == "paru -S --noconfirm aur/foo" ]] || fail "AUR_HELPER=paru : $out"
  out=$(AUR_HELPER="$sandbox/bin/paru" stdout_of "$packfind" --preview paru-pkg)
  assert_contains "$out" "Source      : aur-paru" "un chemin AUR_HELPER=paru fonctionne"
}

test_remove_list() {
  setup
  local out
  out=$(stdout_of "$packfind" --remove --list)
  [[ "$out" == $'vim\nyay' ]] || fail "liste de retrait : $out"
}

test_install_script() {
  local prefix out desktop icon
  prefix=$(mktemp -d)
  out=$(PREFIX="$prefix" "${root}/install.sh")
  [[ -x "$prefix/bin/packfind" ]] || fail "install.sh ne rend pas le script exécutable"
  grep -q 'VERSION="1.0.0"' "$prefix/bin/packfind" || fail "install.sh a copié un autre fichier"
  assert_contains "$out" "$prefix/bin/packfind" "install.sh annonce le chemin"
  desktop=$prefix/share/applications/packfind.desktop
  [[ -f "$desktop" ]] || fail "install.sh doit poser packfind.desktop"
  grep -q "^Exec=${prefix}/bin/packfind --from-launcher$" "$desktop" || {
    printf 'desktop :\n' >&2
    cat "$desktop" >&2
    fail "install.sh doit écrire Exec avec le chemin absolu du binaire"
  }
  grep -q '^Terminal=false$' "$desktop" || fail "le raccourci ne doit pas compter sur Terminal=true"
  icon=$prefix/share/icons/hicolor/scalable/apps/packfind.svg
  [[ -f "$icon" ]] || fail "install.sh doit poser packfind.svg dans hicolor"
  cmp -s "${root}/packfind.svg" "$icon" || fail "l'icône installée doit être identique à packfind.svg"
  grep -q "^Icon=${icon}$" "$desktop" || {
    printf 'desktop :\n' >&2
    cat "$desktop" >&2
    fail "install.sh doit écrire Icon avec le chemin absolu du SVG (Walker)"
  }
  if command -v desktop-file-validate >/dev/null 2>&1; then
    desktop-file-validate "$desktop" || fail "desktop-file-validate a rejeté le raccourci installé par install.sh"
    desktop-file-validate "${root}/packfind.desktop" || fail "desktop-file-validate a rejeté packfind.desktop du dépôt"
  fi
  grep -q '^Icon=packfind$' "${root}/packfind.desktop" || fail "le .desktop du dépôt doit garder Icon=packfind"
  rm -rf -- "$prefix"
}

test_make_install() {
  local dest desktop icon
  if ! command -v make >/dev/null 2>&1; then
    printf 'make absent, test de make install ignoré\n'
    return 0
  fi
  dest=$(mktemp -d)
  make -C "$root" install DESTDIR="$dest" PREFIX=/usr
  [[ -x "$dest/usr/bin/packfind" ]] || fail "make install doit poser le binaire dans DESTDIR"
  desktop=$dest/usr/share/applications/packfind.desktop
  [[ -f "$desktop" ]] || fail "make install doit poser packfind.desktop dans DESTDIR"
  grep -q '^Exec=/usr/bin/packfind --from-launcher$' "$desktop" || {
    printf 'desktop :\n' >&2
    cat "$desktop" >&2
    fail "make install : Exec doit être /usr/bin/packfind, sans DESTDIR"
  }
  icon=$dest/usr/share/icons/hicolor/scalable/apps/packfind.svg
  [[ -f "$icon" ]] || fail "make install doit poser packfind.svg dans DESTDIR"
  cmp -s "${root}/packfind.svg" "$icon" || fail "make install : l'icône doit être identique à packfind.svg"
  grep -q '^Icon=/usr/share/icons/hicolor/scalable/apps/packfind.svg$' "$desktop" || {
    printf 'desktop :\n' >&2
    cat "$desktop" >&2
    fail "make install : Icon doit être le chemin absolu, sans DESTDIR"
  }
  if command -v desktop-file-validate >/dev/null 2>&1; then
    desktop-file-validate "$desktop" || fail "desktop-file-validate a rejeté le raccourci de make install"
  fi
  make -C "$root" uninstall DESTDIR="$dest" PREFIX=/usr
  [[ ! -e "$dest/usr/bin/packfind" ]] || fail "make uninstall doit retirer le binaire"
  [[ ! -e "$desktop" ]] || fail "make uninstall doit retirer packfind.desktop"
  [[ ! -e "$icon" ]] || fail "make uninstall doit retirer packfind.svg"
  rm -rf -- "$dest"
}

test_from_launcher() {
  setup
  local out err captured log

  # Sans TTY ni terminal dans le PATH : le lanceur le signale.
  expect_fail "Aucun terminal" "$packfind" --from-launcher
  PACKFIND_LAUNCHER=1 expect_fail "Aucun terminal" "$packfind"

  # Les actions non interactives ne cherchent pas de terminal.
  out=$(stdout_of "$packfind" --from-launcher --list)
  assert_contains "$out" "yay" "--from-launcher --list reste utilisable hors TTY"
  out=$(stdout_of "$packfind" --from-launcher --dry-run --select yay)
  [[ "$out" == "yay -S --noconfirm aur/yay" ]] || fail "--from-launcher --select : $out"

  # xdg-terminal-exec est utilisé quand il est là (Omarchy).
  log=$sandbox/logs/xdg-term
  : >"$log"
  cat >"$sandbox/bin/xdg-terminal-exec" <<'EOF'
#!/bin/bash
set -euo pipefail
printf '%s\n' "$*" >> "${PACKFIND_XDG_TERM_LOG:?}"
while [[ "${1:-}" == -- ]]; do
  shift
done
exec "$@"
EOF
  chmod 755 "$sandbox/bin/xdg-terminal-exec"
  export PACKFIND_XDG_TERM_LOG=$log
  set +e
  err=$(aur "$packfind" --from-launcher --pacman --dry-run 2>&1)
  set -e
  grep -q -- '--from-launcher' "$log" || {
    printf 'xdg-terminal-exec :\n' >&2
    cat "$log" >&2
    printf 'stderr :\n%s\n' "$err" >&2
    fail "le lanceur doit appeler xdg-terminal-exec -- packfind --from-launcher"
  }
  grep -q -- '--pacman' "$log" || fail "xdg-terminal-exec doit transmettre les arguments"
  rm -f -- "$sandbox/bin/xdg-terminal-exec"
  unset PACKFIND_XDG_TERM_LOG

  # Erreur dans un PTY : le message reste, Entrée ferme.
  setup
  rm -f -- "$sandbox/bin/fzf"
  export PACKFIND_PTY_ANSWERS=""
  captured=$sandbox/pty_launcher_err.out
  pty_packfind "$captured" --from-launcher --pacman || true
  if ! grep -q "fzf est introuvable" "$captured"; then
    printf 'sortie PTY :\n' >&2
    cat -v "$captured" >&2
    fail "--from-launcher doit afficher l'erreur (fzf manquant)"
  fi
  if ! grep -q "Appuie sur Entrée pour fermer" "$captured"; then
    printf 'sortie PTY :\n' >&2
    cat -v "$captured" >&2
    fail "après une erreur, --from-launcher doit attendre Entrée"
  fi

  # Après une action (dry-run), le sélecteur se rouvre ; pas d'attente Entrée.
  setup
  rm -f -- "$PACKFIND_FZF_INPUT.1" "$PACKFIND_FZF_INPUT.2"
  PACKFIND_PICK=extra/bash
  export PACKFIND_PICK
  export PACKFIND_PTY_ANSWERS=""
  captured=$sandbox/pty_launcher_stay.out
  pty_packfind "$captured" --from-launcher --pacman --dry-run || fail "PTY --from-launcher après action a échoué"
  if ! grep -q 'sudo pacman -S --noconfirm extra/bash' "$captured"; then
    printf 'sortie PTY :\n' >&2
    cat -v "$captured" >&2
    fail "--from-launcher doit lancer (ou afficher) l'installation"
  fi
  [[ -r "${PACKFIND_FZF_INPUT}.1" && -r "${PACKFIND_FZF_INPUT}.2" ]] || {
    printf 'captures fzf :\n' >&2
    ls -l "$PACKFIND_FZF_INPUT"* >&2 || true
    fail "--from-launcher doit revenir au sélecteur après l'action"
  }
  if grep -q "Appuie sur Entrée pour fermer" "$captured"; then
    printf 'sortie PTY :\n' >&2
    cat -v "$captured" >&2
    fail "après une action réussie, pas d'attente Entrée (le sélecteur se rouvre, Échap ferme)"
  fi

  unset PACKFIND_PICK PACKFIND_PTY_ANSWERS PACKFIND_LAUNCHER PACKFIND_ALREADY_TERMINAL
}

test_banner_skipped_without_tty() {
  setup
  local out err
  local banner_mark='chercher · installer'
  local banner_wide='████████'
  local spin_mark='Chargement de la liste des paquets'

  out=$(stdout_of "$packfind" --dry-run --select yay)
  err=$(cat "$sandbox/stderr")
  [[ "$out" == "yay -S --noconfirm aur/yay" ]] || fail "stdout --select altéré : $out"
  assert_not_contains "$out" "$banner_mark" "le bandeau ne doit pas aller sur stdout (--select)"
  assert_not_contains "$err" "$banner_mark" "pas de bandeau hors TTY (--select)"
  assert_not_contains "$out" "$banner_wide" "le grand bandeau ne doit pas aller sur stdout (--select)"
  assert_not_contains "$err" "$banner_wide" "pas de grand bandeau hors TTY (--select)"
  assert_not_contains "$out" "$spin_mark" "l'animation ne doit pas aller sur stdout (--select)"
  assert_not_contains "$err" "$spin_mark" "pas d'animation hors TTY (--select)"
  assert_not_contains "$err" $'\033[?25l' "pas de masquage du curseur hors TTY (--select)"

  out=$(stdout_of "$packfind" --list)
  err=$(cat "$sandbox/stderr")
  assert_contains "$out" "alpha" "la liste reste sur stdout"
  assert_not_contains "$out" "$banner_mark" "le bandeau ne doit pas aller sur stdout (--list)"
  assert_not_contains "$err" "$banner_mark" "pas de bandeau hors TTY (--list)"
  assert_not_contains "$out" "$banner_wide" "le grand bandeau ne doit pas aller sur stdout (--list)"
  assert_not_contains "$err" "$banner_wide" "pas de grand bandeau hors TTY (--list)"
  assert_not_contains "$out" "$spin_mark" "l'animation ne doit pas aller sur stdout (--list)"
  assert_not_contains "$err" "$spin_mark" "pas d'animation hors TTY (--list)"

  out=$(stdout_of "$packfind" --no-banner --dry-run --select yay)
  err=$(cat "$sandbox/stderr")
  [[ "$out" == "yay -S --noconfirm aur/yay" ]] || fail "--no-banner a changé --select : $out"
  assert_not_contains "$err" "$banner_mark" "--no-banner doit rester silencieux hors TTY"
  assert_not_contains "$err" "$banner_wide" "--no-banner sans grand bandeau hors TTY"
  assert_not_contains "$err" "$spin_mark" "--no-banner sans animation hors TTY"

  out=$(PACKFIND_NO_BANNER=1 stdout_of "$packfind" --dry-run --select yay)
  err=$(cat "$sandbox/stderr")
  [[ "$out" == "yay -S --noconfirm aur/yay" ]] || fail "PACKFIND_NO_BANNER a changé --select : $out"
  assert_not_contains "$err" "$banner_mark" "PACKFIND_NO_BANNER doit rester silencieux hors TTY"
  assert_not_contains "$err" "$banner_wide" "PACKFIND_NO_BANNER sans grand bandeau hors TTY"
}

test_banner_spinner_pty() {
  if ! command -v python3 >/dev/null 2>&1; then
    printf 'python3 absent, test du bandeau en PTY ignoré\n'
    return 0
  fi
  setup
  export PACKFIND_YAY_SLEEP=0.55
  export PACKFIND_PICK=beta
  local script=$sandbox/pty_banner.py
  local captured=$sandbox/pty_banner.out
  cat >"$script" <<'PY'
import os, pty, select, sys, time

packfind = os.environ["PACKFIND_BIN"]
env = os.environ.copy()
env["PATH"] = os.environ["PACKFIND_PATH"]  # bac à sable seulement
env["TERM"] = "xterm-256color"
cols = int(os.environ.get("PTY_COLS", "100"))
env["COLUMNS"] = str(cols)
env.pop("NO_COLOR", None)
env.pop("COLORTERM", None)
env.pop("PACKFIND_NO_BANNER", None)
env.pop("AURFIND_NO_BANNER", None)
env.pop("COLORFGBG", None)
env.pop("PACKFIND_THEME", None)
if os.environ.get("PTY_THEME"):
    env["PACKFIND_THEME"] = os.environ["PTY_THEME"]
if os.environ.get("PTY_COLORFGBG"):
    env["COLORFGBG"] = os.environ["PTY_COLORFGBG"]
osc = os.environ.get("PTY_OSC", "")
if os.environ.get("PTY_COLORTERM"):
    env["COLORTERM"] = os.environ["PTY_COLORTERM"]
if os.environ.get("PTY_NO_COLOR"):
    env["NO_COLOR"] = "1"
if os.environ.get("PTY_ALIAS"):
    env["AURFIND_NO_BANNER"] = "1"
env["PACKFIND_CACHE_TTL"] = "0"

pid, fd = pty.fork()
if pid == 0:
    os.execve(packfind, [packfind, "--aur", "--dry-run"], env)
try:
    import fcntl, struct, termios
    fcntl.ioctl(fd, termios.TIOCSWINSZ, struct.pack("HHHH", 30, cols, 0, 0))
except Exception:
    pass

data = bytearray()
answered = False
deadline = time.time() + 8
while time.time() < deadline:
    r, _, _ = select.select([fd], [], [], 0.1)
    if r:
        try:
            chunk = os.read(fd, 4096)
        except OSError:
            break
        if not chunk:
            break
        data.extend(chunk)
        if osc and b"\x1b]11;?" in data and not answered:
            answered = True
            rgb = "fdfd/fbfb/e9e9" if osc == "light" else "1a1a/1b1b/2626"
            os.write(fd, ("\x1b]11;rgb:" + rgb + "\x1b\\").encode())
    else:
        try:
            os.waitpid(pid, os.WNOHANG)
        except ChildProcessError:
            break

for _ in range(10):
    r, _, _ = select.select([fd], [], [], 0.05)
    if not r:
        break
    try:
        chunk = os.read(fd, 4096)
    except OSError:
        break
    if not chunk:
        break
    data.extend(chunk)

try:
    os.waitpid(pid, 0)
except ChildProcessError:
    pass
sys.stdout.buffer.write(data)
PY
  local cfg cols colorterm nocolor alias theme fgbg osc
  # configuration : colonnes, COLORTERM, NO_COLOR, alias AURFIND_NO_BANNER,
  # PACKFIND_THEME, COLORFGBG, réponse OSC 11 du terminal
  for cfg in "100|truecolor||||||" "100||||||" "60||||||" "100||1||||" "100|truecolor||1|||" \
    "100|truecolor|||light||" "100|truecolor||||0;15|" "100|truecolor|||||light" "100|truecolor|||||dark"; do
    IFS='|' read -r cols colorterm nocolor alias theme fgbg osc <<<"$cfg"
    PTY_COLS=$cols PTY_COLORTERM=$colorterm PTY_NO_COLOR=$nocolor PTY_ALIAS=$alias \
      PTY_THEME=$theme PTY_COLORFGBG=$fgbg PTY_OSC=$osc \
      PACKFIND_BIN=$packfind PACKFIND_PATH="$sandbox/bin:$PATH" \
      python3 "$script" >"$captured" || fail "le test PTY du bandeau a échoué ($cfg)"
    if [[ -n "$alias" ]]; then
      if grep -q 'chercher · installer' "$captured" || grep -q '████' "$captured"; then
        cat -v "$captured" >&2
        fail "l'alias AURFIND_NO_BANNER doit supprimer le bandeau"
      fi
      grep -q 'yay -S --noconfirm aur/beta' "$captured" || fail "dry-run absent avec l'alias ($cfg)"
      continue
    fi
    if ! grep -q 'chercher · installer · retirer' "$captured"; then
      printf 'sortie PTY (%s) :\n' "$cfg" >&2
      cat -v "$captured" >&2
      fail "la ligne d'état centrée doit apparaître dans un PTY ($cfg)"
    fi
    if ((cols >= 76)); then
      grep -q '████████' "$captured" || fail "le grand bandeau pixel doit apparaître ($cfg)"
      grep -q '▀▀' "$captured" || fail "les gouttes violettes (▀▀) doivent apparaître ($cfg)"
      # Centré : marge gauche de (100-76)/2 = 12 espaces avant le premier bloc.
      grep -q -P '^ {12}(\x1b\[[0-9;]*m)*█' "$captured" || fail "le bandeau doit être centré ($cfg)"
    else
      grep -q '▀' "$captured" || fail "le bandeau moyen en demi-blocs doit apparaître ($cfg)"
      if grep -q '████████' "$captured"; then fail "pas de grand bandeau sur 60 colonnes"; fi
    fi
    if [[ "$colorterm" == "truecolor" && ( "$theme" == "light" || "$fgbg" == "0;15" || "$osc" == "light" ) ]]; then
      # Thème clair : dégradé assombri, lisible sur fond crème.
      grep -q -F $'\033[38;2;120;70;200m' "$captured" || fail "thème clair : violet profond en haut ($cfg)"
      grep -q -F $'\033[38;2;30;62;150m' "$captured" || fail "thème clair : indigo foncé en bas ($cfg)"
      grep -q -F $'\033[38;2;170;40;190m' "$captured" || fail "thème clair : gouttes violet vif ($cfg)"
      if grep -q -F $'\033[38;2;197;201;245m' "$captured"; then fail "thème clair : pas de lavande pâle ($cfg)"; fi
    elif [[ "$colorterm" == "truecolor" ]]; then
      grep -q -F $'\033[38;2;197;201;245m' "$captured" || fail "dégradé truecolor : lavande en haut ($cfg)"
      grep -q -F $'\033[38;2;122;162;247m' "$captured" || fail "dégradé truecolor : indigo en bas"
      grep -q -F $'\033[38;2;187;154;247m' "$captured" || fail "gouttes violettes truecolor"
      grep -q -F $'\033[38;2;125;207;255m' "$captured" || fail "texte bleu clair truecolor"
    elif [[ -z "$nocolor" ]]; then
      grep -q -F $'\033[38;5;' "$captured" || fail "repli 256 couleurs attendu ($cfg)"
      if grep -q -F $'\033[38;2;' "$captured"; then fail "pas de truecolor sans COLORTERM ($cfg)"; fi
    else
      if grep -q -F $'\033[38;' "$captured" || grep -q -F $'\033[48;' "$captured"; then
        cat -v "$captured" >&2
        fail "NO_COLOR : bandeau sans couleur"
      fi
    fi
    if ! grep -q 'Chargement de la liste des paquets' "$captured"; then
      printf 'sortie PTY :\n' >&2
      cat -v "$captured" >&2
      fail "l'animation doit apparaître pendant le téléchargement ($cfg)"
    fi
    grep -q -F $'\033[K' "$captured" || fail "l'animation doit être effacée (CSI K)"
    grep -q -F $'\033[?25h' "$captured" || fail "le curseur doit être restauré après l'animation"
    grep -q 'yay -S --noconfirm aur/beta' "$captured" || fail "la commande dry-run doit encore s'afficher ($cfg)"
  done
  unset PACKFIND_YAY_SLEEP PACKFIND_PICK
}

test_spinner_ctrl_c_pty() {
  if ! command -v python3 >/dev/null 2>&1; then
    printf 'python3 absent, test Ctrl-C en PTY ignoré\n'
    return 0
  fi
  setup
  export PACKFIND_YAY_SLEEP=2
  local script=$sandbox/pty_intr.py
  local captured=$sandbox/pty_intr.out
  local statusf=$sandbox/pty_intr.status
  cat >"$script" <<'PY'
import errno, os, pty, select, signal, sys, time

packfind = os.environ["PACKFIND_BIN"]
env = os.environ.copy()
env["PATH"] = os.environ["PACKFIND_PATH"]  # bac à sable seulement
env["TERM"] = "xterm-256color"
env.pop("NO_COLOR", None)
env.pop("PACKFIND_NO_BANNER", None)
env["PACKFIND_CACHE_TTL"] = "0"

pid, fd = pty.fork()
if pid == 0:
    os.execve(packfind, [packfind, "--aur"], env)

data = bytearray()
deadline = time.time() + 6
killed = False
status = None
while time.time() < deadline:
    r, _, _ = select.select([fd], [], [], 0.05)
    if r:
        try:
            chunk = os.read(fd, 8192)
        except OSError as exc:
            if exc.errno == errno.EIO:
                break
            raise
        if not chunk:
            break
        data.extend(chunk)
        if (not killed) and b"Chargement de la liste" in data:
            time.sleep(0.15)
            os.kill(pid, signal.SIGINT)
            killed = True
        continue
    try:
        wpid, st = os.waitpid(pid, os.WNOHANG)
    except ChildProcessError:
        break
    if wpid:
        status = st
        break

if status is None:
    try:
        wpid, status = os.waitpid(pid, 0)
    except ChildProcessError:
        status = 0

# Vider le PTY après la sortie, où se trouve souvent la restauration du curseur.
end = time.time() + 0.5
while time.time() < end:
    r, _, _ = select.select([fd], [], [], 0.05)
    if not r:
        break
    try:
        chunk = os.read(fd, 8192)
    except OSError:
        break
    if not chunk:
        break
    data.extend(chunk)

sys.stdout.buffer.write(data)
code = os.WEXITSTATUS(status) if os.WIFEXITED(status) else 255
with open(os.environ["PACKFIND_STATUS"], "w") as fh:
    fh.write(str(code))
PY
  PACKFIND_BIN=$packfind PACKFIND_PATH="$sandbox/bin:$PATH" PACKFIND_STATUS=$statusf \
    python3 "$script" >"$captured" || fail "le test PTY Ctrl-C a échoué"
  if ! grep -q 'Chargement de la liste des paquets' "$captured"; then
    printf 'sortie PTY :\n' >&2
    cat -v "$captured" >&2
    fail "Ctrl-C : l'animation doit être visible avant l'interruption"
  fi
  if ! grep -q -F $'\033[?25h' "$captured"; then
    printf 'sortie PTY :\n' >&2
    cat -v "$captured" >&2
    fail "Ctrl-C doit restaurer le curseur"
  fi
  [[ -f "$statusf" ]] || fail "Ctrl-C : pas de code de sortie"
  code=$(cat "$statusf")
  [[ "$code" == 130 ]] || fail "Ctrl-C doit quitter avec le code 130 (obtenu $code)"
  unset PACKFIND_YAY_SLEEP
}

test_pacman_and_aur_flags() {
  setup
  local out err n args

  out=$(stdout_of "$packfind" --pacman --list)
  assert_contains "$out" "extra/bash" "--pacman liste extra/bash"
  assert_contains "$out" "core/filesystem" "--pacman liste core/filesystem"
  assert_contains "$out" $'core/filesystem\t' "filesystem installé est marqué en mode pacman"
  assert_contains "$out" $'extra/vim\t' "vim installé est marqué en mode pacman"
  assert_not_contains "$out" "aur/yay" "--pacman ne doit pas lister l'AUR"
  assert_not_contains "$out" "bad\$name" "un nom invalide est écarté en mode pacman"
  n=$(count_exact "$PACKFIND_PACMAN_LOG" "-Sl")
  [[ "$n" == 1 ]] || fail "--pacman doit appeler pacman -Sl, obtenu $n"
  n=$(count_exact "$PACKFIND_YAY_LOG" "-Slqa")
  [[ "$n" == 0 ]] || fail "--pacman ne doit pas appeler yay -Slqa, obtenu $n"

  out=$(stdout_of "$packfind" --pacman --list)
  n=$(count_exact "$PACKFIND_PACMAN_LOG" "-Sl")
  [[ "$n" == 1 ]] || fail "le cache pacman doit éviter un second -Sl, obtenu $n"

  out=$(stdout_of "$packfind" --aur --list)
  assert_contains "$out" "alpha" "--aur liste les paquets AUR"
  assert_contains "$out" $'yay\t' "yay installé est marqué en mode AUR"
  assert_not_contains "$out" "extra/bash" "--aur ne doit pas lister les dépôts officiels"
  n=$(count_exact "$PACKFIND_YAY_LOG" "-Slqa")
  [[ "$n" == 1 ]] || fail "--aur doit appeler yay -Slqa, obtenu $n"
  n=$(count_exact "$PACKFIND_PACMAN_LOG" "-Sl")
  [[ "$n" == 1 ]] || fail "--aur ne doit pas rappeler pacman -Sl, obtenu $n"
  [[ -f "$XDG_CACHE_HOME/packfind/list-pacman.txt" ]] || fail "le cache pacman doit exister"
  [[ -f "$XDG_CACHE_HOME/packfind/list-aur-yay.txt" ]] || fail "le cache AUR doit exister"

  out=$(stdout_of "$packfind" --pacman --preview extra/bash)
  assert_contains "$out" "Nom         : bash" "l'aperçu pacman montre le nom"
  assert_contains "$out" "Source      : extra" "l'aperçu pacman montre le dépôt"
  assert_contains "$out" "Installé    : oui (5.2.37-1)" "l'aperçu pacman montre l'état installé"
  assert_contains "$out" "Dépendances : 4 (+1 optionnelles)" "l'aperçu pacman résume les dépendances"
  assert_not_contains "$out" "Paqueteur" "le paqueteur est retiré"
  assert_not_contains "$out" "Taille" "les tailles sont retirées"
  n=$(count_exact "$PACKFIND_PACMAN_LOG" "-Si extra/bash")
  [[ "$n" == 1 ]] || fail "aperçu --pacman : pacman -Si, obtenu $n"
  n=$(count_exact "$PACKFIND_YAY_LOG" "-Sii extra/bash")
  [[ "$n" == 0 ]] || fail "l'aperçu --pacman ne doit pas passer par yay"

  out=$(stdout_of "$packfind" --pacman --dry-run --select extra/bash)
  [[ "$out" == "sudo pacman -S --noconfirm extra/bash" ]] || fail "dry-run --pacman : $out"
  n=$(count_exact "$PACKFIND_YAY_LOG" "-S")
  [[ "$n" == 0 ]] || fail "--pacman --select ne doit pas appeler yay -S"

  out=$(stdout_of "$packfind" --pacman --review --dry-run --select bash)
  [[ "$out" == "sudo pacman -S bash" ]] || fail "dry-run --pacman --review : $out"

  out=$(stdout_of "$packfind" --aur --dry-run --select yay)
  [[ "$out" == "yay -S --noconfirm aur/yay" ]] || fail "dry-run --aur : $out"

  out=$(stdout_of "$packfind" --remove --pacman --list)
  [[ "$out" == "vim" ]] || fail "retrait --pacman : $out"
  out=$(stdout_of "$packfind" --remove --aur --list)
  [[ "$out" == "yay" ]] || fail "retrait --aur : $out"
  out=$(stdout_of "$packfind" --remove --list)
  [[ "$out" == $'vim\nyay' ]] || fail "retrait sans source garde tous les paquets explicites : $out"

  out=$(stdout_of "$packfind" --remove --pacman --dry-run --select vim)
  [[ "$out" == "sudo pacman -Rns --noconfirm vim" ]] || fail "dry-run retrait --pacman : $out"

  rm -f -- "$sandbox/bin/yay" "$sandbox/bin/paru"
  out=$(stdout_of "$packfind" --pacman --list)
  assert_contains "$out" "extra/bash" "--pacman fonctionne sans yay ni paru"

  : >"$PACKFIND_FZF_LOG"
  PACKFIND_PICK=extra/bash
  export PACKFIND_PICK
  out=$(stdout_of "$packfind" --pacman --dry-run)
  [[ "$out" == "sudo pacman -S --noconfirm extra/bash" ]] || fail "sélecteur --pacman : $out"
  args=$(cat "$PACKFIND_FZF_LOG")
  assert_contains "$args" "--preview" "le sélecteur pacman a un aperçu"
  assert_contains "$args" "--pacman" "l'aperçu pacman passe --pacman"
  assert_contains "$args" "border:blue" "pacman : bordures en bleu ANSI"
  assert_not_contains "$args" "alt-b:change-preview\\(" "pas de PKGBUILD en mode pacman"
  unset PACKFIND_PICK
}

test_source_menu_pty() {
  if ! command -v python3 >/dev/null 2>&1; then
    printf 'python3 absent, test du menu en PTY ignoré\n'
    return 0
  fi
  setup
  export PACKFIND_MENU_PICK="Paquets officiels (pacman)"
  export PACKFIND_PICK=extra/bash
  local script=$sandbox/pty_menu.py
  local captured=$sandbox/pty_menu.out
  cat >"$script" <<'PY'
import os, pty, select, sys, time

packfind = os.environ["PACKFIND_BIN"]
env = os.environ.copy()
env["PATH"] = os.environ["PACKFIND_PATH"]  # bac à sable seulement
env["TERM"] = "xterm-256color"
env.pop("NO_COLOR", None)
env.pop("PACKFIND_NO_BANNER", None)

pid, fd = pty.fork()
if pid == 0:
    os.execve(packfind, [packfind, "--dry-run", "bash"], env)

data = bytearray()
deadline = time.time() + 8
while time.time() < deadline:
    r, _, _ = select.select([fd], [], [], 0.1)
    if r:
        try:
            chunk = os.read(fd, 4096)
        except OSError:
            break
        if not chunk:
            break
        data.extend(chunk)
    else:
        try:
            wpid, _st = os.waitpid(pid, os.WNOHANG)
        except ChildProcessError:
            break
        else:
            if wpid:
                break

for _ in range(10):
    r, _, _ = select.select([fd], [], [], 0.05)
    if not r:
        break
    try:
        chunk = os.read(fd, 4096)
    except OSError:
        break
    if not chunk:
        break
    data.extend(chunk)

try:
    os.waitpid(pid, 0)
except ChildProcessError:
    pass
sys.stdout.buffer.write(data)
PY
  PACKFIND_BIN=$packfind PACKFIND_PATH="$sandbox/bin:$PATH" \
    python3 "$script" >"$captured" || fail "le test PTY du menu a échoué"
  if ! grep -q 'Paquets officiels (pacman)' "$PACKFIND_MENU_LOG"; then
    printf 'menu :\n' >&2
    cat -v "$PACKFIND_MENU_LOG" >&2
    printf 'sortie PTY :\n' >&2
    cat -v "$captured" >&2
    fail "le menu doit proposer Paquets officiels (pacman)"
  fi
  if ! grep -q 'AUR (yay/paru)' "$PACKFIND_MENU_LOG"; then
    printf 'menu :\n' >&2
    cat -v "$PACKFIND_MENU_LOG" >&2
    fail "le menu doit proposer AUR (yay/paru)"
  fi
  if grep -q 'introuvable' "$PACKFIND_MENU_LOG"; then
    fail "yay est présent, le menu ne doit pas dire que l'assistant manque"
  fi
  if ! grep -q 'sudo pacman -S --noconfirm extra/bash' "$captured"; then
    printf 'sortie PTY :\n' >&2
    cat -v "$captured" >&2
    fail "après le menu pacman, la requête bash doit installer extra/bash"
  fi
  n=$(count_exact "$PACKFIND_YAY_LOG" "-Slqa")
  [[ "$n" == 0 ]] || fail "le choix pacman du menu ne doit pas appeler yay, obtenu $n"
  n=$(count_exact "$PACKFIND_PACMAN_LOG" "-Sl")
  [[ "$n" == 1 ]] || fail "le choix pacman du menu doit appeler pacman -Sl, obtenu $n"
  if ! grep -q 'Applications (Flatpak)' "$PACKFIND_MENU_LOG"; then
    printf 'menu :\n' >&2
    cat -v "$PACKFIND_MENU_LOG" >&2
    fail "le menu doit proposer Applications (Flatpak)"
  fi
  if ! grep -q 'Paquets installés' "$PACKFIND_MENU_LOG"; then
    printf 'menu :\n' >&2
    cat -v "$PACKFIND_MENU_LOG" >&2
    fail "le menu doit proposer Paquets installés"
  fi
  if ! grep -q 'voir et désinstaller' "$PACKFIND_MENU_LOG"; then
    fail "le menu doit mentionner « voir et désinstaller » pour les paquets installés"
  fi
  [[ "$(wc -l <"$PACKFIND_MENU_LOG")" == 4 ]] || fail "le menu doit proposer exactement quatre sources"

  # Troisième choix : Flatpak.
  export PACKFIND_MENU_PICK="Applications (Flatpak)"
  export PACKFIND_PICK=org.gimp.GIMP
  PACKFIND_BIN=$packfind PACKFIND_PATH="$sandbox/bin:$PATH" \
    python3 "$script" >"$captured" || fail "le test PTY du menu Flatpak a échoué"
  if ! grep -q 'flatpak install --system -y flathub org.gimp.GIMP' "$captured"; then
    printf 'sortie PTY :\n' >&2
    cat -v "$captured" >&2
    fail "après le menu Flatpak, l'installation doit passer par flatpak install"
  fi
  n=$(grep -c '^remote-ls' "$PACKFIND_FLATPAK_LOG" || true)
  [[ "$n" == 1 ]] || fail "le choix Flatpak du menu doit appeler remote-ls, obtenu $n"
  unset PACKFIND_MENU_PICK PACKFIND_PICK
}

test_condense_french_yay() {
  local out
  out=$(bash -c 'source "$1"; condense_info "oui (13.1.0-1)"' _ "$packfind" <<'INFO'
Dépôt                         : aur
Nom                           : yay
Version                       : 13.1.0-1
Description                   : Yet another yogurt. Pacman wrapper and AUR helper written in go.
URL                           : https://github.com/Jguer/yay
Licences                      : GPL-3.0-or-later
Groupes                       : --
Dépend de                     : pacman>6.1  git
Dépendances opt.              : sudo  doas
Dépendances créat.            : go>=1.26
Dépendances vérif.            : --
Est en conflit avec           : --
Modifié le                    : Wed 28 Oct 2026 03:15:22 PM CET
Mainteneur                    : jguer
Popularité                    : 9.332993
Votes                         : 2651
Obsolète                      : No
INFO
)
  assert_contains "$out" "Source      : aur" "yay en français : dépôt"
  assert_contains "$out" "AUR         : 2651 votes · popularité 9.332993" "yay en français : votes"
  assert_contains "$out" "Mise à jour : Wed 28 Oct 2026 03:15:22 PM CET" "yay en français : Modifié le"
  assert_contains "$out" "Dépendances : 2 (+2 optionnelles) · compilation : 1" "yay en français : dépendances"
  assert_not_contains "$out" "Périmé" "Obsolète : No n'est pas périmé"
  assert_not_contains "$out" "Licences" "yay en français : licences retirées"
}

test_pty() {
  if ! command -v expect >/dev/null 2>&1; then
    printf 'expect absent, test du terminal ignoré\n'
    return 0
  fi
  if [[ ! -x /usr/bin/fzf ]]; then
    printf 'fzf système absent, test du terminal ignoré\n'
    return 0
  fi
  setup
  ln -sfn /usr/bin/fzf "$sandbox/bin/fzf"
  local exp=$sandbox/ui.exp
  cat >"$exp" <<EOF
set timeout 8
log_user 0
set stty_init "rows 40 cols 120"
spawn -noecho env PATH=$sandbox/bin HOME=$HOME XDG_CACHE_HOME=$XDG_CACHE_HOME TERM=xterm-256color $packfind --aur --dry-run beta
expect {
  -re {[1-9][0-9]*/[1-9]} {}
  timeout { puts stderr "fzf n'a pas affiché de résultat"; exit 2 }
}
after 200
send "\\r"
set matched 0
expect {
  -re {yay -S --noconfirm aur/beta} { set matched 1; exp_continue }
  eof {}
  timeout {
    if {!\$matched} {
      puts stderr "la commande d'installation n'a pas été affichée"
      exit 3
    }
  }
}
if {!\$matched} {
  puts stderr "la commande d'installation n'a pas été affichée"
  exit 3
}
exit 0
EOF
  expect "$exp" || fail "le sélecteur fzf réel n'a pas installé beta en dry-run"
}

test_rows_alignment() {
  setup
  local out file
  file=$sandbox/rows.txt
  NO_COLOR=1 stdout_of "$packfind" --pacman --list --rows >"$file"
  out=$(cat "$file")
  [[ $(head -n 1 "$file" | cut -f1) == "-" ]] || fail "la première ligne de --rows est l'en-tête"
  assert_contains "$(head -n 1 "$file")" "Paquet:" "en-tête : colonne Paquet"
  assert_contains "$(head -n 1 "$file")" "Dépôt:" "en-tête : colonne Dépôt"
  assert_contains "$(head -n 1 "$file")" "État:" "en-tête : colonne État"
  assert_contains "$out" $'core/filesystem\tfilesystem' "le jeton repo/nom reste le champ 1"
  assert_contains "$out" "✓ installé" "la marque installé reste dans l'affichage"
  [[ $(awk -F'\t' 'NF != 2 { bad = 1 } END { print bad + 0 }' "$file") == 0 ]] || fail "chaque ligne a exactement 2 champs"
  if ! command -v python3 >/dev/null 2>&1; then
    printf 'python3 absent, alignement des colonnes ignoré\n'
    return 0
  fi
  python3 - "$file" <<'PY' || fail "les colonnes ne sont pas alignées"
import sys
rows = [l.rstrip("\n").split("\t")[1] for l in open(sys.argv[1], encoding="utf-8")]
head, body = rows[0], rows[1:]
assert head.index("Dépôt:") > 0
repo_col = head.index("Dépôt:")
state_col = head.index("État:")
for r in body:
    assert r[:repo_col].strip() and r[repo_col:repo_col + 5].strip() in ("core", "extra", "core ", "extra"), r
    if "✓" in r:
        assert r.index("✓") == state_col, (r, state_col)
PY
  # Mode retrait : seulement la colonne Paquet.
  NO_COLOR=1 stdout_of "$packfind" --remove --pacman --list --rows >"$file"
  assert_not_contains "$(head -n 1 "$file")" "Dépôt:" "retrait : pas de colonne Dépôt"
  assert_not_contains "$(head -n 1 "$file")" "État:" "retrait : pas de colonne État"
  # Une requête filtre aussi les lignes en colonnes.
  out=$(NO_COLOR=1 stdout_of "$packfind" --pacman --list --rows vim)
  assert_contains "$out" "vim" "--rows avec requête"
  assert_not_contains "$out" "filesystem" "--rows avec requête filtre"
}

test_preview_fold() {
  setup
  local out
  out=$(FZF_PREVIEW_COLUMNS=40 NO_COLOR=1 stdout_of "$packfind" --pacman --preview extra/bash)
  assert_not_contains "$out" "↳" "pas de marque ↳ dans la fiche"
  assert_contains "$out" $'Description : The GNU Bourne Again\n              shell' "retour à la ligne sous la colonne des valeurs"
  [[ $(awk 'length($0) > 39 { bad = 1 } END { print bad + 0 }' <<<"$out") == 0 ]] || fail "aucune ligne n'est plus large que le volet"
  out=$(FZF_PREVIEW_COLUMNS=60 stdout_of "$packfind" --pacman --preview extra/bash)
  assert_contains "$out" $'\033[1;34mNom        \033[0m : bash' "libellés en bleu dans fzf"
  out=$(FZF_PREVIEW_COLUMNS=60 NO_COLOR=1 stdout_of "$packfind" --pacman --preview extra/bash)
  assert_not_contains "$out" $'\033' "NO_COLOR : fiche sans couleur"
  out=$(stdout_of "$packfind" --pacman --preview extra/bash)
  assert_contains "$out" "Description : The GNU Bourne Again shell" "hors fzf : une seule ligne"
}

test_fzf_tiers() {
  setup
  local args
  PACKFIND_PICK=$'vim\tx'
  export PACKFIND_PICK
  : >"$PACKFIND_FZF_LOG"
  PACKFIND_FZF_VERSION=0.75.0 stdout_of "$packfind" --pacman --dry-run >/dev/null
  args=$(cat "$PACKFIND_FZF_LOG")
  assert_contains "$args" "--list-border=rounded" "fzf 0.75 : cadre de liste"
  assert_contains "$args" "--input-border=rounded" "fzf 0.75 : cadre de recherche"
  assert_contains "$args" "--header-border=rounded" "fzf 0.75 : cadre d'en-tête"
  assert_contains "$args" "--header-lines-border=inline" "fzf 0.75 : en-tête des colonnes dans le cadre"
  assert_contains "$args" "--layout=reverse" "fzf 0.75 : liste de haut en bas"
  assert_contains "$args" "--highlight-line" "fzf 0.75 : barre pleine largeur"
  assert_contains "$args" "--header-lines 1" "ligne d'en-tête des colonnes"
  assert_contains "$args" "--with-nth 2" "seul l'affichage en colonnes est montré"
  assert_contains "$args" "paquets├" "titre ¹paquets dans la bordure"
  assert_contains "$args" "infos├" "titre ²infos dans la bordure"
  assert_contains "$args" "recherche├" "titre ³recherche dans la bordure"
  assert_contains "$args" "--rows" "ctrl-r recharge les colonnes"
  : >"$PACKFIND_FZF_LOG"
  PACKFIND_FZF_VERSION=0.60 stdout_of "$packfind" --pacman --dry-run >/dev/null
  args=$(cat "$PACKFIND_FZF_LOG")
  assert_contains "$args" "--list-border=rounded" "fzf 0.60 : cadres séparés"
  assert_not_contains "$args" "header-lines-border" "fzf 0.60 : pas de cadre inline"
  : >"$PACKFIND_FZF_LOG"
  PACKFIND_FZF_VERSION=0.50.0 stdout_of "$packfind" --pacman --dry-run >/dev/null
  args=$(cat "$PACKFIND_FZF_LOG")
  assert_contains "$args" "--border=rounded" "fzf 0.50 : cadre unique"
  assert_not_contains "$args" "list-border" "fzf 0.50 : pas de cadres séparés"
  assert_contains "$args" "Tab" "fzf 0.50 : raccourcis dans l'en-tête"
  assert_not_contains "$args" "--layout=reverse" "fzf 0.50 : disposition d'origine"
  : >"$PACKFIND_FZF_LOG"
  PACKFIND_FZF_VERSION=inconnue stdout_of "$packfind" --pacman --dry-run >/dev/null
  assert_not_contains "$(cat "$PACKFIND_FZF_LOG")" "list-border" "version illisible : repli prudent"
  : >"$PACKFIND_FZF_LOG"
  NO_COLOR=1 stdout_of "$packfind" --pacman --dry-run >/dev/null
  assert_contains "$(cat "$PACKFIND_FZF_LOG")" "--no-color" "NO_COLOR passe --no-color à fzf"
  unset PACKFIND_PICK
}

test_flatpak() {
  setup
  local out err n args rc start elapsed

  out=$(stdout_of "$packfind" --flatpak --list)
  assert_contains "$out" $'org.mozilla.firefox\tFirefox\tinstallé' "Firefox installé est marqué"
  assert_contains "$out" $'com.spotify.Client\tSpotify\tinstallé' "Spotify installé est marqué"
  assert_contains "$out" $'org.gimp.GIMP\tGNU Image Manipulation Program' "GIMP est listé"
  assert_not_contains "$out" $'org.gimp.GIMP\tGNU Image Manipulation Program\tinstallé' "GIMP n'est pas installé"
  assert_not_contains "$out" "Intrus" "un identifiant invalide est écarté"
  [[ "$(printf '%s\n' "$out" | sed -n '1p' | cut -f2)" == "Firefox" ]] || fail "liste Flatpak triée par nom : $out"
  [[ "$(printf '%s\n' "$out" | sed -n '4p' | cut -f2)" == "VLC" ]] || fail "VLC sans version est bien listé : $out"
  assert_contains "$(cat "$PACKFIND_FLATPAK_LOG")" "remote-ls --system --app --columns=application,name,version,description flathub" "liste via remote-ls flathub (système)"
  [[ -f "$XDG_CACHE_HOME/packfind/list-flatpak.txt" ]] || fail "le cache Flatpak doit exister"
  n=$(grep -c '^remote-ls' "$PACKFIND_FLATPAK_LOG" || true)
  [[ "$n" == 1 ]] || fail "remote-ls appelé $n fois"
  stdout_of "$packfind" --flatpak --list >/dev/null
  n=$(grep -c '^remote-ls' "$PACKFIND_FLATPAK_LOG" || true)
  [[ "$n" == 1 ]] || fail "le cache Flatpak doit éviter un second remote-ls, obtenu $n"
  stdout_of "$packfind" --flatpak --refresh --list >/dev/null
  n=$(grep -c '^remote-ls' "$PACKFIND_FLATPAK_LOG" || true)
  [[ "$n" == 2 ]] || fail "--refresh doit relancer remote-ls, obtenu $n"
  n=$(count_exact "$PACKFIND_PACMAN_LOG" "-Sl")
  [[ "$n" == 0 ]] || fail "--flatpak ne doit pas appeler pacman -Sl"

  out=$(stdout_of "$packfind" --flatpak --list lib)
  [[ -z "$out" ]] || fail "filtre sans résultat : $out"
  out=$(stdout_of "$packfind" --flatpak --list Firefox)
  assert_contains "$out" "org.mozilla.firefox" "la requête filtre la liste Flatpak"
  assert_not_contains "$out" "Spotify" "la requête exclut les autres applications"

  # Colonnes alignées : « Identifiant: » au-dessus des identifiants.
  out=$(NO_COLOR=1 stdout_of "$packfind" --flatpak --list --rows)
  local header row
  header=$(printf '%s\n' "$out" | sed -n '1p' | cut -f2)
  assert_contains "$header" "Application:" "en-tête Flatpak : Application"
  assert_contains "$header" "Identifiant:" "en-tête Flatpak : Identifiant"
  assert_contains "$header" "État:" "en-tête Flatpak : État"
  row=$(printf '%s\n' "$out" | grep -F 'org.gimp.GIMP' | cut -f2)
  [[ "$(awk -v s="$header" 'BEGIN { print index(s, "Identifiant:") }')" == "$(awk -v s="$row" 'BEGIN { print index(s, "org.gimp.GIMP") }')" ]] || fail "colonne Identifiant mal alignée : $header / $row"
  assert_contains "$(printf '%s\n' "$out" | grep -F 'org.mozilla.firefox' | cut -f2)" "✓ installé" "Firefox porte la marque installé"
  assert_not_contains "$row" "installé" "GIMP n'est pas marqué installé"
  assert_not_contains "$out" "Paquet:" "pas d'en-tête Paquet en mode Flatpak"

  # Portée : système par défaut, utilisateur si Flathub y est configuré.
  out=$(stdout_of "$packfind" --flatpak --dry-run --select org.gimp.GIMP,org.videolan.VLC)
  [[ "$out" == "flatpak install --system -y flathub org.gimp.GIMP org.videolan.VLC" ]] || fail "dry-run flatpak (système) : $out"
  out=$(stdout_of "$packfind" --flatpak --review --dry-run --select org.gimp.GIMP)
  [[ "$out" == "flatpak install --system flathub org.gimp.GIMP" ]] || fail "dry-run flatpak --review : $out"
  out=$(PACKFIND_FP_REMOTES=user stdout_of "$packfind" --flatpak --dry-run --select org.gimp.GIMP)
  [[ "$out" == "flatpak install --user -y flathub org.gimp.GIMP" ]] || fail "dry-run flatpak (utilisateur) : $out"
  out=$(PACKFIND_FP_REMOTES="system user" stdout_of "$packfind" --flatpak --dry-run --select org.gimp.GIMP)
  [[ "$out" == "flatpak install --user -y flathub org.gimp.GIMP" ]] || fail "Flathub en user et system : l'utilisateur gagne : $out"
  out=$(PACKFIND_FLATPAK_SCOPE=system PACKFIND_FP_REMOTES="system user" stdout_of "$packfind" --flatpak --dry-run --select org.gimp.GIMP)
  [[ "$out" == "flatpak install --system -y flathub org.gimp.GIMP" ]] || fail "PACKFIND_FLATPAK_SCOPE force la portée : $out"
  out=$(PACKFIND_FP_REMOTES=user stdout_of "$packfind" --flatpak --refresh --list Spotify)
  assert_contains "$out" "com.spotify.Client" "liste en portée utilisateur"
  assert_contains "$(cat "$PACKFIND_FLATPAK_LOG")" "remote-ls --user --app" "remote-ls en portée utilisateur"

  # Exécution réelle : pas de sudo, la commande passe par flatpak.
  : >"$PACKFIND_FLATPAK_LOG"
  out=$(stdout_of "$packfind" --flatpak --select org.gimp.GIMP)
  assert_contains "$out" "faux flatpak install --system -y flathub org.gimp.GIMP" "installation Flatpak exécutée"
  assert_contains "$(cat "$PACKFIND_FLATPAK_LOG")" "install --system -y flathub org.gimp.GIMP" "flatpak install appelé"
  [[ ! -s "$PACKFIND_SUDO_LOG" ]] || fail "flatpak ne doit pas passer par sudo"
  [[ ! -s "$PACKFIND_YAY_LOG" ]] || fail "flatpak n'appelle pas yay"

  # Retrait.
  out=$(stdout_of "$packfind" --remove --flatpak --list)
  [[ "$out" == $'org.mozilla.firefox\tFirefox\ncom.spotify.Client\tSpotify' || "$out" == $'com.spotify.Client\tSpotify\norg.mozilla.firefox\tFirefox' ]] || fail "liste de retrait Flatpak : $out"
  out=$(NO_COLOR=1 stdout_of "$packfind" --flatpak --remove --list --rows)
  assert_contains "$(printf '%s\n' "$out" | sed -n '1p')" "Application:" "retrait : en-tête Application"
  assert_not_contains "$(printf '%s\n' "$out" | sed -n '1p')" "État:" "retrait : pas de colonne État"
  out=$(stdout_of "$packfind" --remove --flatpak --dry-run --select org.mozilla.firefox)
  [[ "$out" == "flatpak uninstall -y org.mozilla.firefox" ]] || fail "dry-run retrait flatpak : $out"
  out=$(stdout_of "$packfind" --flatpak --remove --review --dry-run --select org.mozilla.firefox)
  [[ "$out" == "flatpak uninstall org.mozilla.firefox" ]] || fail "dry-run retrait flatpak --review : $out"
  out=$(PACKFIND_FP_REMOTES="" stdout_of "$packfind" --remove --flatpak --dry-run --select org.mozilla.firefox)
  [[ "$out" == "flatpak uninstall -y org.mozilla.firefox" ]] || fail "le retrait n'exige pas Flathub : $out"

  # Fiche : remote-info, avec repli sur le cache.
  : >"$PACKFIND_FLATPAK_LOG"
  out=$(FZF_PREVIEW_COLUMNS=60 NO_COLOR=1 stdout_of "$packfind" --flatpak --preview org.mozilla.firefox)
  assert_contains "$out" "Nom         : Firefox" "fiche Flatpak : nom"
  assert_contains "$out" "Identifiant : org.mozilla.firefox" "fiche Flatpak : identifiant"
  assert_contains "$out" "Version     : 133.0" "fiche Flatpak : version"
  assert_contains "$out" "Description : Fast, Private & Safe Web Browser" "fiche Flatpak : description"
  assert_contains "$out" "Licence     : MPL-2.0" "fiche Flatpak : licence"
  assert_contains "$out" "Source      : flathub" "fiche Flatpak : source"
  assert_contains "$out" "Installé    : oui (133.0)" "fiche Flatpak : installé"
  assert_not_contains "$out" "Commit" "fiche Flatpak : pas de bruit technique"
  assert_not_contains "$out" "Remarque" "fiche Flatpak : pas de repli quand tout va bien"
  assert_contains "$(cat "$PACKFIND_FLATPAK_LOG")" "remote-info --system flathub org.mozilla.firefox" "fiche via remote-info flathub"
  out=$(NO_COLOR=1 stdout_of "$packfind" --flatpak --preview org.gimp.GIMP)
  assert_contains "$out" "Installé    : non" "fiche Flatpak : non installé"
  out=$(PACKFIND_PREVIEW_FULL=1 stdout_of "$packfind" --flatpak --preview org.gimp.GIMP)
  assert_contains "$out" "Ref: app/org.gimp.GIMP/x86_64/stable" "PACKFIND_PREVIEW_FULL : sortie brute"
  out=$(NO_COLOR=1 stdout_of "$packfind" --remove --flatpak --preview org.mozilla.firefox)
  assert_contains "$(cat "$PACKFIND_FLATPAK_LOG")" "info org.mozilla.firefox" "fiche de retrait via flatpak info"
  out=$(FZF_PREVIEW_COLUMNS=40 NO_COLOR=1 stdout_of "$packfind" --flatpak --preview org.gimp.GIMP)
  assert_not_contains "$(printf '%s\n' "$out" | awk 'length($0) > 40 { print }')" "Description" "les lignes de la fiche respectent la largeur"

  out=$(PACKFIND_FP_INFO_FAIL=1 NO_COLOR=1 stdout_of "$packfind" --flatpak --preview org.gimp.GIMP)
  assert_contains "$out" "Nom         : GNU Image Manipulation Program" "repli : nom tiré du cache"
  assert_contains "$out" "Version     : 2.10.38" "repli : version tirée du cache"
  assert_contains "$out" "Create images and edit photographs" "repli : description tirée du cache"
  assert_contains "$out" "détails indisponibles" "repli : remarque affichée"
  start=$SECONDS
  out=$(PACKFIND_FP_INFO_SLEEP=5 PACKFIND_FLATPAK_TIMEOUT=1 NO_COLOR=1 stdout_of "$packfind" --flatpak --preview org.gimp.GIMP)
  elapsed=$((SECONDS - start))
  assert_contains "$out" "détails indisponibles" "délai dépassé : repli sur le cache"
  ((elapsed < 4)) || fail "la fiche Flatpak doit respecter le délai (${elapsed} s)"

  # PKGBUILD : sans objet pour Flatpak.
  out=$(NO_COLOR=1 aur "$packfind" --flatpak --pkgbuild org.gimp.GIMP 2>&1)
  assert_contains "$out" "Pas de PKGBUILD pour une application Flatpak" "PKGBUILD : message Flatpak"
  assert_contains "$out" "Identifiant : org.gimp.GIMP" "PKGBUILD : la fiche suit"

  # Échec de remote-ls : message clair, pas de cache vide.
  rm -f -- "$XDG_CACHE_HOME/packfind/list-flatpak.txt"
  PACKFIND_FP_LIST_FAIL=1 expect_fail "Échec de flatpak remote-ls" "$packfind" --flatpak --list
  [[ ! -s "$XDG_CACHE_HOME/packfind/list-flatpak.txt" ]] || fail "un échec ne doit pas écrire de cache"

  # Conflits d'options.
  expect_fail "incompatibles" "$packfind" --flatpak --pacman --list
  expect_fail "incompatibles" "$packfind" --pacman --flatpak --list
  expect_fail "incompatibles" "$packfind" --aur --flatpak --list
  expect_fail "incompatibles" "$packfind" --flatpak --aur --list
  expect_fail "incompatibles" "$packfind" --flatpak --all --list
  expect_fail "incompatibles" "$packfind" --all --flatpak --list

  # Aide.
  out=$("$packfind" --help)
  assert_contains "$out" "--flatpak" "l'aide décrit --flatpak"
  assert_contains "$out" "Applications (Flatpak)" "l'aide décrit le menu Flatpak"
  assert_contains "$out" "Paquets installés" "l'aide décrit le 4e choix du menu"
  assert_contains "$out" "PACKFIND_FLATPAK_TIMEOUT" "l'aide décrit le délai Flatpak"

  # Sélecteur fzf : invite, aperçu, pas de PKGBUILD.
  : >"$PACKFIND_FZF_LOG"
  PACKFIND_PICK=$'org.gimp.GIMP\tGNU Image Manipulation Program'
  export PACKFIND_PICK
  out=$(stdout_of "$packfind" --flatpak --dry-run)
  [[ "$out" == "flatpak install --system -y flathub org.gimp.GIMP" ]] || fail "sélecteur --flatpak : $out"
  args=$(cat "$PACKFIND_FZF_LOG")
  assert_contains "$args" 'flatpak\ \>' "invite flatpak"
  assert_contains "$args" "--flatpak" "l'aperçu Flatpak passe --flatpak"
  assert_contains "$args" "border:blue" "Flatpak : bordures en bleu ANSI"
  assert_not_contains "$args" "alt-b:change-preview\\(" "pas de PKGBUILD en mode Flatpak"
  : >"$PACKFIND_FZF_LOG"
  PACKFIND_PICK=$'org.mozilla.firefox\tFirefox'
  out=$(stdout_of "$packfind" --remove --flatpak --dry-run)
  [[ "$out" == "flatpak uninstall -y org.mozilla.firefox" ]] || fail "sélecteur --remove --flatpak : $out"
  args=$(cat "$PACKFIND_FZF_LOG")
  assert_contains "$args" 'retirer\ \>' "invite de retrait Flatpak"
  assert_contains "$args" "border:red" "retrait Flatpak : bordures en rouge ANSI"
  unset PACKFIND_PICK

  # Flatpak ou Flathub absent : message en français, pas de plantage.
  err=$(PACKFIND_FP_REMOTES="" aur "$packfind" --flatpak --list 2>&1 >/dev/null) && fail "Flathub absent : doit échouer"
  assert_contains "$err" "Flathub n'est pas configuré" "Flathub absent : message"
  assert_contains "$err" "sudo pacman -S --needed flatpak" "Flathub absent : commande d'installation"
  assert_contains "$err" "flatpak remote-add --user --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo" "Flathub absent : commande remote-add"
  err=$(PACKFIND_FP_REMOTES="" aur "$packfind" --flatpak --dry-run --select org.gimp.GIMP 2>&1 >/dev/null) && fail "Flathub absent : l'installation doit échouer"
  assert_contains "$err" "Flathub n'est pas configuré" "Flathub absent : message à l'installation"
  rm -f -- "$sandbox/bin/flatpak"
  for rc in "--flatpak --list" "--flatpak --dry-run --select org.gimp.GIMP" "--remove --flatpak --list" "--flatpak --preview org.gimp.GIMP"; do
    # shellcheck disable=SC2086
    err=$(aur "$packfind" $rc 2>&1 >/dev/null) && fail "flatpak absent : $rc doit échouer"
    assert_contains "$err" "Flatpak est introuvable" "flatpak absent ($rc) : message"
    assert_contains "$err" "sudo pacman -S --needed flatpak" "flatpak absent ($rc) : commande d'installation"
    assert_contains "$err" "flatpak remote-add --user --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo" "flatpak absent ($rc) : commande remote-add"
  done
  # pacman et AUR restent utilisables sans flatpak.
  out=$(stdout_of "$packfind" --pacman --list)
  assert_contains "$out" "extra/bash" "--pacman fonctionne sans flatpak"
}

# Lance packfind dans un PTY, envoie une réponse à chaque invite [O/n],
# et écrit la sortie dans $1. Arguments suivants : la commande packfind.
pty_packfind() {
  local captured=$1
  shift
  if ! command -v python3 >/dev/null 2>&1; then
    fail "python3 est requis pour le test PTY de l'installation Flatpak"
  fi
  local script=$sandbox/pty_offer.py
  local argfile=$sandbox/pty_args
  printf '%s\n' "$@" >"$argfile"
  cat >"$script" <<'PY'
import os, pty, select, sys, time

argfile = os.environ["PACKFIND_PTY_ARGS"]
# PACKFIND_PTY_ANSWERS : réponses séparées par une virgule (o, n, vide = « »).
raw = os.environ.get("PACKFIND_PTY_ANSWERS", "")
answers = raw.split(",") if "PACKFIND_PTY_ANSWERS" in os.environ else []

argv = [os.environ["PACKFIND_BIN"]]
with open(argfile, encoding="utf-8") as f:
    argv.extend(line.rstrip("\n") for line in f if line.strip() != "")

env = os.environ.copy()
env["PATH"] = os.environ["PACKFIND_PATH"]  # bac à sable seulement
env["TERM"] = "xterm-256color"
env.pop("NO_COLOR", None)

pid, fd = pty.fork()
if pid == 0:
    os.execve(argv[0], argv, env)

data = bytearray()
sent = 0
status = None
deadline = time.time() + 10
while time.time() < deadline:
    r, _, _ = select.select([fd], [], [], 0.1)
    if r:
        try:
            chunk = os.read(fd, 4096)
        except OSError:
            break
        if not chunk:
            break
        data.extend(chunk)
        text = data.decode("utf-8", "replace")
        n = text.count("[O/n]") + text.count("[a]nnuler") + text.count("revenir au sélecteur") + text.count("pour fermer")
        while sent < n:
            ans = answers[sent] if sent < len(answers) else ""
            os.write(fd, ans.encode() + b"\n")
            sent += 1
    else:
        try:
            wpid, st = os.waitpid(pid, os.WNOHANG)
        except ChildProcessError:
            break
        else:
            if wpid:
                status = st
                break

for _ in range(10):
    r, _, _ = select.select([fd], [], [], 0.05)
    if not r:
        break
    try:
        chunk = os.read(fd, 4096)
    except OSError:
        break
    if not chunk:
        break
    data.extend(chunk)

if status is None:
    # Ne pas bloquer indéfiniment si packfind attend encore une saisie.
    end = time.time() + 2
    while time.time() < end and status is None:
        try:
            wpid, st = os.waitpid(pid, os.WNOHANG)
        except ChildProcessError:
            status = 0
            break
        else:
            if wpid:
                status = st
                break
        time.sleep(0.1)
    if status is None:
        if pid and pid > 1:
            try:
                os.kill(pid, 15)
            except OSError:
                pass
        try:
            _wpid, status = os.waitpid(pid, 0)
        except ChildProcessError:
            status = 0
sys.stdout.buffer.write(data)
if status is not None and os.WIFEXITED(status):
    sys.exit(os.WEXITSTATUS(status))
sys.exit(124)
PY
  # La variable peut avoir été assignée sans export : on la passe à python.
  export PACKFIND_PTY_ANSWERS="${PACKFIND_PTY_ANSWERS-}"
  local rc=0
  PACKFIND_BIN=$packfind PACKFIND_PATH="$sandbox/bin" PACKFIND_PTY_ARGS="$argfile" \
    python3 "$script" >"$captured" || rc=$?
  return "$rc"
}

test_flatpak_setup() {
  setup
  captured=$sandbox/pty_offer.out
  local err out captured rc n

  # Sans TTY : pas d'invite, message actuel (déjà couvert dans test_flatpak),
  # et aucune commande lancée.
  rm -f -- "$sandbox/bin/flatpak"
  : >"$PACKFIND_PACMAN_LOG"
  : >"$PACKFIND_FLATPAK_LOG"
  err=$(aur "$packfind" --flatpak --list 2>&1 >/dev/null) && fail "sans TTY, flatpak absent doit échouer"
  assert_contains "$err" "Flatpak est introuvable" "sans TTY : message"
  assert_not_contains "$err" "L'installer maintenant" "sans TTY : pas d'invite"
  n=$(grep -c -- '--needed flatpak' "$PACKFIND_PACMAN_LOG" || true)
  [[ "$n" == 0 ]] || fail "sans TTY : pacman ne doit pas installer flatpak"
  err=$(PACKFIND_FP_REMOTES="" aur "$packfind" --flatpak --list 2>&1 >/dev/null) && fail "sans TTY, Flathub absent doit échouer"
  # flatpak est toujours absent ici ; on le remet pour le cas Flathub seul.
  cp -- "$PACKFIND_FLATPAK_MOCK" "$sandbox/bin/flatpak"
  chmod 755 "$sandbox/bin/flatpak"
  err=$(PACKFIND_FP_REMOTES="" aur "$packfind" --flatpak --list 2>&1 >/dev/null) && fail "sans TTY, Flathub seul doit échouer"
  assert_contains "$err" "Flathub n'est pas configuré" "sans TTY, Flathub seul : message"
  assert_not_contains "$err" "L'ajouter maintenant" "sans TTY, Flathub seul : pas d'invite"
  assert_not_contains "$(cat "$PACKFIND_FLATPAK_LOG")" "remote-add" "sans TTY : pas de remote-add"

  if ! command -v python3 >/dev/null 2>&1; then
    printf 'python3 absent, tests PTY de l'\''offre Flatpak ignorés\n'
    return 0
  fi

  captured=$sandbox/pty_offer.out

  # Refus : Flatpak absent, réponse n.
  setup
  captured=$sandbox/pty_offer.out
  rm -f -- "$sandbox/bin/flatpak"
  : >"$PACKFIND_PACMAN_LOG"
  PACKFIND_PTY_ANSWERS=n
  export PACKFIND_PTY_ANSWERS
  pty_packfind "$captured" --flatpak --list || true
  if ! grep -q "L'installer maintenant" "$captured"; then
    printf 'sortie PTY :\n' >&2
    cat -v "$captured" >&2
    fail "PTY refus : l'invite d'installation doit apparaître"
  fi
  assert_contains "$(cat "$captured")" "Flatpak est introuvable" "PTY refus : message avec les commandes"
  assert_contains "$(cat "$captured")" "sudo pacman -S --needed flatpak" "PTY refus : commande pacman"
  n=$(grep -c -- '--needed flatpak' "$PACKFIND_PACMAN_LOG" || true)
  [[ "$n" == 0 ]] || fail "PTY refus : pacman ne doit pas lancer l'installation"
  assert_not_contains "$(cat "$captured")" "Ces commandes n'ont pas été exécutées" "PTY refus : pas un dry-run"

  # --dry-run, oui puis oui : affiche les deux commandes, ne les lance pas.
  setup
  captured=$sandbox/pty_offer.out
  rm -f -- "$sandbox/bin/flatpak"
  : >"$PACKFIND_PACMAN_LOG"
  : >"$PACKFIND_SUDO_LOG"
  : >"$PACKFIND_FLATPAK_LOG"
  PACKFIND_PTY_ANSWERS=o,o
  set +e
  pty_packfind "$captured" --flatpak --dry-run --list
  rc=$?
  set -e
  [[ "$rc" == 0 ]] || fail "PTY dry-run accepté doit réussir (code $rc)"
  if ! grep -q 'sudo pacman -S --needed flatpak' "$captured"; then
    printf 'sortie PTY :\n' >&2
    cat -v "$captured" >&2
    fail "PTY dry-run : commande pacman affichée"
  fi
  assert_contains "$(cat "$captured")" "flatpak remote-add --user --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo" "PTY dry-run : commande remote-add (user)"
  assert_contains "$(cat "$captured")" "Ces commandes n'ont pas été exécutées (--dry-run)." "PTY dry-run : mention"
  n=$(grep -c -- '--needed flatpak' "$PACKFIND_PACMAN_LOG" || true)
  [[ "$n" == 0 ]] || fail "PTY dry-run : pacman ne doit pas lancer l'installation"
  assert_not_contains "$(cat "$PACKFIND_FLATPAK_LOG")" "remote-add" "PTY dry-run : pas de remote-add réel"
  [[ ! -e "$sandbox/bin/flatpak" ]] || fail "PTY dry-run : flatpak ne doit pas être installé"

  # Installation réelle, oui puis oui, puis la liste.
  # Flathub n'est pas encore configuré après l'installation du paquet.
  setup
  captured=$sandbox/pty_offer.out
  rm -f -- "$sandbox/bin/flatpak"
  : >"$PACKFIND_PACMAN_LOG"
  : >"$PACKFIND_FLATPAK_LOG"
  : >"$PACKFIND_FP_ADDED"
  export PACKFIND_FP_REMOTES=""
  PACKFIND_PTY_ANSWERS=oui,oui
  set +e
  pty_packfind "$captured" --flatpak --list
  rc=$?
  set -e
  [[ "$rc" == 0 ]] || {
    printf 'sortie PTY :\n' >&2
    cat -v "$captured" >&2
    fail "PTY installation réelle doit réussir (code $rc)"
  }
  if ! grep -q 'org.mozilla.firefox' "$captured"; then
    printf 'sortie PTY :\n' >&2
    cat -v "$captured" >&2
    fail "PTY installation : la liste Flatpak doit suivre"
  fi
  assert_contains "$(cat "$captured")" "reconnexion" "PTY installation : avertissement de session"
  assert_contains "$(cat "$PACKFIND_PACMAN_LOG")" "-S --needed flatpak" "PTY installation : pacman -S --needed flatpak"
  assert_contains "$(cat "$PACKFIND_FLATPAK_LOG")" "remote-add --user --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo" "PTY installation : remote-add --user"
  [[ -x "$sandbox/bin/flatpak" ]] || fail "PTY installation : flatpak doit être restauré"
  unset PACKFIND_FP_REMOTES

  # Flathub seul, refus.
  setup
  captured=$sandbox/pty_offer.out
  : >"$PACKFIND_FLATPAK_LOG"
  export PACKFIND_FP_REMOTES=""
  PACKFIND_PTY_ANSWERS=n
  pty_packfind "$captured" --flatpak --list || true
  unset PACKFIND_FP_REMOTES
  if ! grep -q "L'ajouter maintenant" "$captured"; then
    printf 'sortie PTY :\n' >&2
    cat -v "$captured" >&2
    fail "PTY Flathub refus : l'invite doit apparaître"
  fi
  assert_contains "$(cat "$captured")" "Flathub n'est pas configuré" "PTY Flathub refus : message"
  assert_not_contains "$(cat "$PACKFIND_FLATPAK_LOG")" "remote-add" "PTY Flathub refus : pas de remote-add"

  # Flathub seul, --dry-run, oui.
  setup
  captured=$sandbox/pty_offer.out
  : >"$PACKFIND_FLATPAK_LOG"
  export PACKFIND_FP_REMOTES=""
  PACKFIND_PTY_ANSWERS=o
  set +e
  pty_packfind "$captured" --flatpak --dry-run --select org.gimp.GIMP
  rc=$?
  set -e
  unset PACKFIND_FP_REMOTES
  [[ "$rc" == 0 ]] || fail "PTY Flathub dry-run doit réussir (code $rc)"
  assert_contains "$(cat "$captured")" "flatpak remote-add --user --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo" "PTY Flathub dry-run : commande"
  assert_contains "$(cat "$captured")" "Ces commandes n'ont pas été exécutées (--dry-run)." "PTY Flathub dry-run : mention"
  assert_not_contains "$(cat "$captured")" "flatpak install" "PTY Flathub dry-run : pas l'installation de l'application"
  assert_not_contains "$(cat "$PACKFIND_FLATPAK_LOG")" "remote-add" "PTY Flathub dry-run : pas de remote-add réel"

  # Flathub seul, ajout réel, puis la liste.
  setup
  captured=$sandbox/pty_offer.out
  : >"$PACKFIND_FLATPAK_LOG"
  : >"$PACKFIND_FP_ADDED"
  export PACKFIND_FP_REMOTES=""
  PACKFIND_PTY_ANSWERS=o
  set +e
  pty_packfind "$captured" --flatpak --list
  rc=$?
  set -e
  unset PACKFIND_FP_REMOTES
  [[ "$rc" == 0 ]] || {
    printf 'sortie PTY :\n' >&2
    cat -v "$captured" >&2
    fail "PTY Flathub ajout réel doit réussir (code $rc)"
  }
  assert_contains "$(cat "$captured")" "org.mozilla.firefox" "PTY Flathub ajout : la liste suit"
  assert_contains "$(cat "$PACKFIND_FLATPAK_LOG")" "remote-add --user --if-not-exists flathub" "PTY Flathub ajout : remote-add --user"

  # Portée forcée : --system.
  setup
  captured=$sandbox/pty_offer.out
  : >"$PACKFIND_FLATPAK_LOG"
  export PACKFIND_FP_REMOTES=""
  export PACKFIND_FLATPAK_SCOPE=system
  PACKFIND_PTY_ANSWERS=o
  set +e
  pty_packfind "$captured" --flatpak --dry-run --list
  rc=$?
  set -e
  unset PACKFIND_FP_REMOTES PACKFIND_FLATPAK_SCOPE
  [[ "$rc" == 0 ]] || fail "PTY Flathub --system dry-run doit réussir (code $rc)"
  assert_contains "$(cat "$captured")" "flatpak remote-add --system --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo" "PTY Flathub : portée system"

  # Menu : ligne sélectionnable avec la mention d'installation.
  setup
  captured=$sandbox/pty_offer.out
  rm -f -- "$sandbox/bin/flatpak"
  export PACKFIND_MENU_PICK="Applications (Flatpak)  — flatpak absent, installation proposée"
  export PACKFIND_PTY_ANSWERS=n
  pty_packfind "$captured" --dry-run || true
  unset PACKFIND_MENU_PICK
  if ! grep -q 'flatpak absent, installation proposée' "$PACKFIND_MENU_LOG"; then
    printf 'menu :\n' >&2
    cat -v "$PACKFIND_MENU_LOG" >&2
    fail "le menu doit mentionner l'installation proposée quand flatpak manque"
  fi
  if ! grep -q "L'installer maintenant" "$captured"; then
    printf 'sortie PTY :\n' >&2
    cat -v "$captured" >&2
    fail "choisir Flatpak dans le menu doit proposer l'installation"
  fi
  unset PACKFIND_PTY_ANSWERS
}

test_uninstall_from_search() {
  setup
  local out err args captured rc n

  # Aperçu : le raccourci n'apparaît que pour un paquet déjà installé.
  out=$(NO_COLOR=1 stdout_of "$packfind" --aur --preview yay)
  assert_contains "$out" "Installé    : oui (12.3.5-1)" "aperçu yay : installé"
  assert_contains "$out" "Raccourci   : ctrl-d désinstalle" "aperçu yay : raccourci de retrait"
  out=$(NO_COLOR=1 stdout_of "$packfind" --aur --preview alpha)
  assert_contains "$out" "Installé    : non" "aperçu alpha : non installé"
  assert_not_contains "$out" "ctrl-d désinstalle" "aperçu alpha : pas de raccourci de retrait"
  out=$(NO_COLOR=1 stdout_of "$packfind" --pacman --preview extra/bash)
  assert_contains "$out" "Installé    : oui (5.2.37-1)" "aperçu bash : installé"
  assert_contains "$out" "Raccourci   : ctrl-d désinstalle" "aperçu bash : raccourci"
  out=$(NO_COLOR=1 stdout_of "$packfind" --remove --preview vim)
  assert_contains "$out" "Installé    : oui" "aperçu --remove : installé"
  assert_not_contains "$out" "ctrl-d désinstalle" "aperçu --remove : pas de raccourci ctrl-d"
  out=$(NO_COLOR=1 stdout_of "$packfind" --flatpak --preview org.mozilla.firefox)
  assert_contains "$out" "Raccourci   : ctrl-d désinstalle" "aperçu Flatpak installé : raccourci"
  out=$(NO_COLOR=1 stdout_of "$packfind" --flatpak --preview org.gimp.GIMP)
  assert_not_contains "$out" "ctrl-d désinstalle" "aperçu Flatpak non installé : pas de raccourci"

  # Aide.
  out=$("$packfind" --help)
  assert_contains "$out" "ctrl-d" "l'aide décrit ctrl-d"
  assert_contains "$out" "[d]ésinstaller" "l'aide décrit le choix Entrée"

  # Sélecteur : --expect et libellé, pas en mode --remove.
  : >"$PACKFIND_FZF_LOG"
  PACKFIND_PICK=alpha
  export PACKFIND_PICK
  stdout_of "$packfind" --aur --dry-run >/dev/null
  args=$(cat "$PACKFIND_FZF_LOG")
  assert_contains "$args" "--expect=ctrl-d" "le sélecteur AUR attend ctrl-d"
  assert_contains "$args" "désinstalle" "le cadre mentionne désinstalle"
  assert_not_contains "$args" "alt-d:désinstalle" "alt-d reste le défilement de l'aperçu"
  : >"$PACKFIND_FZF_LOG"
  PACKFIND_PICK=extra/vim
  stdout_of "$packfind" --remove --dry-run >/dev/null
  args=$(cat "$PACKFIND_FZF_LOG")
  assert_not_contains "$args" "--expect=ctrl-d" "pas de ctrl-d en mode --remove"
  assert_not_contains "$args" "^d désinstalle" "pas de ^d désinstalle en mode --remove"
  unset PACKFIND_PICK

  # Sélection mixte, sans TTY : message, aucune commande.
  setup
  PACKFIND_PICK=$'yay\nalpha'
  export PACKFIND_PICK
  : >"$PACKFIND_YAY_LOG"
  : >"$PACKFIND_PACMAN_LOG"
  err=$(aur "$packfind" --aur --dry-run 2>&1 >/dev/null) || true
  assert_contains "$err" "mélange des paquets installés" "sélection mixte : message"
  n=$(grep -c -- '-S --noconfirm' "$PACKFIND_YAY_LOG" || true)
  [[ "$n" == 0 ]] || fail "sélection mixte : pas d'installation, obtenu $n"
  n=$(grep -c -- '-Rns' "$PACKFIND_PACMAN_LOG" || true)
  [[ "$n" == 0 ]] || fail "sélection mixte : pas de retrait, obtenu $n"
  unset PACKFIND_PICK

  if ! command -v python3 >/dev/null 2>&1; then
    printf 'python3 absent, tests PTY de désinstallation ignorés\n'
    return 0
  fi

  captured=$sandbox/pty_offer.out

  # Entrée sur un paquet installé, [a]nnuler : pas de commande, retour au sélecteur.
  setup
  captured=$sandbox/pty_offer.out
  PACKFIND_PICK=yay
  export PACKFIND_PICK
  PACKFIND_PTY_ANSWERS=a
  export PACKFIND_PTY_ANSWERS
  set +e
  pty_packfind "$captured" --aur --dry-run
  rc=$?
  set -e
  if ! grep -q '\[r\]éinstaller' "$captured"; then
    printf 'sortie PTY :\n' >&2
    cat -v "$captured" >&2
    fail "Entrée sur un paquet installé : question r/d/a"
  fi
  assert_contains "$(cat "$captured")" "yay est déjà installé" "question : nom du paquet"
  assert_not_contains "$(cat "$captured")" "yay -S" "annuler : pas de réinstallation"
  assert_not_contains "$(cat "$PACKFIND_PACMAN_LOG")" "-Rns" "annuler : pas de retrait"
  [[ "$rc" == 0 ]] || fail "annuler doit quitter proprement (code $rc)"

  # Entrée, [d]ésinstaller, puis refus de confirmation.
  setup
  captured=$sandbox/pty_offer.out
  PACKFIND_PICK=yay
  export PACKFIND_PICK
  PACKFIND_PTY_ANSWERS=d,n
  export PACKFIND_PTY_ANSWERS
  : >"$PACKFIND_PACMAN_LOG"
  pty_packfind "$captured" --aur --dry-run || true
  assert_contains "$(cat "$captured")" "Retirer yay ? [O/n]" "confirmation avant retrait"
  assert_contains "$(cat "$captured")" "Retrait annulé" "refus de confirmation"
  assert_not_contains "$(cat "$PACKFIND_PACMAN_LOG")" "-Rns" "refus : pas de pacman -Rns"
  assert_not_contains "$(cat "$captured")" "sudo pacman -Rns" "refus : pas de dry-run de retrait"

  # Entrée, [d]ésinstaller, confirmation, --dry-run.
  setup
  captured=$sandbox/pty_offer.out
  PACKFIND_PICK=yay
  export PACKFIND_PICK
  PACKFIND_PTY_ANSWERS=d,o
  export PACKFIND_PTY_ANSWERS
  set +e
  pty_packfind "$captured" --aur --dry-run
  rc=$?
  set -e
  [[ "$rc" == 0 ]] || {
    printf 'sortie PTY :\n' >&2
    cat -v "$captured" >&2
    fail "dry-run désinstallation Entrée doit réussir (code $rc)"
  }
  assert_contains "$(cat "$captured")" "sudo pacman -Rns --noconfirm yay" "dry-run Entrée+d : commande de --remove"
  assert_not_contains "$(cat "$PACKFIND_PACMAN_LOG")" "-Rns" "dry-run : pacman n'est pas lancé"
  assert_not_contains "$(cat "$captured")" "yay -S" "désinstaller : pas d'installation"

  # Entrée, [r]éinstaller, --dry-run (pas de seconde confirmation).
  setup
  captured=$sandbox/pty_offer.out
  PACKFIND_PICK=yay
  export PACKFIND_PICK
  PACKFIND_PTY_ANSWERS=r
  export PACKFIND_PTY_ANSWERS
  set +e
  pty_packfind "$captured" --aur --dry-run
  rc=$?
  set -e
  [[ "$rc" == 0 ]] || fail "dry-run réinstallation doit réussir (code $rc)"
  assert_contains "$(cat "$captured")" "yay -S --noconfirm aur/yay" "Entrée+r : réinstallation"
  assert_not_contains "$(cat "$PACKFIND_PACMAN_LOG")" "-Rns" "réinstaller : pas de retrait"

  # ctrl-d, confirmation, --dry-run (pacman et --review).
  setup
  captured=$sandbox/pty_offer.out
  PACKFIND_PICK=extra/vim
  export PACKFIND_PICK PACKFIND_FZF_KEY=ctrl-d
  PACKFIND_PTY_ANSWERS=o
  export PACKFIND_PTY_ANSWERS
  set +e
  pty_packfind "$captured" --pacman --dry-run
  rc=$?
  set -e
  unset PACKFIND_FZF_KEY
  [[ "$rc" == 0 ]] || {
    printf 'sortie PTY :\n' >&2
    cat -v "$captured" >&2
    fail "dry-run ctrl-d doit réussir (code $rc)"
  }
  assert_contains "$(cat "$captured")" "Retirer vim ? [O/n]" "ctrl-d : confirmation"
  assert_contains "$(cat "$captured")" "sudo pacman -Rns --noconfirm vim" "ctrl-d dry-run : pacman -Rns"
  setup
  captured=$sandbox/pty_offer.out
  PACKFIND_PICK=extra/vim
  export PACKFIND_PICK PACKFIND_FZF_KEY=ctrl-d
  PACKFIND_PTY_ANSWERS=o
  export PACKFIND_PTY_ANSWERS
  set +e
  pty_packfind "$captured" --pacman --review --dry-run
  rc=$?
  set -e
  unset PACKFIND_FZF_KEY
  [[ "$rc" == 0 ]] || fail "ctrl-d --review dry-run (code $rc)"
  assert_contains "$(cat "$captured")" "sudo pacman -Rns vim" "ctrl-d --review : pas de --noconfirm"

  # ctrl-d sur un paquet non installé.
  setup
  captured=$sandbox/pty_offer.out
  PACKFIND_PICK=alpha
  export PACKFIND_PICK PACKFIND_FZF_KEY=ctrl-d
  PACKFIND_PTY_ANSWERS=
  export PACKFIND_PTY_ANSWERS
  pty_packfind "$captured" --aur --dry-run || true
  unset PACKFIND_FZF_KEY
  assert_contains "$(cat "$captured")" "n'est installé : rien à retirer" "ctrl-d sur un non installé"

  # Sélection mixte, Entrée, avec TTY.
  setup
  captured=$sandbox/pty_offer.out
  PACKFIND_PICK=$'yay\nalpha'
  export PACKFIND_PICK
  PACKFIND_PTY_ANSWERS=
  export PACKFIND_PTY_ANSWERS
  : >"$PACKFIND_YAY_LOG"
  pty_packfind "$captured" --aur --dry-run || true
  assert_contains "$(cat "$captured")" "mélange des paquets installés" "PTY mixte : message"
  assert_not_contains "$(cat "$captured")" "yay -S" "PTY mixte : pas d'installation"
  assert_not_contains "$(cat "$PACKFIND_PACMAN_LOG")" "-Rns" "PTY mixte : pas de retrait"

  # Flatpak : ctrl-d, dry-run, --review.
  setup
  captured=$sandbox/pty_offer.out
  PACKFIND_PICK=org.mozilla.firefox
  export PACKFIND_PICK PACKFIND_FZF_KEY=ctrl-d
  PACKFIND_PTY_ANSWERS=o
  export PACKFIND_PTY_ANSWERS
  set +e
  pty_packfind "$captured" --flatpak --dry-run
  rc=$?
  set -e
  unset PACKFIND_FZF_KEY
  [[ "$rc" == 0 ]] || {
    printf 'sortie PTY :\n' >&2
    cat -v "$captured" >&2
    fail "Flatpak ctrl-d dry-run (code $rc)"
  }
  assert_contains "$(cat "$captured")" "Retirer Firefox ? [O/n]" "Flatpak : nom lisible"
  assert_contains "$(cat "$captured")" "flatpak uninstall -y org.mozilla.firefox" "Flatpak dry-run : uninstall -y"
  setup
  captured=$sandbox/pty_offer.out
  PACKFIND_PICK=org.mozilla.firefox
  export PACKFIND_PICK PACKFIND_FZF_KEY=ctrl-d
  PACKFIND_PTY_ANSWERS=o
  export PACKFIND_PTY_ANSWERS
  set +e
  pty_packfind "$captured" --flatpak --review --dry-run
  rc=$?
  set -e
  unset PACKFIND_FZF_KEY
  [[ "$rc" == 0 ]] || fail "Flatpak ctrl-d --review (code $rc)"
  assert_contains "$(cat "$captured")" "flatpak uninstall org.mozilla.firefox" "Flatpak --review : pas de -y"
  assert_not_contains "$(cat "$captured")" "flatpak uninstall -y" "Flatpak --review : -y absent"

  # Retrait réel : la marque disparaît au rafraîchissement de la liste.
  setup
  captured=$sandbox/pty_offer.out
  rm -f -- "$PACKFIND_FZF_INPUT.1" "$PACKFIND_FZF_INPUT.2"
  PACKFIND_PICK=yay
  export PACKFIND_PICK PACKFIND_FZF_KEY=ctrl-d
  PACKFIND_PTY_ANSWERS=o
  export PACKFIND_PTY_ANSWERS
  set +e
  pty_packfind "$captured" --aur --no-banner
  rc=$?
  set -e
  unset PACKFIND_FZF_KEY
  [[ "$rc" == 0 ]] || {
    printf 'sortie PTY :\n' >&2
    cat -v "$captured" >&2
    fail "retrait réel (code $rc)"
  }
  assert_contains "$(cat "$PACKFIND_PACMAN_LOG")" "-Rns --noconfirm yay" "retrait réel : pacman -Rns"
  assert_contains "$(cat "$captured")" "Retrait terminé" "retrait réel : message"
  [[ -r "${PACKFIND_FZF_INPUT}.1" && -r "${PACKFIND_FZF_INPUT}.2" ]] || {
    printf 'entrées fzf :\n' >&2
    ls -l "$PACKFIND_FZF_INPUT"* >&2 || true
    fail "le sélecteur doit se rouvrir après le retrait"
  }
  assert_contains "$(cat "${PACKFIND_FZF_INPUT}.1")" $'yay\t' "avant retrait : yay est dans la liste"
  if grep -a $'yay\t' "${PACKFIND_FZF_INPUT}.2" | grep -q 'installé'; then
    printf 'seconde liste :\n' >&2
    grep -a '^yay' "${PACKFIND_FZF_INPUT}.2" >&2 || true
    fail "après retrait : yay ne doit plus être marqué installé"
  fi
  # Et un --list ultérieur non interactif confirme l'état.
  out=$(NO_COLOR=1 stdout_of "$packfind" --aur --list)
  line=$(printf '%s\n' "$out" | awk -F '\t' '$1 == "yay" { print }')
  [[ "$line" == "yay" ]] || fail "après retrait, --list ne marque plus yay : $line"

  unset PACKFIND_PICK PACKFIND_PTY_ANSWERS PACKFIND_FZF_KEY
}

test_installed() {
  setup
  local out err args captured line

  # Liste : explicites officiels, AUR, Flatpak, avec versions.
  out=$(stdout_of "$packfind" --installed --list)
  assert_contains "$out" $'pacman/vim\tvim\tpacman\t9.1-1' "liste installés : vim officiel"
  assert_contains "$out" $'aur/yay\tyay\tAUR\t12.3.5-1' "liste installés : yay AUR"
  assert_contains "$out" $'flatpak/org.mozilla.firefox\tFirefox\tFlatpak\t133.0' "liste installés : Firefox"
  assert_contains "$out" $'flatpak/com.spotify.Client\tSpotify\tFlatpak\t1.2.52' "liste installés : Spotify"
  assert_not_contains "$out" "filesystem" "sans dépendances : filesystem absent"
  # --remove --list reste le format historique (noms seuls).
  out=$(stdout_of "$packfind" --remove --list)
  [[ "$out" == $'vim\nyay' ]] || fail "--remove --list reste vim/yay : $out"
  # --remove --installed unifie vers --installed.
  out=$(stdout_of "$packfind" --remove --installed --list)
  assert_contains "$out" $'pacman/vim\tvim\tpacman\t9.1-1' "--remove --installed : même liste que --installed"
  out=$(stdout_of "$packfind" --installed --remove --list)
  assert_contains "$out" $'aur/yay\tyay\tAUR\t12.3.5-1' "--installed --remove : même liste"

  # Colonnes façon btop.
  out=$(NO_COLOR=1 stdout_of "$packfind" --installed --list --rows)
  assert_contains "$out" "Paquet:" "colonne Paquet"
  assert_contains "$out" "Source:" "colonne Source"
  assert_contains "$out" "Version:" "colonne Version"
  assert_contains "$out" "pacman" "source pacman dans les lignes"
  assert_contains "$out" "AUR" "source AUR"
  assert_contains "$out" "Flatpak" "source Flatpak"
  assert_not_contains "$out" "État:" "pas de colonne État"

  # Sans flatpak : seulement pacman et AUR.
  rm -f -- "$sandbox/bin/flatpak"
  out=$(stdout_of "$packfind" --installed --list)
  assert_contains "$out" $'pacman/vim\tvim\tpacman\t9.1-1' "sans flatpak : vim reste"
  assert_not_contains "$out" "Firefox" "sans flatpak : pas d'applications Flatpak"
  setup

  # Fiches selon la source.
  out=$(NO_COLOR=1 stdout_of "$packfind" --installed --preview pacman/vim)
  assert_contains "$out" "Nom" "fiche vim : Nom"
  assert_contains "$out" "Installé    : oui" "fiche vim : installé"
  assert_contains "$out" "ctrl-d désinstalle" "fiche vim : raccourci"
  out=$(NO_COLOR=1 stdout_of "$packfind" --installed --preview aur/yay)
  assert_contains "$out" "Nom" "fiche yay : Nom"
  assert_contains "$out" "oui" "fiche yay : installé"
  out=$(NO_COLOR=1 stdout_of "$packfind" --installed --preview flatpak/org.mozilla.firefox)
  assert_contains "$out" "Firefox" "fiche Flatpak : nom"
  assert_contains "$out" "133.0" "fiche Flatpak : version"

  # Sélecteur : invite, thème, expect, bascule dépendances.
  : >"$PACKFIND_FZF_LOG"
  PACKFIND_PICK=pacman/vim
  export PACKFIND_PICK
  stdout_of "$packfind" --installed --dry-run >/dev/null || true
  args=$(cat "$PACKFIND_FZF_LOG")
  assert_contains "$args" "--prompt installés" "invite installés"
  assert_contains "$args" "--expect=ctrl-d" "expect ctrl-d"
  assert_contains "$args" "ctrl-t" "expect ctrl-t"
  assert_contains "$args" "dépendances" "libellé de la bascule dépendances"
  assert_contains "$args" "explicites" "bandeau : compteur de paquets explicites"
  assert_contains "$args" "border:red" "thème retrait (rouge)"
  unset PACKFIND_PICK

  # --select mixte, sans confirmation (comme --remove --select).
  out=$(stdout_of "$packfind" --installed --dry-run --select 'pacman/vim,flatpak/org.mozilla.firefox')
  [[ "$out" == $'sudo pacman -Rns --noconfirm vim\nflatpak uninstall -y org.mozilla.firefox' ]] || fail "dry-run mixte --select : $out"
  out=$(stdout_of "$packfind" --installed --review --dry-run --select 'aur/yay,flatpak/com.spotify.Client')
  [[ "$out" == $'sudo pacman -Rns yay\nflatpak uninstall com.spotify.Client' ]] || fail "dry-run --review mixte : $out"

  # Confirmation PTY : une liste, puis les deux commandes.
  PACKFIND_PICK=$'pacman/vim\nflatpak/org.mozilla.firefox'
  export PACKFIND_PICK
  export PACKFIND_PTY_ANSWERS=o
  captured=$sandbox/pty_installed.out
  pty_packfind "$captured" --installed --dry-run || fail "PTY --installed --dry-run a échoué"
  if ! grep -q 'Retirer vim et Firefox' "$captured"; then
    printf 'sortie PTY :\n' >&2
    cat -v "$captured" >&2
    fail "la confirmation doit lister vim et Firefox"
  fi
  if ! grep -q 'sudo pacman -Rns --noconfirm vim' "$captured"; then
    printf 'sortie PTY :\n' >&2
    cat -v "$captured" >&2
    fail "après confirmation, pacman -Rns vim"
  fi
  if ! grep -q 'flatpak uninstall -y org.mozilla.firefox' "$captured"; then
    printf 'sortie PTY :\n' >&2
    cat -v "$captured" >&2
    fail "après confirmation, flatpak uninstall firefox"
  fi

  # Refus : aucune commande.
  setup
  PACKFIND_PICK=pacman/vim
  export PACKFIND_PICK
  export PACKFIND_PTY_ANSWERS=n
  captured=$sandbox/pty_installed_no.out
  pty_packfind "$captured" --installed --dry-run || true
  if ! grep -q 'Retrait annulé' "$captured"; then
    printf 'sortie PTY :\n' >&2
    cat -v "$captured" >&2
    fail "un non à la confirmation doit annuler le retrait"
  fi
  if grep -q 'pacman -Rns' "$captured"; then
    fail "annulation : pas de commande pacman"
  fi

  # Retrait réel, rafraîchissement, on reste dans le sélecteur.
  setup
  rm -f -- "$PACKFIND_FZF_INPUT.1" "$PACKFIND_FZF_INPUT.2"
  PACKFIND_PICK=$'pacman/vim\nflatpak/org.mozilla.firefox'
  export PACKFIND_PICK
  export PACKFIND_PTY_ANSWERS=o
  captured=$sandbox/pty_installed_rm.out
  pty_packfind "$captured" --installed || fail "PTY retrait réel a échoué"
  [[ -r "${PACKFIND_FZF_INPUT}.1" && -r "${PACKFIND_FZF_INPUT}.2" ]] || {
    printf 'captures fzf :\n' >&2
    ls -l "$PACKFIND_FZF_INPUT"* >&2 || true
    fail "deux ouvertures du sélecteur attendues après le retrait"
  }
  assert_contains "$(cat "${PACKFIND_FZF_INPUT}.1")" $'pacman/vim\t' "avant retrait : vim dans la liste"
  assert_contains "$(cat "${PACKFIND_FZF_INPUT}.1")" $'flatpak/org.mozilla.firefox\t' "avant retrait : Firefox dans la liste"
  if grep -a $'pacman/vim\t' "${PACKFIND_FZF_INPUT}.2"; then
    printf 'liste après :\n' >&2
    cat -v "${PACKFIND_FZF_INPUT}.2" >&2
    fail "après retrait, vim ne doit plus figurer"
  fi
  if grep -a $'flatpak/org.mozilla.firefox\t' "${PACKFIND_FZF_INPUT}.2"; then
    fail "après retrait, Firefox ne doit plus figurer"
  fi
  assert_contains "$(cat "${PACKFIND_FZF_INPUT}.2")" $'aur/yay\t' "après retrait, yay reste"
  grep -qx vim "$PACKFIND_PACMAN_REMOVED" || fail "pacman a enregistré le retrait de vim"
  grep -qx org.mozilla.firefox "$PACKFIND_FP_REMOVED" || fail "flatpak a enregistré le retrait de firefox"

  # Menu → 4e ligne, puis dry-run.
  setup
  export PACKFIND_MENU_PICK="Paquets installés  — voir et désinstaller"
  PACKFIND_PICK=aur/yay
  export PACKFIND_PICK
  export PACKFIND_PTY_ANSWERS=o
  captured=$sandbox/pty_menu_installed.out
  pty_packfind "$captured" --dry-run || fail "PTY menu Paquets installés a échoué"
  if ! grep -q 'Paquets installés' "$PACKFIND_MENU_LOG"; then
    fail "le menu a bien proposé Paquets installés"
  fi
  if ! grep -q 'sudo pacman -Rns --noconfirm yay' "$captured"; then
    printf 'sortie PTY :\n' >&2
    cat -v "$captured" >&2
    fail "le 4e choix du menu doit ouvrir la vue installés et retirer yay"
  fi

  # Bascule ctrl-t : les dépendances (filesystem, bash) apparaissent.
  setup
  rm -f -- "$PACKFIND_FZF_INPUT.1" "$PACKFIND_FZF_INPUT.2"
  PACKFIND_PICK=pacman/vim
  export PACKFIND_PICK PACKFIND_FZF_KEY=ctrl-t
  stdout_of "$packfind" --installed --dry-run >/dev/null || true
  [[ -r "${PACKFIND_FZF_INPUT}.1" && -r "${PACKFIND_FZF_INPUT}.2" ]] || fail "ctrl-t doit rouvrir le sélecteur"
  assert_not_contains "$(cat "${PACKFIND_FZF_INPUT}.1")" "filesystem" "avant bascule : pas de filesystem"
  assert_contains "$(cat "${PACKFIND_FZF_INPUT}.2")" "filesystem" "après ctrl-t : filesystem (dépendance)"
  assert_contains "$(cat "${PACKFIND_FZF_INPUT}.2")" $'pacman/bash\t' "après ctrl-t : bash"
  args=$(cat "$PACKFIND_FZF_LOG")
  assert_contains "$args" "comprises" "bandeau après ctrl-t : dépendances comprises"

  unset PACKFIND_PICK PACKFIND_PTY_ANSWERS PACKFIND_FZF_KEY PACKFIND_MENU_PICK
}

test_help_and_version
test_missing_helper
test_missing_fzf_and_pacman
test_bad_options
test_cache_and_markers
test_filter_and_all_mode
test_preview_and_pkgbuild
test_dry_run_and_fzf_args
test_cancel_and_execute
test_prefer_yay_then_paru
test_remove_list
test_install_script
test_make_install
test_from_launcher
test_banner_skipped_without_tty
test_banner_spinner_pty
test_spinner_ctrl_c_pty
test_pacman_and_aur_flags
test_flatpak
test_flatpak_setup
test_uninstall_from_search
test_installed
test_source_menu_pty
test_rows_alignment
test_preview_fold
test_fzf_tiers
test_condense_french_yay
test_pty

printf 'tests packfind : ok\n'
