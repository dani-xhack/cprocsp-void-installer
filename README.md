# cprocsp-void-installer

Автоматический скрипт установки **КриптоПро CSP 5.0 R3** (`5.0.13003`), поддержки **Рутокен Лайт** (`0a89:0025`) и **КриптоПро ЭЦП Browser plug-in** (`2.0.15003`) на **Void Linux (x86_64, `runit`)** с настройкой для **Яндекс Браузера**.

## Запуск

```bash
chmod +x install_cprocsp_void.sh
sudo ./install_cprocsp_void.sh "https://прямая-ссылка-на/linux-amd64_deb.tgz"
```

Если архив уже скачан в `~/Downloads/linux-amd64_deb.tgz` или `~/Загрузки/`, аргумент можно опустить:

```bash
sudo ./install_cprocsp_void.sh
```

## Подключение расширения в Яндекс Браузере

1. Установите **CryptoPro Extension for CAdES Browser Plug-in** (ID `epebfcehmdedogndhlcacafjaacknbcm`) из каталога Opera Add-ons.
2. Полностью перезапустите Яндекс Браузер (`pkill -f yandex_browser`).
3. Откройте демо-страницу проверки CAdES-BES на сайте КриптоПро и подтвердите запрос доступа к сертификатам.

## После записи КЭП на Рутокен Лайт

Запустите `/opt/cprocsp/bin/amd64/cptools`, выберите контейнер на носителе и установите сертификат в личное хранилище `My`.

## Лицензия

MIT
