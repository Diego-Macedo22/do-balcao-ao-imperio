# Como juntar o APK

O APK tem 162757782 bytes e foi dividido em 52 partes base64 porque o GitHub nao aceitou o arquivo inteiro de uma vez.

## No PC ou celular com terminal

Baixe todas as partes `do-balcao-ao-imperio.apk.parte*.b64` para a mesma pasta e rode:

```sh
cat do-balcao-ao-imperio.apk.parte*.b64 | base64 -d > do-balcao-ao-imperio.apk
```

Depois instale o `do-balcao-ao-imperio.apk` no Android.

SHA256 esperado: `0065ce49aabccd2ee89234db28c53f5dd2534aaaafe653f457eb5da8a834883b`
