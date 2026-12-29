#!/bin/sh
#### "***********************************************"
#### "* OSCam + SuperCam Universal Enigma2 Installer  *"
#### "* Layout based on MOHAMED_OS / Levi45 script    *"
#### "***********************************************"
FIN="<--------------------------------------------->"

BIN_FILES="oscam"
BIN="oscam"
TMPDIR="/tmp/SuperCam"
CONFIGPATH="/etc/tuxbox/config"

echo "${FIN}"
echo ":Checking your device processor ..."

UNAME_M="$(uname -m 2>/dev/null || echo unknown)"
case "${UNAME_M}" in
    armv7l|armv8l)
        echo ":Your device is ARM (${UNAME_M}) — installing ARM Cortex-A7 HF binary..."
        ARCH="arm"
        ;;
    aarch64|arm64)
        echo ":Your device is AArch64 (${UNAME_M}) — installing ARM64 binary..."
        ARCH="aarch64"
        ;;
    mips*|7401c0)
        echo ":Your device is MIPS (${UNAME_M}) — installing pure MIPS32r1 (BMIPS5000 V1.1 compatible) binary..."
        ARCH="mips"
        ;;
    *)
        echo "ERROR: Unsupported CPU architecture: ${UNAME_M}"
        echo "Supported: armv7l, armv8l, aarch64, mips/mipsel/7401c0 (BMIPS5000 mips32r1+)"
        rm -rf "${TMPDIR}" >/dev/null 2>&1
        exit 1
        ;;
esac

# Single built-in-crypto + static cardlib binary per architecture (no OpenSSL version mismatch)
SRC_BIN="${TMPDIR}/OSCAM/${BIN}-${ARCH}"
if [ ! -f "${SRC_BIN}" ]; then
    echo "ERROR: Missing binary for architecture '${ARCH}': ${SRC_BIN}"
    rm -rf "${TMPDIR}" >/dev/null 2>&1
    exit 1
fi

mv -f "${SRC_BIN}" "${TMPDIR}/${BIN}" || exit 1
chmod 755 "${TMPDIR}/${BIN}" || exit 1

install_bin() {
    target_dir="$1"
    if [ ! -d "${target_dir}" ]; then
        mkdir -p "${target_dir}" || return 1
    fi
    cp -f "${TMPDIR}/${BIN}" "${target_dir}/${BIN}" || return 1
    chmod 755 "${target_dir}/${BIN}" || return 1
    return 0
}

DREAMBOX_IMAGE=0
if [ -r /usr/lib/enigma2/python/Plugins/Extensions/Manager ]; then
    echo "Levi45 Manager"
    cp -rf "${TMPDIR}/Levi45Manager/"* / >/dev/null 2>&1
    install_bin /usr/bin || exit 1
elif [ -r /usr/lib/enigma2/python/Plugins/Extensions/Levi45MultiCamManager ]; then
    echo "Levi45 MultiCamManager"
    cp -rf "${TMPDIR}/Levi45Manager/"* / >/dev/null 2>&1
    install_bin /usr/bin || exit 1
elif [ -r /usr/lib/enigma2/python/Plugins/Extensions/tvManager ]; then
    echo "TV Manager"
    cp -rf "${TMPDIR}/Manager/"* / >/dev/null 2>&1
    install_bin /usr/bin || exit 1
elif [ -r /usr/lib/enigma2/python/Plugins/Extensions/nssManager ]; then
    echo "NSS Manager"
    cp -rf "${TMPDIR}/Manager/"* / >/dev/null 2>&1
    install_bin /usr/bin || exit 1
elif grep -qs -i "OpenNFR" /etc/image-version; then
    echo "OpenNFR image"
    cp -rf "${TMPDIR}/openpli/"* / >/dev/null 2>&1
    install_bin /usr/bin || exit 1
elif [ -r /usr/lib/enigma2/python/Blackhole ]; then
    echo "Blackhole image"
    cp -rf "${TMPDIR}/BH/"* / >/dev/null 2>&1
    install_bin /usr/bin || exit 1
elif [ -f /usr/lib/enigma2/python/Screens/BpBlue.pyc ]; then
    echo "OpenBlackhole image"
    cp -rf "${TMPDIR}/BH/"* / >/dev/null 2>&1
    install_bin /usr/bin || exit 1
elif [ -f /usr/share/enigma2/defaults/VuPlus/vti.info ]; then
    echo "VTI image"
    cp -rf "${TMPDIR}/VTI/"* / >/dev/null 2>&1
    install_bin /usr/bin || exit 1
elif grep -qs -i "OpenSPA" /etc/image-version; then
    echo "OpenSPA image"
    cp -rf "${TMPDIR}/openspa/"* / >/dev/null 2>&1
    install_bin /usr/bin || exit 1
elif grep -qs -i "openATV" /etc/image-version; then
    echo "openATV image"
    cp -rf "${TMPDIR}/openpli/"* / >/dev/null 2>&1
    install_bin /usr/bin || exit 1
elif [ -r /usr/lib/enigma2/python/OPENDROID ]; then
    echo "OpenDroid image"
    cp -rf "${TMPDIR}/openpli/"* / >/dev/null 2>&1
    install_bin /usr/bin || exit 1
elif [ -r /usr/lib/enigma2/python/EGAMI ]; then
    echo "Egami image"
    [ -d /var/bin ] || ln -sfn /usr/bin /var/bin
    cp -rf "${TMPDIR}/egami/"* / >/dev/null 2>&1
    install_bin /usr/bin || exit 1
elif [ -r /usr/lib/enigma2/python/Plugins/Satdreamgr ]; then
    echo "SatdreamGr image"
    cp -rf "${TMPDIR}/openpli/"* / >/dev/null 2>&1
    install_bin /usr/bin || exit 1
elif [ -r /usr/lib/enigma2/python/Plugins/Extensions/PowerboardCenter ]; then
    echo "PBnigma-VIX image"
    cp -rf "${TMPDIR}/Pure2/"* / >/dev/null 2>&1
    install_bin /usr/bin/cam || exit 1
elif grep -qs -i "PURE2" /etc/image-version; then
    echo "PURE2 image"
    cp -rf "${TMPDIR}/Pure2/"* / >/dev/null 2>&1
    install_bin /usr/bin/cam || exit 1
elif grep -qs -i "openpli" /etc/issue; then
    echo "OpenPLI image"
    cp -rf "${TMPDIR}/openpli/"* / >/dev/null 2>&1
    install_bin /usr/bin || exit 1
elif grep -qs -i "hdsatelit" /etc/issue; then
    echo "HDsatelit image"
    cp -rf "${TMPDIR}/hdsatelit/"* / >/dev/null 2>&1
    install_bin /usr/softcams || exit 1
elif grep -qs -i "openvision" /etc/issue; then
    echo "OpenVision image"
    cp -rf "${TMPDIR}/openpli/"* / >/dev/null 2>&1
    install_bin /usr/bin || exit 1
elif grep -qs -i "cobralibero" /etc/issue; then
    echo "CobraLibero image"
    cp -rf "${TMPDIR}/openpli/"* / >/dev/null 2>&1
    install_bin /usr/bin || exit 1
elif [ -r /usr/lib/enigma2/python/Plugins/Extensions/PKT ]; then
    echo "PKT image"
    install_bin /var/emu || exit 1
elif [ -r /usr/lib/enigma2/python/Plugins/SystemPlugins/ViX ]; then
    echo "OpenVIX image"
    cp -rf "${TMPDIR}/openpli/"* / >/dev/null 2>&1
    install_bin /usr/softcams || exit 1
elif grep -qs -i "OpenViX" /etc/image-version; then
    echo "OpenVIX image"
    cp -rf "${TMPDIR}/openpli/"* / >/dev/null 2>&1
    install_bin /usr/softcams || exit 1
elif [ -r /usr/lib/enigma2/python/Plugins/Extensions/HDF-Toolbox ]; then
    echo "OpenHDF image"
    cp -rf "${TMPDIR}/openpli/"* / >/dev/null 2>&1
    install_bin /usr/bin || exit 1
elif [ -r /usr/lib/enigma2/python/Plugins/Extensions/LDteam ]; then
    echo "OpenLD image"
    cp -rf "${TMPDIR}/BH/"* / >/dev/null 2>&1
    install_bin /usr/bin || exit 1
elif [ -r /usr/lib/enigma2/python/Plugins/Extensions/ExtraAddonss ]; then
    echo "OpenESI image"
    cp -rf "${TMPDIR}/OpenPlus/"* / >/dev/null 2>&1
    install_bin /usr/bin || exit 1
elif grep -qs -i "teamBlue" /etc/image-version; then
    echo "TeamBlue image"
    cp -rf "${TMPDIR}/openpli/"* / >/dev/null 2>&1
    install_bin /usr/bin || exit 1
elif [ -r /usr/lib/enigma2/python/Plugins/Extensions/NssPanel ]; then
    echo "NonSoloSat image"
    cp -rf "${TMPDIR}/Pure2/"* / >/dev/null 2>&1
    install_bin /usr/bin/cam || exit 1
elif grep -qs -i "OpenEight" /etc/image-version; then
    echo "OpenEight image"
    cp -rf "${TMPDIR}/openpli/"* / >/dev/null 2>&1
    install_bin /usr/bin || exit 1
elif grep -qs -i "openMips" /etc/image-version; then
    echo "OpenMips image"
    cp -rf "${TMPDIR}/Pure2/"* / >/dev/null 2>&1
    install_bin /usr/bin/cam || exit 1
elif grep -qs -i "OpenPlus" /etc/image-version; then
    echo "OpenPlus image"
    cp -rf "${TMPDIR}/OpenPlus/"* / >/dev/null 2>&1
    install_bin /usr/bin || exit 1
elif grep -qs -i "titannit" /etc/image-version; then
    echo "OpenAFF-Titan image"
    cp -rf "${TMPDIR}/OpenPlus/"* / >/dev/null 2>&1
    install_bin /usr/bin || exit 1
elif [ -r /usr/lib/enigma2/python/Plugins/TSimage ]; then
    echo "OpenTS/Ts image"
    cp -rf "${TMPDIR}/Pure2/"* / >/dev/null 2>&1
    install_bin /usr/bin/cam || exit 1
elif grep -qs -i "Merlin" /etc/image-version; then
    echo "Merlin4 OE2.5 image"
    DREAMBOX_IMAGE=1
    cp -rf "${TMPDIR}/Merlin4/"* / >/dev/null 2>&1
    install_bin /usr/bin/cam || exit 1
elif grep -qs -i "merlinfeed.boxpirates.to" /etc/apt/sources.list; then
    echo "Merlin4 OE2.5 image"
    DREAMBOX_IMAGE=1
    cp -rf "${TMPDIR}/Merlin4/"* / >/dev/null 2>&1
    install_bin /usr/bin/cam || exit 1
elif [ -r /usr/lib/enigma2/python/Plugins/Extensions/AddOnManager ]; then
    echo "Merlin3 image"
    DREAMBOX_IMAGE=1
    cp -rf "${TMPDIR}/Merlin3/"* / >/dev/null 2>&1
    install_bin /usr/bin/cam || exit 1
elif [ -r /usr/lib/enigma2/python/Plugins/Extensions/Blue_Panel ]; then
    echo "Demonisat image"
    cp -rf "${TMPDIR}/demonisat/"* / >/dev/null 2>&1
    install_bin /usr/bin || exit 1
elif [ -r /usr/lib/enigma2/python/Plugins/DreamElite/ElitePanel ]; then
    echo "Dream-Elite OE2.5/2.6 image"
    DREAMBOX_IMAGE=1
    [ -d /var/bin ] || ln -sfn /usr/bin /var/bin
    cp -rf "${TMPDIR}/dreamelite7/"* / >/dev/null 2>&1
    cp -rf "${TMPDIR}/dreamelite2/"* / >/dev/null 2>&1
    install_bin /usr/bin || exit 1
elif grep -qs -i "deb http://feed.dream-elite.net" /etc/apt/sources.list.d/all-feed.list; then
    echo "Dream-Elite OE2.5 image"
    DREAMBOX_IMAGE=1
    [ -d /var/bin ] || ln -sfn /usr/bin /var/bin
    cp -rf "${TMPDIR}/dreamelite2/"* / >/dev/null 2>&1
    install_bin /usr/bin || exit 1
    touch /etc/DExtra
elif [ -r /usr/lib/enigma2/python/DE ]; then
    echo "Dream-Elite image"
    DREAMBOX_IMAGE=1
    [ -d /var/bin ] || ln -sfn /usr/bin /var/bin
    cp -rf "${TMPDIR}/dreamelite/"* / >/dev/null 2>&1
    install_bin /usr/bin || exit 1
elif [ -e /etc/apt/sources.list.d/gp4-unstable-all-feed.list ]; then
    echo "GP4 image"
    DREAMBOX_IMAGE=1
    cp -rf "${TMPDIR}/GP4/"* / >/dev/null 2>&1
    install_bin /usr/bin || exit 1
elif [ -e /usr/lib/enigma2/python/Plugins/Bp/geminimain ]; then
    echo "GP3 image"
    DREAMBOX_IMAGE=1
    cp -rf "${TMPDIR}/GP3/"* / >/dev/null 2>&1
    install_bin /usr/bin || exit 1
elif grep -qs -i "OoZooN" /etc/image-version; then
    echo "OoZooN image"
    DREAMBOX_IMAGE=1
    cp -rf "${TMPDIR}/oozoon/"* / >/dev/null 2>&1
    install_bin /usr/bin/camd || exit 1
elif grep -qs -i "newnigma2" /etc/image-version; then
    echo "newnigma2 image"
    DREAMBOX_IMAGE=1
    cp -rf "${TMPDIR}/newnigma2/"* / >/dev/null 2>&1
    install_bin /usr/bin || exit 1
elif grep -qs -i "Peter" /etc/issue.net; then
    echo "PeterPan image"
    cp -rf "${TMPDIR}/PeterPan/"* / >/dev/null 2>&1
    install_bin /usr/bin || exit 1
elif grep -qs -i "Power-Sat" /etc/issue.net; then
    echo "PowerSat image"
    cp -rf "${TMPDIR}/PowerSat/"* / >/dev/null 2>&1
    install_bin /usr/bin || exit 1
elif [ -r /usr/lib/enigma2/python/Plugins/SystemPlugins/DemonisatManager ]; then
    echo "DDD-Demoni image"
    cp -rf "${TMPDIR}/dddemon/"* / >/dev/null 2>&1
    install_bin /usr/bin || exit 1
elif [ -r /usr/lib/enigma2/python/Plugins/Domica ]; then
    echo "Domica image"
    cp -rf "${TMPDIR}/domica/"* / >/dev/null 2>&1
    install_bin /usr/bin || exit 1
elif grep -qs -i "openfix" /etc/issue; then
    echo "OpenFIX image"
    cp -rf "${TMPDIR}/openpli/"* / >/dev/null 2>&1
    install_bin /usr/bin || exit 1
elif grep -qs -i "opentr" /etc/issue; then
    echo "OpenTR image"
    cp -rf "${TMPDIR}/openpli/"* / >/dev/null 2>&1
    install_bin /usr/bin || exit 1
elif grep -qs -i "SatLodge" /etc/issue.net; then
    echo "SatLodge image"
    cp -rf "${TMPDIR}/SatLodge/"* / >/dev/null 2>&1
    install_bin /usr/bin || exit 1
elif grep -qs -i "areadeltasat" /etc/issue.net; then
    echo "AreadeLtasat image"
    cp -rf "${TMPDIR}/openpli/"* / >/dev/null 2>&1
    install_bin /usr/bin || exit 1
else
    echo "WARNING: Unrecognized Enigma2 image — installing fallback OpenPLI camscript and /usr/bin/oscam"
    cp -rf "${TMPDIR}/openpli/"* / >/dev/null 2>&1
    install_bin /usr/bin || exit 1
fi

#### Checking Config Files ####
mkdir -p "${CONFIGPATH}" >/dev/null 2>&1 || true

echo "${FIN}"
echo ":Installing fresh OSCam + SuperCam config files (only if missing)..."
for file in ${BIN_FILES}.conf ${BIN_FILES}.dvbapi ${BIN_FILES}.provid ${BIN_FILES}.server ${BIN_FILES}.services ${BIN_FILES}.user CCcam.cfg AutoRoll.Key constant.cw oscam.fs oscam.srvid2 SoftCam.Key; do
    if [ -f "${TMPDIR}${CONFIGPATH}/${file}" ]; then
        if [ ! -f "${CONFIGPATH}/${file}" ]; then
            cp -f "${TMPDIR}${CONFIGPATH}/${file}" "${CONFIGPATH}/${file}" >/dev/null 2>&1
            if [ "${file}" = "${BIN_FILES}.conf" ] && [ -f "${CONFIGPATH}/${file}" ]; then
                PMT_MODE=6
                RECEIVER_BRAND="$(tr '[:upper:]' '[:lower:]' < /proc/stb/info/brand 2>/dev/null || true)"
                RECEIVER_MODEL="$(tr '[:upper:]' '[:lower:]' < /proc/stb/info/model 2>/dev/null || true)"
                RECEIVER_TYPE="$(tr '[:upper:]' '[:lower:]' < /proc/stb/info/type 2>/dev/null || true)"
                RECEIVER_BOXTYPE="$(tr '[:upper:]' '[:lower:]' < /proc/stb/info/boxtype 2>/dev/null || true)"
                case "${RECEIVER_BOXTYPE} ${RECEIVER_MODEL} ${RECEIVER_TYPE} ${RECEIVER_BRAND}" in
                    *sf8008*|*octagon*)
                        PMT_MODE=6
                        ;;
                    *)
                        if [ "${DREAMBOX_IMAGE}" = 1 ]; then
                            PMT_MODE=0
                        else
                            case "${RECEIVER_BRAND}" in
                                *dreambox*|*dreammultimedia*|*dream*property*)
                                    PMT_MODE=0
                                    ;;
                                *)
                                    case "${RECEIVER_MODEL}" in
                                        dreambox|dm[0-9]*|dreamone|dreamtwo|one|two)
                                            PMT_MODE=0
                                            ;;
                                    esac
                                    ;;
                            esac
                        fi
                        ;;
                esac
                if grep -Eq '^[[:space:]]*pmt_mode[[:space:]]*=' "${CONFIGPATH}/${file}"; then
                    sed -i "s/^[[:space:]]*pmt_mode[[:space:]]*=.*/pmt_mode                      = ${PMT_MODE}/" "${CONFIGPATH}/${file}"
                    echo "  Receiver PMT mode: ${PMT_MODE}"
                fi
            fi
            echo "  Installed: ${file}"
        else
            echo "  Skipped (already exists): ${file}"
        fi
    fi
done
echo "${FIN}"

######### OpenPLI softcam boot registration #########
if [ -f /etc/init.d/softcam.None ] && command -v update-rc.d >/dev/null 2>&1; then
    if [ -n "${D}" ]; then
        set -- -r "${D}"
    else
        set --
    fi
    if ! update-rc.d "$@" softcam defaults 50; then
        echo "WARNING: softcam boot registration failed; select OSCam_SuperCam in your softcam manager."
    fi
fi

exit 0
