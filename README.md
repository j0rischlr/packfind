<img width="634" height="444" alt="image" src="https://github.com/user-attachments/assets/083f7bdb-1a6b-4dc0-89b7-f9875d7f0e98" />

<img width="1226" height="849" alt="image" src="https://github.com/user-attachments/assets/aa908869-0390-471f-bba6-a7cbbfe98f2e" />


# packfind

`packfind` ouvre un sélecteur [fzf](https://github.com/junegunn/fzf) sur les paquets des dépôts officiels ou de l’AUR, montre la fiche du paquet sous le curseur, et installe la sélection. Les paquets officiels passent par `pacman` ; l’AUR passe par `yay` ou `paru`. Le geste est celui d’Omarchy : `omarchy-pkg-aur-install`, `omarchy-pkg-install` et `omarchy-pkg-remove`.

Tab ajoute un paquet à la sélection. Entrée lance l’installation. Échap annule.

## Dépendances

Arch Linux ou un dérivé (EndeavourOS, CachyOS, Manjaro, …). Le noyau n’a pas d’importance.

| Outil | Rôle |
| --- | --- |
| `pacman` | base du système, liste des paquets installés, retrait |
| `fzf` 0.42 ou plus récent | sélecteur |
| `yay` ou `paru` | lecture de l’AUR et installation AUR (pas nécessaire en mode `--pacman`) |
| `sudo` | installation et retrait |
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

Le script est copié dans `~/.local/bin`. Si ce répertoire n’est pas dans le `PATH`, ajoutez dans `~/.bashrc` :

```bash
export PATH="$HOME/.local/bin:$PATH"
```

Avec make, éventuellement ailleurs :

```bash
make install
make install PREFIX=/usr/local
```

Comme paquet local, avec `base-devel` :

```bash
makepkg -si
```

Pacman installe alors `/usr/bin/packfind`. `makepkg -si` construit le paquet sur la machine ; ce n’est pas un paquet publié sur l’AUR.

## Utilisation

```bash
packfind                  # menu : paquets officiels ou AUR
packfind firefox          # le menu, puis la requête déjà saisie dans fzf
packfind --pacman         # dépôts officiels seulement (sans menu)
packfind --pacman bash
packfind --aur            # AUR seulement (sans menu)
packfind --aur firefox
packfind --all            # dépôts officiels et AUR (sans menu)
packfind --all linux
packfind --remove         # paquets explicitement installés (pacman -Qqe)
packfind --remove --pacman
packfind --remove --aur
packfind --remove vim
```

Dans un terminal, sans `--pacman`, `--aur` ni `--all`, le lancement affiche d’abord le bandeau pixel `PACKFIND`, puis un menu fzf :

```
packfind · choisir la source
↑↓ choisir · Entrée valide · Échap quitte

Paquets officiels (pacman)
AUR (yay/paru)

source >
```

Échap quitte sans rien installer. Si `yay` et `paru` sont absents, la ligne AUR le signale ; la choisir affiche alors une indication d’installation. Une requête initiale (`packfind firefox`) reste transmise au sélecteur après le menu.

Le menu est omis avec `--pacman`, `--aur`, `--all`, `--select`, `--list`, `--preview`, `--pkgbuild`, ou quand la sortie n’est pas un terminal. Dans ces cas, sans option de source, le comportement reste celui de l’AUR (comme avant).

Après le choix (ou le drapeau), une petite animation (points braille) le temps de télécharger la liste : « Chargement de la liste des paquets… ». L’animation disparaît dès que le sélecteur s’ouvre. Si le cache est encore valable, elle est omise (ou à peine perceptible). Le bandeau et l’animation vont sur la sortie d’erreur, pour laisser la sortie standard propre. Ils sont aussi désactivés quand la sortie n’est pas un terminal (tuyaux, `--list`, `--select`, les tests), avec `--no-banner`, ou si `PACKFIND_NO_BANNER` est défini. `NO_COLOR` garde le bandeau, sans couleur (voir « Habillage »).

La première ouverture télécharge la liste (via `pacman -Sl` pour les dépôts officiels, via l’assistant pour l’AUR). Chaque source a son propre cache, gardé 12 heures dans `~/.cache/packfind` (ou `$XDG_CACHE_HOME/packfind`) : `list-pacman.txt`, `list-aur-yay.txt`, etc.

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

Par défaut, la commande reçoit `--noconfirm`, comme `omarchy-pkg-aur-install`. En mode officiel, l’installation est `sudo pacman -S`. En mode AUR, les paquets sont préfixés `aur/` pour ne pas les confondre avec un paquet des dépôts, et l’assistant (`yay` ou `paru`) s’en charge. Le retrait utilise `sudo pacman -Rns`, éventuellement limité aux paquets natifs (`--pacman`) ou étrangers (`--aur`). `--review` laisse l’assistant ou pacman demander confirmation :

```bash
packfind --review
```

Un `sudo` est demandé une fois, puis son horodatage est prolongé le temps d’une compilation.

## Habillage

L’interface suit l’écran de fin d’installation d’Omarchy, avec la palette Tokyo Night :

- un grand bandeau `PACKFIND` en pixels (blocs pleins `█`, demi-blocs `▀` `▄` pour les gouttes violettes du bas), centré dans le terminal, avec un dégradé vertical lavande (`#c5c9f5`) → bleu ciel (`#7dcfff`) → indigo (`#7aa2f7`) ;
- une ligne d’état centrée en bleu clair, puis l’animation de chargement, centrée elle aussi ;
- le menu de source : l’entrée choisie est surlignée comme un bouton vert (`#9ece6a`, texte sombre) ;
- un thème fzf assorti : texte et correspondances en bleu clair, curseur vert, marques violettes, bordures indigo, invite lavande (le retrait reste en rouge `#f7768e`).

Le bandeau s’adapte au terminal : 76 colonnes ou plus pour le grand format, 38 colonnes ou plus pour une version en demi-blocs, sinon un simple titre. Couleur 24 bits si `COLORTERM` vaut `truecolor` ou `24bit`, sinon 256 couleurs, sinon 16 couleurs. Avec `NO_COLOR`, le bandeau reste en blocs sans couleur et fzf passe en `--no-color`. Le fond du terminal n’est pas modifié ; pour retrouver le fond marine `#1a1b26` de la photo, utilisez un thème de terminal Tokyo Night.

## Raccourcis

| Touche | Action |
| --- | --- |
| Tab | ajouter ou retirer de la sélection |
| Maj-Tab | retirer de la sélection |
| Entrée | installer ou retirer |
| Échap | annuler |
| `?` ou alt-p | masquer ou afficher l’aperçu |
| alt-j / alt-k | défiler l’aperçu |
| alt-d / alt-u | demi-page dans l’aperçu |
| alt-b | PKGBUILD AUR (installation seulement) |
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
 L’installation est en vert, le retrait en rouge. En mode officiel, l’aperçu utilise `pacman -Si` (pas de raccourci PKGBUILD). Le retrait appelle `sudo pacman -Rns` et enlève aussi les dépendances devenues inutiles.

## Options

| Option | Effet |
| --- | --- |
| `-a`, `--all` | dépôts officiels et AUR, sans menu |
| `--pacman` | dépôts officiels seulement, via pacman, sans menu |
| `--aur` | AUR seulement, via yay ou paru, sans menu |
| `-r`, `--remove` | retirer des paquets explicites |
| `-R`, `--refresh` | ignorer le cache |
| `-n`, `--dry-run` | afficher la commande, ne rien lancer |
| `--review` | ne pas passer `--noconfirm` |
| `--select a,b` | ces paquets, sans fzf |
| `-l`, `--list` | imprimer la liste |
| `--preview PAQUET` | imprimer la fiche |
| `--pkgbuild PAQUET` | imprimer le PKGBUILD AUR |
| `--no-banner` | sans bandeau ni animation au lancement |
| `-h`, `--help` | aide |
| `--version` | version |

## Variables

| Variable | Effet |
| --- | --- |
| `AUR_HELPER` | `yay` ou `paru`, ou le chemin de l’un des deux |
| `PACKFIND_CACHE_TTL` | durée du cache en secondes (défaut `43200`, `0` recharge à chaque fois) |
| `PACKFIND_NO_BANNER` | comme `--no-banner` s’il est non vide |
| `AURFIND_NO_BANNER`, `AURFIND_CACHE_TTL`, `AURFIND_PREVIEW_FULL` | anciens noms, toujours acceptés comme alias des variables `PACKFIND_*` |
| `PACKFIND_PREVIEW_FULL` | fiche complète (sortie brute de pacman/yay/paru) s’il est non vide |
| `NO_COLOR` | pas de couleur (marque `installé`, bandeau, animation, thème fzf) |
| `COLORTERM` | `truecolor` ou `24bit` : dégradé 24 bits ; sinon repli en 256 couleurs |

## Vérifier l’installation

```bash
packfind --version
packfind --dry-run --select yay-bin
packfind --list | head
```

`make test` lance shellcheck et des essais avec de faux assistants. `tests/docker-arch.sh` refait recherche, aperçu et PKGBUILD dans une image `archlinux` avec `yay` et `paru`.

## Licence

MIT. Voir `LICENSE`.
