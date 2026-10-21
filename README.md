# Roles Ocultos

App web de 20 juegos de roles ocultos, con narrador automático y modo «cada uno en su móvil».

- `index.html`: la app.
- `img/`: ilustraciones (iconos `t/` y cartas `r/`).
- `config.js`: conexión con Supabase (proyecto `xogos`).
- `supabase.sql`: tablas y funciones (prefijo `ro_`).

Sin `config.js` o sin clave, la app funciona igual en un solo móvil; el modo multidispositivo simplemente no aparece.
