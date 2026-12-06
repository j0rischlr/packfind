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
)
source=('packfind' 'LICENSE')
sha256sums=(
  '484b6828aec6b45af7c8b5661529021757dc84b321e0d079180d851da4960c62'
  '0dc7840c150128060382c395d52ea3e207ccbfc65188adc49d4384f49f50192b'
)

package() {
  install -Dm755 "$srcdir/packfind" "$pkgdir/usr/bin/packfind"
  install -Dm644 "$srcdir/LICENSE" "$pkgdir/usr/share/licenses/$pkgname/LICENSE"
}
