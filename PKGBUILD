# Maintainer: les auteurs de packfind
pkgname=packfind
pkgver=1.0.0
pkgrel=1
pkgdesc='Sélecteur fzf pour chercher et installer des paquets pacman, AUR et Flatpak'
arch=('any')
url='https://wiki.archlinux.org/title/AUR_helpers'
license=('MIT')
depends=('bash' 'fzf' 'pacman')
optdepends=(
  'yay: assistant AUR'
  'paru: assistant AUR'
  'flatpak: applications Flatpak de Flathub (--flatpak)'
  'sudo: installation et suppression des paquets'
  'xdg-terminal-exec: ouvrir packfind dans un terminal depuis le lanceur'
)
source=('packfind' 'packfind.desktop' 'LICENSE')
sha256sums=(
  '8624a8803380e5e0ecb8aa97942fea54b70bb49cd37295682365d6840c38696c'
  'c3618f416c101f49956491be88a952df562a2ec7bb25e1e306c6612b4254d162'
  '0dc7840c150128060382c395d52ea3e207ccbfc65188adc49d4384f49f50192b'
)

package() {
  install -Dm755 "$srcdir/packfind" "$pkgdir/usr/bin/packfind"
  install -Dm644 "$srcdir/packfind.desktop" "$pkgdir/usr/share/applications/packfind.desktop"
  install -Dm644 "$srcdir/LICENSE" "$pkgdir/usr/share/licenses/$pkgname/LICENSE"
}
