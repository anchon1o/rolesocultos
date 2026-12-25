# Roles Ocultos

App web de 26 juegos de roles ocultos, con narrador, modo «cada uno en su móvil», votos desde el móvil y vista de mesa. Se puede instalar en la pantalla de inicio y funciona sin conexión en modo de un solo móvil.

- `index.html`: la app.
- `img/`: ilustraciones (`t/` iconos, `r/` cartas).
- `config.js`: conexión con Supabase (proyecto `xogos`).
- `supabase.sql`: tablas y funciones (prefijo `ro_`).
- `manifest.webmanifest`, `sw.js`, `icon-*.png`: instalación como app.
- `audio/gl` y `audio/es`: frases del narrador literario (392 por idioma), con voces sintéticas Celtia (Proxecto Nós) y Laura (Aholab-HiTZ), ambas con licencia Apache 2.0, más graves y con reverb. Las sirve Vercel: no ocupan nada en Supabase. Para cambiarlas por grabaciones propias basta con sobrescribir el mp3 con el mismo nombre (ver `audio/LEEME.txt`).
