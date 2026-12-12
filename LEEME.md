# Práctica: registro de práctica para músicos

App de iPhone en SwiftUI (iOS 17 o superior) para llevar la cuenta de tu práctica, pensada sobre todo para piano. Funciona sin conexión y se compila **sin Mac**.

## Qué hace
- **Sesiones:** cronómetro en vivo con pausa. Puedes cambiar de pieza durante la sesión y el tiempo se reparte solo. Al terminar marcas qué has trabajado, cómo ha ido y tus notas. También puedes añadir sesiones a mano.
- **Rutinas por bloques:** calentamiento, escalas, repertorio… cada bloque con su tiempo, y un aviso al terminarlo (también con la pantalla bloqueada).
- **Piezas:** cada una tiene su estado (aprendiendo, puliendo o dominada), tempo objetivo, notas, partituras (PDF o fotos), grabaciones y sesiones.
- **Metrónomo:** de 20 a 300 BPM, compás, subdivisiones, acento, tres sonidos y marcar el tempo tocando. Sigue sonando con la pantalla bloqueada.
- **Grabaciones:** en .m4a, unidas a la sesión y a la pieza. Se ven en Archivos.
- **Estadísticas:** semana, mes y año; tiempo por pieza y por tipo de trabajo; racha; calendario del año.
- **Biblioteca:** 42 obras clásicas para piano (Bach, Mozart, Beethoven, Chopin, Schumann, Satie, Debussy…) en 4 niveles, cada una con su partitura y una clase paso a paso: tempo de inicio, tempo objetivo y consejos. Las partituras son de Mutopia Project, con licencias libres (lista en `biblioteca.txt`; las baja `.github/workflows/partituras.yml`).
- **Objetivo diario:** un anillo de minutos y un recordatorio que solo te avisa si ese día aún no has practicado.

## Tus datos (no se pierden)
- Se guardan en el iPhone al momento, con escritura atómica: o se guarda entero o no se toca lo anterior.
- Cada día se hace una copia en **Archivos › En mi iPhone › Práctica › Copias de seguridad** (se guardan las últimas 30).
- Si alguna vez no se pudieran leer los datos, la app no los sobrescribe: los aparta y carga la última copia buena.
- En **Más › Copias de seguridad** puedes exportar una copia completa (datos, grabaciones y partituras) a iCloud Drive o al ordenador, y restaurarla.
- ⚠️ **Si borras la app, se borra lo que hay dentro.** Al reinstalar con Sideloadly, instala encima sin borrarla.

## Gratis y Pro (para el App Store)
Hay un pago único, «Práctica Pro», con StoreKit 2 (identificador `com.guillem.practica.pro`):
- **Gratis:** sesiones, piezas, metrónomo, objetivo, racha, estadísticas de la semana, 1 rutina y 10 grabaciones.
- **Pro:** partituras, rutinas y grabaciones ilimitadas, mes, año y calendario.

Para cambiar qué es Pro, toca `Practica/Services/ProStore.swift`.
La IPA de GitHub Actions se compila con `SIDELOAD`, así que en tu iPhone **todo está desbloqueado**. Para el App Store habrá que compilar sin `SIDELOAD` y firmar con la cuenta de desarrollador.

---

## Compilar (GitHub Actions)
Cada vez que se sube un cambio a `main`, se compila solo: entra en la pestaña **Actions** › «Compilar IPA». Tarda unos 5–8 minutos.
Cuando salga el ✅, abre la ejecución y, abajo del todo, en **Artifacts**, descarga `Practica-ipa`. Descomprímelo y tendrás `Practica.ipa`.

## Instalar con Sideloadly
1. Conecta el iPhone por cable al ordenador.
2. En Sideloadly, arrastra `Practica.ipa`, escribe tu Apple ID y pulsa **Start**.
3. La primera vez, en el iPhone ve a Ajustes › General › **VPN y gestión de dispositivos**, toca tu Apple ID y pulsa **Confiar**.

Con un Apple ID gratis, la app caduca a los 7 días y puedes tener como máximo 3 apps instaladas así (Mi Música + Práctica caben). Para renovarla, reinstala encima sin borrarla.

## Estructura
```
project.yml                  → proyecto (XcodeGen genera el .xcodeproj)
.github/workflows/build.yml  → compila la .ipa
Practica/
  PracticaApp.swift          → arranque y pestañas (Hoy, Piezas, Metrónomo, Estadísticas, Más)
  Models/                    → piezas, sesiones, grabaciones, rutinas y ajustes (lectura tolerante a cambios)
  Services/                  → guardado y copias, metrónomo, grabación, estadísticas, avisos, Pro
  Views/                     → pantallas
```
