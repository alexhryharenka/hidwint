<p align="center">
  <img src="docs/screenshots/icon.png" width="128" alt="Icono de Hidwint">
</p>

<h1 align="center">Hidwint</h1>

<p align="center">
  <b>Una pequeña app de la barra de menús de macOS que corrige automáticamente el texto escrito con la distribución de teclado equivocada.</b><br>
  Cualquier idioma con distribución de teclado · ajustes para 14 idiomas · tus propias reglas
</p>

<p align="center">
  <a href="README.md">English</a> · <b>Español</b> · <a href="README.de.md">Deutsch</a> ·
  <a href="README.fr.md">Français</a> · <a href="README.ru.md">Русский</a> · <a href="README.be.md">Беларуская</a>
</p>

---

Empiezas a escribir, levantas la vista y en la pantalla pone `ghbdtn` en lugar de `привет`.
Hidwint detecta que la palabra no tiene sentido en la distribución actual, la vuelve a escribir
en la correcta y cambia el teclado por ti, para que el resto de la frase salga bien.

El nombre viene de *hid* + *винт* («hélice» en ruso y bielorruso): un pequeño molinillo en la barra
de menús que gira cada vez que cambia tu teclado.

## Capturas

<p align="center">
  <img src="docs/screenshots/panel-dark.png" width="320" alt="Panel, modo oscuro">
  &nbsp;&nbsp;
  <img src="docs/screenshots/panel-light.png" width="320" alt="Panel, modo claro">
</p>

<p align="center">
  <img src="docs/screenshots/languages-dark.png" width="640" alt="Ventana de ajustes">
</p>

<p align="center">
  <img src="docs/screenshots/statistics-dark.png" width="640" alt="Estadísticas de correcciones por dirección">
</p>

## Funciones

| | |
|---|---|
| **Modo automático** | Tras un espacio, la palabra escrita con la distribución equivocada se reescribe y se cambia la distribución. `ghbdtn␣` → `привет␣`, `руддщ␣` → `hello␣`, `u'nf␣` → `гэта␣`. |
| **Palabras cortas antes** | Una o dos letras no bastan para decidir, pero la palabra siguiente sí. Cuando `yfxfk` se corrige a `начал`, las palabras cortas justo antes también se corrigen si solo tienen sentido en su idioma: `z ,s yfxfk` → `я бы начал`. Una palabra real del texto anterior (la `z` polaca en una frase polaca) se queda. |
| **Cambio a mitad de palabra** | Opcional: sin esperar al espacio. En cuanto las primeras letras están seguro en la distribución equivocada, se corrigen y se cambia la distribución, así el resto de una palabra larga ya sale bien: `ghbd` → `прив`, luego `етствую`. Medido con los diccionarios de este Mac: ningún cambio en falso con palabras normales, hacia la 4.ª tecla. |
| **Doble Mayúsculas** | Pulsa Shift dos veces para convertir la última palabra o el texto seleccionado. Justo después de una corrección automática, el doble Shift la **deshace** y guarda la palabra como excepción. |
| **Cualquier idioma** | Los idiomas se toman de las fuentes de entrada activas en tu Mac. Añade *Spanish* en Ajustes del Sistema y Hidwint ya sabe español. Ajustes predefinidos para 14 idiomas, reglas e idiomas propios en la pestaña *Languages*. |
| **Idiomas cercanos** | Distingue no solo latino y cirílico, sino también **bielorruso y ruso**, **polaco e inglés**, por ortografía, letras y marcadores de idioma. |
| **Marcadores del bielorruso** | `ў`, `і`, `дз`, `дж`, `шч`, `аў`… y una lista de palabras típicas. macOS no tiene corrector bielorruso, así que los marcadores hacen el trabajo. |
| **Distribución por app** | Terminal siempre en ABC, el mensajero siempre en bielorruso: la distribución se aplica cuando la app pasa al frente. |
| **Nunca en…** | La autocorrección está desactivada por defecto en terminales, IDE y gestores de contraseñas; un interruptor añade la app actual. |
| **Excepciones** | Palabras que nunca se deben corregir. Deshacer una corrección añade la palabra automáticamente. O selecciona una palabra en cualquier app → clic derecho → **Servicios → Add to Hidwint Exceptions**. |
| **Estadísticas** | Ajustes → Statistics muestra en qué dirección se corrigió el texto: `EN → RU 50%`, `EN → BY 20%`, `BY → PL 10%`. Las correcciones deshechas no cuentan; solo se guardan contadores, nunca lo que escribes. |
| **Seguro** | Ignora campos de contraseña (Secure Input), URL, cifras, siglas e identificadores con mayúsculas mezcladas. El portapapeles se restaura tras convertir una selección. |
| **Discreto** | Sin icono en el Dock, sin red, sin analíticas. Se inicia al arrancar la sesión si quieres. |

## Cómo decide

Cada palabra terminada se convierte de nuevo en las **teclas** pulsadas y se relee con cada
distribución instalada, lo que da un candidato por idioma:

```
teclas: g h b d t n
  ABC          → "ghbdtn"   (en)
  Polish Pro   → "ghbdtn"   (pl)
  RussianWin   → "привет"   (ru)
  Belarusian   → "прівет"   (be)
```

Varias reglas independientes puntúan a cada candidato: el corrector ortográfico del sistema,
marcadores de idioma, letras que no existen en el idioma, palabras sin vocales, palabras cortas
muy frecuentes y el idioma de las palabras anteriores. El mejor candidato solo gana si supera con
claridad lo que se escribió; después, una cadena de comprobaciones (¿campo de contraseña? ¿URL?
¿app excluida? ¿excepción?) puede vetarlo.
Detalles: **[docs/ARCHITECTURE.md](docs/ARCHITECTURE.md)** (en inglés).

## Descargar

Descarga `Hidwint-x.y.z.zip` desde **[Releases](https://github.com/alexhryharenka/hidwint/releases/latest)**, descomprímelo y mueve `Hidwint.app`
a Aplicaciones. Cada versión indica sus cambios y el SHA-256 del zip ([CHANGELOG](CHANGELOG.md)).

La app aún no está notarizada por Apple, así que macOS bloquea el primer arranque: abre *Ajustes del Sistema →
Privacidad y seguridad* y pulsa **Abrir igualmente**. Después concede Accesibilidad (ver *Primer arranque*).

### O deja que Claude lo instale

Envía el enlace del repositorio a [Claude Code](https://claude.com/claude-code):

> Instala Hidwint: https://github.com/alexhryharenka/hidwint

Comprueba tu Mac, descarga la versión o compila desde el código y te guía con el permiso, siguiendo
[`install-hidwint`](.claude/skills/install-hidwint/SKILL.md).

## Requisitos

- macOS 14 Sonoma o posterior, Apple silicon
- Swift 6 (bastan las Command Line Tools, **sin proyecto de Xcode**)
- Las distribuciones que uses, añadidas en *Ajustes del Sistema → Teclado → Fuentes de entrada*

## Compilar y ejecutar

```bash
scripts/build.sh            # pruebas + build/Hidwint.app
scripts/install.sh          # compila, copia a /Applications y abre la app
```

```bash
scripts/build.sh test       # solo pruebas
scripts/preview-ui.sh       # capturas de la interfaz en build/previews
scripts/make-icon.sh        # regenera el icono desde el código
scripts/calibrate-midword.sh  # precisión del cambio a mitad de palabra con diccionarios reales
swift format lint --recursive Sources Tests
```

### Primer arranque

Hidwint necesita acceso de **Accesibilidad** para ver las pulsaciones y reescribir palabras:
*Ajustes del Sistema → Privacidad y seguridad → Accesibilidad → Hidwint*. No hace falta reiniciar:
la app detecta el permiso en un par de segundos.

Al abrir Hidwint desde Finder o Spotlight aparece la ventana de ajustes, útil cuando la muesca
de la pantalla oculta el icono en una barra de menús llena.

## Privacidad

- Las pulsaciones se leen con un event tap de **solo lectura**: Hidwint nunca retrasa lo que escribes.
- En memoria solo se guarda la palabra actual, y se descarta con la siguiente palabra, al cambiar de app o al hacer clic.
- El texto escrito **nunca se registra ni se guarda en disco**. Solo se guardan tus excepciones.
- Nada sale de tu Mac: no hay código de red.

## Estructura del proyecto

```
Sources/
  HidwintCore/       Swift puro (solo Foundation): dominio, detección, corrección, casos de uso
  HidwintPlatform/   adaptadores de macOS: event tap, fuentes de entrada, ortografía, portapapeles, ajustes
  HidwintUI/         vistas SwiftUI y view models, logo del molinillo
  Hidwint/           punto de entrada y composition root
Tests/HidwintCoreTests/   pruebas unitarias del núcleo
Resources/           Info.plist, icono
scripts/             compilación, instalación, icono, capturas
docs/                arquitectura, capturas
```

## Hoja de ruta

- [x] Cualquier idioma: fuentes de entrada de macOS, ajustes predefinidos e idiomas propios con tus reglas
- [x] Cambio a mitad de palabra, sin esperar al espacio
- [x] Corregir palabras cortas antes de una palabra corregida (`z ,s` → `я бы`)
- [x] Editor de marcadores en los ajustes
- [x] Letras polacas con ⌥ en Polish Pro
- [ ] Letras con teclas muertas (`´` + `a` → `á`)
- [ ] Corregir también con Return / Tab, no solo con espacio
- [ ] Marcadores de frases («як справы», «dzień dobry»)
- [ ] `Package.swift` para SwiftPM

## Licencia

[MIT](LICENSE)
