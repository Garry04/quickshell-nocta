# Quickshell with the patches in this repo, on the newest upstream commit.
# _commit and pkgrel are bumped by update.sh (GitHub Actions, daily).
# Quickshell links Qt's private API: rebuild after every Qt update.
_commit='9b0f339b19057f4731bf3b48293307d7ef241671'
# Useful links:
# https://git.outfoxxed.me/quickshell/quickshell/commits/branch/master
# https://aur.archlinux.org/packages/quickshell-git

groups=(illogical-impulse)
_prefix='illogical-impulse'
_pkgname=quickshell
pkgname="$_prefix-$_pkgname-git"
pkgver=0.1.0.r1
pkgrel=14
pkgdesc="$_pkgname-git pinned commit and extra deps for $_prefix"
arch=(x86_64 aarch64)
url='https://git.outfoxxed.me/quickshell/quickshell'
options=(!strip)
license=('LGPL-3.0-only')
depends=(
  'cpptrace'
  'jemalloc'
  'mesa'
  'qt6-declarative'
  'qt6-base'
  'qt6-svg'
  'libdrm'
  'libpipewire'
  'libxcb'
  'wayland'
  # NOTE: Below are custom dependencies of illogical-impulse
  qt6-5compat 
  qt6-avif-image-plugin
  qt6-imageformats
  qt6-multimedia
  qt6-positioning
  qt6-quicktimeline
  qt6-sensors
  qt6-svg
  qt6-tools
  qt6-translations
  qt6-virtualkeyboard
  qt6-wayland
  kirigami
  kdialog
  syntax-highlighting
)
makedepends=(
  'cli11'
  'cmake'
  'git'
  'ninja'
  'qt6-shadertools'
  'spirv-tools'
  'vulkan-headers'
  'wayland'
  'wayland-protocols'
)
provides=("$_pkgname" "$_pkgname-git")
conflicts=("$_pkgname" "$_pkgname-git")

_pkgsrc="$_pkgname"
_patches=(monitorcrash.patch partialredraw.patch diskcache.patch rewatch.patch watchjs.patch notifimage.patch hyprsocket.patch hyprreconnect.patch hyprtitles.patch pwteardown.patch pwerrors.patch pwdefault.patch btremove.patch trayowner.patch trayrace.patch idletimeout.patch notifids.patch hyprghosts.patch)
source=("$_pkgsrc::git+https://github.com/quickshell-mirror/quickshell.git#commit=$_commit"
  quickshell-check.hook
  "${_patches[@]}")
sha256sums=('SKIP'
  '8543e21aeaaa5441b73a679160e7601a957f16c433e8d6bd9257e80bd0e94083'
  "${_patches[@]/*/SKIP}")

prepare() {
  cd "$_pkgname"
  local p
  for p in "${_patches[@]}"; do patch -Np1 -i "$srcdir/$p"; done
}

build() {
  cd "$_pkgname"
  cmake -GNinja -B build \
    -DCMAKE_BUILD_TYPE="RelWithDebInfo" \
    -DCMAKE_INSTALL_PREFIX=/usr \
    -DDISTRIBUTOR="Garry04/quickshell-nocta" \
    -DCRASHREPORT_URL="https://github.com/Garry04/quickshell-nocta/issues" \
    -DDISTRIBUTOR_DEBUGINFO_AVAILABLE=NO \
    -DINSTALL_QML_PREFIX=lib/qt6/qml

  cmake --build build
}

package() {
  install -Dm644 "quickshell-check.hook" -t "$pkgdir/usr/share/libalpm/hooks"
  cd "$_pkgname"
  DESTDIR="$pkgdir" cmake --install build
  install -Dm644 "LICENSE" -t "$pkgdir/usr/share/licenses/$_pkgname"
}
