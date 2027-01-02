# Copyright 2027 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit systemd

DESCRIPTION="Self-hosted JMAP webmail client for Stalwart Mail Server (full edition)"
HOMEPAGE="https://bulwarkmail.org https://github.com/bulwarkmail/webmail"
SRC_URI="
	amd64? ( https://github.com/bulwarkmail/webmail/releases/download/${PV}/bulwark-standalone-${PV}-linux-amd64.tar.gz )
	arm64? ( https://github.com/bulwarkmail/webmail/releases/download/${PV}/bulwark-standalone-${PV}-linux-arm64.tar.gz )
"

S="${WORKDIR}/bulwark-standalone"
LICENSE="AGPL-3"
SLOT="0"
KEYWORDS="~amd64 ~arm64"
IUSE="systemd"
RESTRICT="mirror strip"

DEPEND="
	acct-group/bulwark
	acct-user/bulwark
"

RDEPEND="
	${DEPEND}
	>=net-libs/nodejs-20
	systemd? ( sys-apps/systemd )
"

QA_PREBUILT="/opt/bulwark/*"

src_install() {
	local dest="/opt/bulwark"

	insinto "${dest}"
	doins -r .

	if ! use elibc_musl; then
		rm -rf "${ED}${dest}/node_modules/@img/"*linuxmusl* || die
	fi

	# Ensure state and config directories exist
	keepdir /var/lib/bulwark
	fowners bulwark:bulwark /var/lib/bulwark
	fperms 0750 /var/lib/bulwark
	dosym /var/lib/bulwark /opt/bulwark/data

	insinto /etc/bulwark
	newins "${FILESDIR}/bulwark.env" bulwark.env
	fowners root:bulwark /etc/bulwark/bulwark.env
	fperms 0640 /etc/bulwark/bulwark.env

	if use systemd; then
		systemd_dounit "${FILESDIR}/bulwark.service"
	else
		newinitd "${FILESDIR}/bulwark.initd" bulwark
	fi
}

pkg_postinst() {
	elog "Bulwark Webmail has been installed to /opt/bulwark."
	elog "Configure /etc/bulwark/bulwark.env or start the service and check"
	elog "the logs for the one-time setup wizard URL."
	elog ""
	elog "By default it listens on 127.0.0.1:3000 and expects a TLS-terminating"
	elog "reverse proxy (e.g., NGINX) in front of it."
}

