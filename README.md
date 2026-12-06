<img width="702" height="448" alt="image" src="https://github.com/user-attachments/assets/ce52564b-0c53-4818-84ce-538702b7691c" />

<img width="1212" height="788" alt="image" src="https://github.com/user-attachments/assets/06adbde0-9407-4e5a-a4ac-0be5b1ef77bc" />

<img width="1230" height="816" alt="image" src="https://github.com/user-attachments/assets/048d1d59-5f9a-4340-bf4b-f949a3670d93" />

<img width="1230" height="816" alt="image" src="https://github.com/user-attachments/assets/a946ce38-2acf-4b5e-beff-b08284b1510d" />






# packfind

`packfind` ouvre un sélecteur [fzf](https://github.com/junegunn/fzf) sur les paquets des dépôts officiels, de l’AUR ou les applications Flatpak de Flathub, montre la fiche du paquet sous le curseur, et installe la sélection. Les paquets officiels passent par `pacman` ; l’AUR passe par `yay` ou `paru` ; Flatpak passe par `flatpak` (voir « Flatpak »). Le geste est celui d’Omarchy : `omarchy-pkg-aur-install`, `omarchy-pkg-install` et `omarchy-pkg-remove`.

Tab ajoute un paquet à la sélection. Entrée lance l’installation. Échap annule.

## Dépendances

Arch Linux ou un dérivé (EndeavourOS, CachyOS, Manjaro, …). Le noyau n’a pas d’importance.

| Outil | Rôle |
| --- | --- |
| `pacman` | base du système, liste des paquets installés, retrait |
| `fzf` 0.42 ou plus récent | sélecteur (cadres séparés dès 0.58, voir « Habillage ») |
| `yay` ou `paru` | lecture de l’AUR et installation AUR (pas nécessaire en mode `--pacman`) |
| `flatpak` | optionnel : source Flatpak (`--flatpak`), avec le dépôt Flathub configuré (voir « Flatpak ») |
| `sudo` | installation et retrait pacman et AUR (Flatpak passe par polkit) |
| `bash` 4.4 ou plus | le script |

`fzf` vient des dépôts officiels :

```bash
sudo pacman -S --needed fzf
```

Sur EndeavourOS, `yay` est souvent déjà proposé. Sinon, un assistant binaire suffit :

```bash
sudo pacman -S --needed base-devel git
git clone https://aur.archlinux.org/yay-bin.git
cd yay-bin && makepkg -si
```

La même méthode fonctionne avec [paru-bin](https://aur.archlinux.org/packages/paru-bin). Si les deux sont installés, `packfind` utilise `yay`. `AUR_HELPER=paru` force l’autre.

## Installation

Depuis ce dossier.

Dans le dossier personnel :

```bash
./install.sh
```

Le script est copié dans `~/.local/bin`, le raccourci du lanceur (`packfind.desktop`) dans `~/.local/share/applications`, et l’icône (`packfind.svg`, le colis isométrique) dans `~/.local/share/icons/hicolor/scalable/apps`. Si `~/.local/bin` n’est pas dans le `PATH`, ajoutez dans `~/.bashrc` :

```bash
export PATH="$HOME/.local/bin:$PATH"
```

L’entrée `packfind` apparaît alors dans le lanceur d’applications (Walker sur Omarchy, ou celui de GNOME et KDE). Le fichier `.desktop` pointe vers le binaire installé (`~/.local/bin/packfind --from-launcher`) et, en installation utilisateur, vers le chemin absolu de l’icône, pour que Walker la trouve sans passer par le thème. `update-desktop-database` et `gtk-update-icon-cache` sont appelés s’ils sont disponibles.

En root, sans `PREFIX`, l’installation va dans `/usr/local` (`/usr/local/bin`, `/usr/local/share/applications` et `/usr/local/share/icons/hicolor/scalable/apps`).

Avec make, éventuellement ailleurs :

```bash
make install
make install PREFIX=/usr/local
```

Le raccourci est installé dans `$(PREFIX)/share/applications`, l’icône dans `$(PREFIX)/share/icons/hicolor/scalable/apps`. `make uninstall` retire le binaire, le raccourci et l’icône.

Comme paquet local, avec `base-devel` :

```bash
makepkg -si
```

Pacman installe alors `/usr/bin/packfind`, `/usr/share/applications/packfind.desktop` et `/usr/share/icons/hicolor/scalable/apps/packfind.svg`. `makepkg -si` construit le paquet sur la machine ; ce n’est pas un paquet publié sur l’AUR.

Depuis le lanceur, packfind ouvre un terminal s’il n’en a pas déjà un (`xdg-terminal-exec` s’il est là, sinon `$TERMINAL`, sinon alacritty, ghostty, kitty, foot, gnome-terminal, konsole…). Après une installation ou un retrait, le sélecteur se rafraîchit et reste ouvert (Échap ferme la fenêtre). En cas d’erreur, le message reste affiché jusqu’à Entrée (`--from-launcher` ou `PACKFIND_LAUNCHER=1`).

## Utilisation

```bash
packfind                  # menu : paquets officiels, AUR, Flatpak ou installés
packfind firefox          # le menu, puis la requête déjà saisie dans fzf
packfind --pacman         # dépôts officiels seulement (sans menu)
packfind --pacman bash
packfind --aur            # AUR seulement (sans menu)
packfind --aur firefox
packfind --all            # dépôts officiels et AUR (sans menu)
packfind --all linux
packfind --flatpak        # applications Flatpak de Flathub (sans menu)
packfind --flatpak firefox
packfind --installed      # tout ce qui est installé (pacman, AUR, Flatpak)
packfind --remove         # paquets explicitement installés (pacman -Qqe)
packfind --remove --pacman
packfind --remove --aur
packfind --remove --flatpak
packfind --remove vim
```

Dans un terminal, sans `--pacman`, `--aur`, `--flatpak`, `--installed` ni `--all`, le lancement affiche d’abord le bandeau pixel `PACKFIND`, puis un menu fzf :

```
packfind · choisir la source
↑↓ choisir · Entrée valide · Échap quitte

Paquets officiels (pacman)
AUR (yay/paru)
Applications (Flatpak)
Paquets installés  — voir et désinstaller

source >
```

Échap quitte sans rien installer. Si `yay` et `paru` sont absents, la ligne AUR le signale ; la choisir affiche alors une indication d’installation. Si `flatpak` manque, la ligne Flatpak reste sélectionnable, avec la mention « flatpak absent, installation proposée » : la choisir propose d’installer Flatpak, puis d’ajouter Flathub. Une requête initiale (`packfind firefox`) reste transmise au sélecteur après le menu.

Le menu est omis avec `--pacman`, `--aur`, `--flatpak`, `--installed`, `--all`, `--select`, `--list`, `--preview`, `--pkgbuild`, ou quand la sortie n’est pas un terminal. Dans ces cas, sans option de source, le comportement reste celui de l’AUR (comme avant).

Après le choix (ou le drapeau), une petite animation (points braille) le temps de télécharger la liste : « Chargement de la liste des paquets… ». L’animation disparaît dès que le sélecteur s’ouvre. Si le cache est encore valable, elle est omise (ou à peine perceptible). Le bandeau et l’animation vont sur la sortie d’erreur, pour laisser la sortie standard propre. Ils sont aussi désactivés quand la sortie n’est pas un terminal (tuyaux, `--list`, `--select`, les tests), avec `--no-banner`, ou si `PACKFIND_NO_BANNER` est défini. `NO_COLOR` garde le bandeau, sans couleur (voir « Habillage »).

La première ouverture télécharge la liste (via `pacman -Sl` pour les dépôts officiels, via l’assistant pour l’AUR, via `flatpak remote-ls` pour Flathub). Chaque source a son propre cache, gardé 12 heures dans `~/.cache/packfind` (ou `$XDG_CACHE_HOME/packfind`) : `list-pacman.txt`, `list-aur-yay.txt`, `list-flatpak.txt`, etc.

```bash
packfind --refresh        # ignore le cache
packfind --list           # affiche la liste, sans fzf
packfind --list fire      # filtre non interactif
packfind --preview yay    # fiche AUR (yay -Siia / paru -Siia)
packfind --pacman --preview bash
                         # fiche officielle (pacman -Si)
packfind --pkgbuild yay   # PKGBUILD AUR
```

Les paquets déjà installés portent la marque `installé`. Dans fzf, la requête `installé` ne garde que ceux-là.

Installation ou retrait sans ouvrir le sélecteur :

```bash
packfind --dry-run --select yay-bin,visual-studio-code-bin
packfind --select yay-bin
packfind --pacman --dry-run --select bash
packfind --pacman --select extra/bash
packfind --remove --dry-run --select vim
```

Par défaut, la commande reçoit `--noconfirm`, comme `omarchy-pkg-aur-install`. En mode officiel, l’installation est `sudo pacman -S`. En mode AUR, les paquets sont préfixés `aur/` pour ne pas les confondre avec un paquet des dépôts, et l’assistant (`yay` ou `paru`) s’en charge. Le retrait via `--remove` utilise `sudo pacman -Rns`, éventuellement limité aux paquets natifs (`--pacman`) ou étrangers (`--aur`). `--review` laisse l’assistant ou pacman demander confirmation :

```bash
packfind --review
```

Un `sudo` est demandé une fois, puis son horodatage est prolongé le temps d’une compilation.

La quatrième ligne du menu, « Paquets installés », ouvre une vue d’ensemble (`packfind --installed`) : les paquets pacman explicitement installés (`pacman -Qe`), en distinguant dépôts officiels et AUR / étrangers (`pacman -Qm`), et les applications Flatpak si `flatpak` est présent. Les colonnes sont Paquet / Source (`pacman`, `AUR`, `Flatpak`) / Version, et le bandeau affiche le nombre. `ctrl-t` inclut aussi les dépendances (`pacman -Q` complet). Entrée ou `ctrl-d` propose le retrait, après une confirmation qui liste toute la sélection. Une sélection mixte (pacman et Flatpak) est acceptée : packfind lance `sudo pacman -Rns` puis `flatpak uninstall`, après une seule confirmation. `--dry-run` et `--review` sont respectés. Après le retrait, la liste est rafraîchie et le sélecteur reste ouvert.

`--remove` reste le retrait rapide d’une seule source (liste `pacman -Qqe` ou `--remove --flatpak`, sans confirmation packfind, puis sortie). `packfind --remove --installed` (ou l’inverse) ouvre la même vue que `--installed`, pour éviter deux modes qui se chevauchent.

## Flatpak

Troisième source du menu, ou directement avec `--flatpak` (sans menu). Elle liste les applications de Flathub et sert de la même manière : Tab marque, Entrée installe, Échap annule.

```bash
packfind --flatpak                   # sélecteur des applications Flathub
packfind --flatpak firefox           # avec une requête déjà saisie
packfind --flatpak --list --rows     # le tableau Application / Identifiant / État
packfind --flatpak --preview org.mozilla.firefox
packfind --flatpak --dry-run --select org.mozilla.firefox,org.gimp.GIMP
packfind --remove --flatpak          # applications Flatpak installées
```

```
╭─┤¹applications├─ ↑↓ choisir ─ Tab marque ─ ↵ installe ─────╮
│ Application:      Identifiant:                  État:      │
├────────────────────────────────────────────────────────────┤
│ Firefox           org.mozilla.firefox           ✓ installé │
│ GIMP              org.gimp.GIMP                            │
│ Spotify           com.spotify.Client            ✓ installé │
╰────────────────────────────────────────────────────────────╯
```

- **Liste** : `flatpak remote-ls --app --columns=application,name,version,description flathub`, mise en cache 12 heures comme les autres sources (`list-flatpak.txt`, voir `--refresh`). La recherche porte sur le nom et l’identifiant.
- **État** : la marque `✓ installé` vient de `flatpak list --app`.
- **Fiche** : `flatpak remote-info flathub IDENTIFIANT` (nom, identifiant, version, description, licence, taille, source, exécution, état installé). La commande est limitée à 8 secondes (`PACKFIND_FLATPAK_TIMEOUT`) ; si elle échoue ou dépasse le délai, la fiche est tirée du cache (nom, version, description) avec une remarque. En mode retrait, la fiche vient de `flatpak info`. Il n’y a pas de PKGBUILD pour Flatpak : `alt-b` n’est pas proposé.
- **Installation** : `flatpak install --user|--system -y flathub IDENTIFIANT…`. La portée est celle où le dépôt `flathub` est configuré : `--user` s’il l’est pour l’utilisateur (il passe en premier), sinon `--system`. `PACKFIND_FLATPAK_SCOPE=user` ou `system` la force. `--review` retire `-y` pour que flatpak demande confirmation. Pas de `sudo` : une installation système passe par polkit, qui demande le mot de passe au besoin.
- **Retrait** : `flatpak uninstall -y IDENTIFIANT…`, sur toutes les installations.
- **Hors `--all`** : Flatpak ne se combine pas avec `--all`, `--pacman` ni `--aur`.

Si `flatpak` ou le dépôt Flathub manque, `packfind` propose de l’installer, dans un terminal :

```
packfind: Flatpak n'est pas installé. L'installer maintenant ? [O/n]
```

Une réponse affirmative (entrée vide, `O`, `oui`) lance `sudo pacman -S --needed flatpak`, puis propose d’ajouter Flathub :

```
packfind: Le dépôt Flathub n'est pas configuré. L'ajouter maintenant ? [O/n]
```

L’ajout est `flatpak remote-add --user|--system --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo`. La portée suit `PACKFIND_FLATPAK_SCOPE` si elle est posée, sinon `--user` (ou `--system` si on est root). Ensuite `packfind` enchaîne sur la liste Flatpak. Après une première installation de Flatpak, une reconnexion (ou un redémarrage de la session) peut être nécessaire pour que les applications apparaissent dans le lanceur.

`--dry-run` affiche ces commandes sans les lancer. Si l’on refuse, ou s’il n’y a pas de terminal, `packfind` s’arrête avec un message clair au lieu de planter :

```
packfind: Flatpak est introuvable.
Pour l'installer, puis ajouter Flathub :
  sudo pacman -S --needed flatpak
  flatpak remote-add --user --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo
```

Le retrait n’exige que `flatpak` ; la liste, la fiche et l’installation demandent aussi Flathub. Il n’y a pas d’option `--yes` : l’installation de Flatpak ou de Flathub demande toujours confirmation dans un terminal.

## Habillage

L’interface s’inspire du moniteur d’activité `btop` : chaque volet a son propre cadre arrondi, avec son titre incrusté dans la bordure et les raccourcis à côté.

```
╭─┤packfind├─────────────────────────────────╮ ╭─┤²infos├─ ? masque ─ alt-j/k ──╮
│ dépôts officiels · pacman · 16264 paquets  │ │ Nom         : fzf              │
╰────────────────────────────────────────────╯ │ Version     : 0.60.0-1         │
╭─┤³recherche├─ Échap quitte ────────────────╮ │ Source      : extra            │
│ pacman > fir                       3/16264 │ │ Description : Command-line     │
╰────────────────────────────────────────────╯ │               fuzzy finder     │
╭─┤¹paquets├─ ↑↓ choisir ─ Tab marque ─ ↵ ───╮ │ Installé    : oui (0.60.0-1)   │
│ Paquet:               Dépôt:   État:       │ ╰────────────────────────────────╯
├────────────────────────────────────────────┤
│ firefox               extra                │
│ fzf                   extra    ✓ installé  │
│ neovim                extra                │
╰────────────────────────────────────────────╯
```

- **Colonnes alignées** : `Paquet:`, `Dépôt:`, `État:` (`Application:`, `Identifiant:`, `État:` pour Flatpak), avec une ligne d’en-tête. La recherche porte sur ces colonnes (« extra firefox », « installé »…). `packfind --list --rows` imprime le même tableau (le jeton `dépôt/nom` reste le champ 1, séparé par une tabulation). Sans `--rows`, `--list` garde son format brut, utilisable dans un script.
- **Barre de sélection pleine largeur** en vidéo inverse, lisible sur tout fond.
- **Aperçu replié à la largeur du volet** : les lignes suivantes s’alignent sous la valeur, sans marque `↳`.
- **Couleurs du terminal** : le sélecteur n’utilise que les couleurs ANSI du terminal (bleu, magenta, vert, rouge) et le fond/texte par défaut, jamais de RVB. Il suit donc le thème en cours d’Omarchy, clair ou sombre. Le retrait passe les cadres en rouge. Le menu de source garde son bouton vert.
- **Bandeau** `PACKFIND` en pixels (blocs pleins `█`, demi-blocs `▀` pour les gouttes violettes), centré, avec un dégradé vertical. Thème sombre : lavande `#c5c9f5` → bleu ciel `#7dcfff` → indigo `#7aa2f7`. Thème clair : mêmes teintes assombries (violet `#7846c8`, bleu `#0070b4`, indigo `#1e3e96`) pour rester lisibles sur un fond crème. Le thème est choisi par `PACKFIND_THEME` (`light` ou `dark`), sinon par `COLORFGBG`, sinon en interrogeant le terminal (séquence OSC 11, réponse en 0,3 s au plus), sinon sombre.
- **Bandeau adaptatif** : 76 colonnes ou plus pour le grand format, 38 colonnes ou plus pour une version en demi-blocs, sinon un simple titre. Couleur 24 bits si `COLORTERM` vaut `truecolor` ou `24bit`, sinon 256 couleurs, sinon 16 couleurs. Avec `NO_COLOR`, tout est sans couleur (`--no-color` pour fzf).

Selon la version de fzf, l’interface s’adapte :

| fzf | Disposition |
| --- | --- |
| 0.72 ou plus | cadres séparés ; la ligne d’en-tête des colonnes est dans le cadre de la liste |
| 0.58 à 0.71 | cadres séparés ; la ligne d’en-tête des colonnes est sous le contexte |
| plus ancien | un seul cadre `packfind` et l’en-tête sur deux lignes |

## Raccourcis

| Touche | Action |
| --- | --- |
| Tab | ajouter ou retirer de la sélection |
| Maj-Tab | retirer de la sélection |
| Entrée | installer ; si la sélection est déjà installée : [r]éinstaller, [d]ésinstaller ou [a]nnuler |
| Échap | annuler |
| `?` ou alt-p | masquer ou afficher l’aperçu |
| alt-j / alt-k | défiler l’aperçu |
| alt-d / alt-u | demi-page dans l’aperçu |
| ctrl-d | désinstaller la sélection déjà installée (avec confirmation). Vue « installés » : même action qu’Entrée |
| ctrl-t | vue « installés » : afficher ou masquer les dépendances |
| alt-b | PKGBUILD AUR (installation AUR seulement, pas pour pacman ni Flatpak) |
| alt-B | revenir à la fiche |
| ctrl-r | retélécharger la liste |

L’aperçu est un volet étroit à droite (38 % de la largeur), ou en bas sur 30 % de la hauteur quand le terminal fait moins de 100 colonnes : la liste des paquets reste la zone principale. `?` (ou alt-p) le masque ou le réaffiche. alt-b agrandit le volet (65 %) le temps de lire le PKGBUILD ; alt-B revient à la fiche.

La fiche est condensée : nom, version, source (dépôt ou AUR), description, URL, état installé, et pour l’AUR les votes, la popularité, le mainteneur et la date de mise à jour. Les longues listes (dépendances, licences, conflits, paqueteur, tailles…) sont retirées ; les dépendances sont résumées sur une ligne, par exemple `Dépendances : 9 (+4 optionnelles)`. `packfind --preview PAQUET` affiche la même fiche condensée ; `PACKFIND_PREVIEW_FULL=1` rend la fiche complète de pacman, yay ou paru.

Exemple :

```
Nom         : visual-studio-code-bin
Version     : 1.95.3-1
Source      : aur
Description : Visual Studio Code (vscode): Editor for building and debugging …
URL         : https://code.visualstudio.com/
Installé    : oui (1.95.3-1)
AUR         : 1408 votes · popularité 21.37
Mainteneur  : dcelasun
Mise à jour : Wed 20 Nov 2024
Dépendances : 13 (+3 optionnelles)
```
 Quand un paquet (ou toute la sélection) porte déjà la marque `✓ installé`, Entrée ne relance pas l’installation tout de suite : packfind demande `[r]éinstaller`, `[d]ésinstaller` ou `[a]nnuler`. `ctrl-d` va directement au retrait. Dans les deux cas, une confirmation (`Retirer … ? [O/n]`) est exigée avant d’exécuter la commande de `--remove` (`sudo pacman -Rns` pour pacman et l’AUR, `flatpak uninstall` pour Flatpak). `--dry-run` et `--review` sont respectés. Une sélection mixte (installés et non installés) est refusée, avec un message, pour ne pas tout mélanger. Après un retrait, la liste est rafraîchie : la marque `✓ installé` disparaît, et le sélecteur reste ouvert. Sur la fiche d’un paquet déjà installé, la ligne `Raccourci : ctrl-d désinstalle` le rappelle (pas en mode `--remove`, où Entrée retire déjà).

L’installation est en vert, le retrait en rouge. En mode officiel, l’aperçu utilise `pacman -Si` (pas de raccourci PKGBUILD). Le retrait appelle `sudo pacman -Rns` et enlève aussi les dépendances devenues inutiles.

## Options

| Option | Effet |
| --- | --- |
| `-a`, `--all` | dépôts officiels et AUR, sans menu |
| `--pacman` | dépôts officiels seulement, via pacman, sans menu |
| `--aur` | AUR seulement, via yay ou paru, sans menu |
| `--flatpak` | applications Flatpak de Flathub, sans menu (avec `--remove` : applications installées) |
| `--installed` | tous les paquets installés (pacman, AUR, Flatpak), pour les parcourir et les retirer, sans menu |
| `-r`, `--remove` | retirer des paquets explicites d’une seule source (avec `--installed` : même vue que `--installed`) |
| `-R`, `--refresh` | ignorer le cache |
| `-n`, `--dry-run` | afficher la commande, ne rien lancer |
| `--review` | ne pas passer `--noconfirm` |
| `--select a,b` | ces paquets, sans fzf |
| `-l`, `--list` | imprimer la liste |
| `--preview PAQUET` | imprimer la fiche |
| `--pkgbuild PAQUET` | imprimer le PKGBUILD AUR |
| `--no-banner` | sans bandeau ni animation au lancement |
| `--from-launcher` | depuis un lanceur d’applications : ouvrir un terminal si besoin, rester dans le sélecteur après une action, attendre Entrée en cas d’erreur |
| `--rows` | avec `--list` : colonnes alignées et ligne d’en-tête (format du sélecteur) |
| `-h`, `--help` | aide |
| `--version` | version |

## Variables

| Variable | Effet |
| --- | --- |
| `AUR_HELPER` | `yay` ou `paru`, ou le chemin de l’un des deux |
| `PACKFIND_CACHE_TTL` | durée du cache en secondes (défaut `43200`, `0` recharge à chaque fois) |
| `PACKFIND_FLATPAK_TIMEOUT` | délai en secondes de la fiche Flatpak (défaut `8`) |
| `PACKFIND_FLATPAK_SCOPE` | `user` ou `system` : force la portée d’installation Flatpak (sinon détectée) |
| `PACKFIND_NO_BANNER` | comme `--no-banner` s’il est non vide |
| `PACKFIND_LAUNCHER` | comme `--from-launcher` s’il est non vide |
| `AURFIND_NO_BANNER`, `AURFIND_CACHE_TTL`, `AURFIND_PREVIEW_FULL` | anciens noms, toujours acceptés comme alias des variables `PACKFIND_*` |
| `PACKFIND_PREVIEW_FULL` | fiche complète (sortie brute de pacman/yay/paru) s’il est non vide |
| `NO_COLOR` | pas de couleur (marque `installé`, bandeau, animation, thème fzf) |
| `COLORTERM` | `truecolor` ou `24bit` : dégradé 24 bits ; sinon repli en 256 couleurs |
| `PACKFIND_THEME` | `light` ou `dark` : force le thème du bandeau (sinon `COLORFGBG`, puis détection du fond du terminal) |

## Vérifier l’installation

```bash
packfind --version
packfind --dry-run --select yay-bin
packfind --list | head
```

`make test` lance shellcheck et des essais avec de faux assistants. `tests/docker-arch.sh` refait recherche, aperçu et PKGBUILD dans une image `archlinux` avec `yay`, `paru` et `flatpak` (la partie Flatpak a besoin du réseau pour joindre Flathub).

## Licence

MIT. Voir `LICENSE`.
