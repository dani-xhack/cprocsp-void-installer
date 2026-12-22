#!/usr/bin/env bash
set -euo pipefail

USER_NAME="${SUDO_USER:-$USER}"
USER_HOME="$(getent passwd "$USER_NAME" | cut -d: -f6)"
URL="${CPRO_URL:-${1:-}}"
ARCHIVE="$USER_HOME/Downloads/linux-amd64_deb.tgz"
TMP_DIR="$(mktemp -d /tmp/cpro_deb.XXXXXX)"

cleanup() {
    rm -rf "$TMP_DIR"
}
trap cleanup EXIT

if [[ $EUID -ne 0 ]]; then
    echo "Запустите скрипт через sudo: sudo $0 [прямая_ссылка_на_linux-amd64_deb.tgz]"
    exit 1
fi

echo "[1/6] Установка зависимостей и запуск pcscd..."
xbps-install -Sy pcsclite opensc pcsc-ccid binutils python3 wget tar gzip
ln -sf /etc/sv/pcscd /var/service/
sv restart pcscd || true
sleep 2

echo "[2/6] Получение архива linux-amd64_deb.tgz..."
mkdir -p "$USER_HOME/Downloads"
if [[ -n "$URL" ]]; then
    if [[ -f "$URL" ]]; then
        ARCHIVE="$URL"
    else
        wget -c --show-progress --user-agent="Mozilla/5.0" -O "$ARCHIVE" "$URL"
        chown "$USER_NAME:$USER_NAME" "$ARCHIVE"
    fi
elif [[ ! -s "$ARCHIVE" ]]; then
    FOUND="$(find "$USER_HOME/Downloads" "$USER_HOME/Загрузки" -maxdepth 1 -name '*amd64*.tgz' 2>/dev/null | head -n 1 || true)"
    if [[ -n "$FOUND" ]]; then
        ARCHIVE="$FOUND"
    else
        read -r -p "Вставьте прямую ссылку на linux-amd64_deb.tgz (КриптоПро CSP 5.0 R3): " URL
        [[ -n "$URL" ]] || { echo "Ошибка: ссылка не указана."; exit 1; }
        wget -c --show-progress --user-agent="Mozilla/5.0" -O "$ARCHIVE" "$URL"
        chown "$USER_NAME:$USER_NAME" "$ARCHIVE"
    fi
fi

if ! tar -tzf "$ARCHIVE" >/dev/null 2>&1; then
    echo "Ошибка: $ARCHIVE не является валидным .tgz (возможно, ссылка требует авторизации и вернула HTML)."
    rm -f "$ARCHIVE"
    exit 1
fi

echo "[3/6] Распаковка $ARCHIVE..."
tar -xzf "$ARCHIVE" -C "$TMP_DIR"

echo "[4/6] Установка deb-пакетов КриптоПро CSP 5.0 R3 и CAdES Browser plug-in..."
python3 - "$TMP_DIR" << 'EOF'
import glob, os, subprocess, sys, tempfile

matches = glob.glob(os.path.join(sys.argv[1], "**", "lsb-cprocsp-base_*.deb"), recursive=True)
assert matches, "В архиве не найдены deb-пакеты КриптоПро CSP"
deb_dir = os.path.dirname(matches[0])

prefixes = (
    "lsb-cprocsp-base_",
    "lsb-cprocsp-rdr-64_",
    "lsb-cprocsp-kc1-64_",
    "lsb-cprocsp-capilite-64_",
    "lsb-cprocsp-ca-certs_",
    "lsb-cprocsp-import-ca-certs_",
    "lsb-cprocsp-pkcs11-64_",
    "cprocsp-curl-64_",
    "cprocsp-rdr-pcsc-64_",
    "cprocsp-rdr-rutoken-64_",
    "cprocsp-rdr-gui-gtk-64_",
    "cprocsp-cptools-gtk-64_",
    "cprocsp-pki-cades-64_",
    "cprocsp-pki-plugin-64_",
)

debs = []
for pref in prefixes:
    debs.extend(sorted(glob.glob(os.path.join(deb_dir, pref + "*.deb"))))

for deb in debs:
    print(" ->", os.path.basename(deb))
    with tempfile.TemporaryDirectory() as tmp:
        subprocess.run(["ar", "x", deb], cwd=tmp, check=True)
        data_tar = glob.glob(os.path.join(tmp, "data.tar.*"))[0]
        subprocess.run(["tar", "--keep-directory-symlink", "-xpf", data_tar, "-C", "/"], check=True)
        ctrl_tar = glob.glob(os.path.join(tmp, "control.tar.*"))
        if ctrl_tar:
            cdir = os.path.join(tmp, "ctrl")
            os.makedirs(cdir, exist_ok=True)
            subprocess.run(["tar", "-xpf", ctrl_tar[0], "-C", cdir], check=True)
            postinst = os.path.join(cdir, "postinst")
            if os.path.isfile(postinst):
                os.chmod(postinst, 0o755)
                subprocess.run([postinst, "configure"], check=False)
EOF

echo "[5/6] Проброс Native Messaging манифеста для Яндекс Браузера..."
MANIFEST_SRC="/etc/opt/chrome/native-messaging-hosts/ru.cryptopro.nmcades.json"
mkdir -p /etc/opt/yandex/browser/native-messaging-hosts
cp "$MANIFEST_SRC" /etc/opt/yandex/browser/native-messaging-hosts/

mkdir -p "$USER_HOME/.config/yandex-browser/NativeMessagingHosts"
cp "$MANIFEST_SRC" "$USER_HOME/.config/yandex-browser/NativeMessagingHosts/"
chown -R "$USER_NAME:$USER_NAME" "$USER_HOME/.config/yandex-browser/NativeMessagingHosts"

echo "[6/6] Проверка ридера и лицензии..."
opensc-tool -l || true
/opt/cprocsp/bin/amd64/csptest -card -enum || true
/opt/cprocsp/sbin/amd64/cpconfig -license -view || true

echo "Готово! Установите расширение CryptoPro Extension for CAdES Browser Plug-in из Opera Add-ons и перезапустите Яндекс Браузер."
