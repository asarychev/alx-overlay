# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit systemd

DESCRIPTION="Weekly updater for Xray geoip.dat and geosite.dat"
HOMEPAGE="https://github.com/v2fly/geoip"
SRC_URI=""
S="${WORKDIR}"

LICENSE="GPL-2"
SLOT="0"
KEYWORDS="amd64 arm64"
IUSE="systemd"

RDEPEND="
	net-misc/curl
	systemd? ( sys-apps/systemd )
	!systemd? ( virtual/cron )
"

src_install() {
	dosbin "${FILESDIR}/update-xray-geodata"

	if use systemd; then
		systemd_dounit "${FILESDIR}/xray-geodata-update.service"
		systemd_dounit "${FILESDIR}/xray-geodata-update.timer"
	else
		exeinto /etc/cron.weekly
		newexe "${FILESDIR}/xray-geodata-update.cron" xray-geodata-update
	fi
}

pkg_postinst() {
	if use systemd; then
		elog "To enable weekly geodata updates, run:"
		elog "  systemctl enable --now xray-geodata-update.timer"
		elog "To fetch the initial geoip.dat and geosite.dat now, run:"
		elog "  systemctl start xray-geodata-update.service"
	else
		elog "Weekly updates are installed in /etc/cron.weekly/xray-geodata-update."
		elog "Ensure your cron daemon is enabled (e.g., rc-update add cronie default)."
		elog "To fetch the initial geoip.dat and geosite.dat now, run:"
		elog "  /usr/sbin/update-xray-geodata"
	fi
}

