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
source=('packfind' 'packfind.desktop' 'packfind.svg' 'LICENSE')
sha256sums=(
  '8624a8803380e5e0ecb8aa97942fea54b70bb49cd37295682365d6840c38696c'
  '59f3e57210b68cd12989447270691dfa695a4d4a21963b95a1c91dff7624012b'
  '6da24a329e8045e02e1ddc1a34ce3ecda60783671bd6b43fe33cda700ec5912a'
  '0dc7840c150128060382c395d52ea3e207ccbfc65188adc49d4384f49f50192b'
)

package() {
  install -Dm755 "$srcdir/packfind" "$pkgdir/usr/bin/packfind"
  install -Dm644 "$srcdir/packfind.desktop" "$pkgdir/usr/share/applications/packfind.desktop"
  install -Dm644 "$srcdir/packfind.svg" "$pkgdir/usr/share/icons/hicolor/scalable/apps/packfind.svg"
  install -Dm644 "$srcdir/LICENSE" "$pkgdir/usr/share/licenses/$pkgname/LICENSE"
}
