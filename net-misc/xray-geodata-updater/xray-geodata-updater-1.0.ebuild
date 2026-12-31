# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit systemd

DESCRIPTION="Weekly systemd timer to update Xray geoip.dat and geosite.dat"
HOMEPAGE="https://github.com/v2fly/geoip"
SRC_URI=""
S="${WORKDIR}"

LICENSE="GPL-2"
SLOT="0"
KEYWORDS="~amd64 ~arm64"

RDEPEND="
	net-misc/curl
	sys-apps/systemd
"

src_install() {
	dosbin "${FILESDIR}/update-xray-geodata"
	systemd_dounit "${FILESDIR}/xray-geodata-update.service"
	systemd_dounit "${FILESDIR}/xray-geodata-update.timer"
}

pkg_postinst() {
	elog "To enable weekly geodata updates, run:"
	elog "  systemctl enable --now xray-geodata-update.timer"
	elog "To fetch the initial geoip.dat and geosite.dat now, run:"
	elog "  systemctl start xray-geodata-update.service"
}

