# Maintainer: les auteurs de packfind
pkgname=packfind
pkgver=1.0.0
pkgrel=1
pkgdesc='Sélecteur fzf pour chercher et installer des paquets AUR'
arch=('any')
url='https://wiki.archlinux.org/title/AUR_helpers'
license=('MIT')
depends=('bash' 'fzf' 'pacman')
optdepends=(
  'yay: assistant AUR'
  'paru: assistant AUR'
  'sudo: installation et suppression des paquets'
)
source=('packfind' 'LICENSE')
sha256sums=(
  '1509d20f4a4c015b4f617a79c7c1e7560c0c7a3de3559e501df336fe52e2d61d'
  '49c71f998a7f1f23fd0e4e73024c6e38527b3bb560d8ffabedd51825f3899dfb'
)

package() {
  install -Dm755 "$srcdir/packfind" "$pkgdir/usr/bin/packfind"
  install -Dm644 "$srcdir/LICENSE" "$pkgdir/usr/share/licenses/$pkgname/LICENSE"
}
