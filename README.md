# Bruh Button

Juego clicker en HTML. Todo el juego está en `index.html` (imágenes, sonidos y textos incluidos).

## Cómo se juega
- **Click** en el botón: suena el sonido de tu skin y suma 1 al contador.
- **C**: esconde / muestra el HUD.
- **Shop**: la cámara se desliza a la tienda. Compra skins con tus clicks (se descuentan del contador).
- **Inventario**: equipa las skins que tengas. Cada skin tiene su propio sonido.
- **Guardado**: guarda tu partida (clicks, skins y skin equipada) en este navegador.
- **Resetear**: borra tu partida y tu registro en la clasificación (pide dos confirmaciones).
- **Clasificaciones**: Top 10. La primera vez, "Guardar progreso" te pide un nombre. Después solo
  aparece "Actualizar progreso".
- **Idioma**: Español, English, Русский, العربية.

## Archivos
| Archivo | Para qué sirve |
|---|---|
| `index.html` | El juego completo |
| `config.js` | Aquí pegas los 2 datos de Supabase para activar el Top online |
| `supabase.sql` | Crea la tabla y las funciones del Top online (se pega una vez en Supabase) |

## Activar el Top online (Supabase, gratis) — 5 pasos
Sin esto el juego funciona igual, pero con un **Top local** (cada persona ve solo el suyo).

1. Crea una cuenta en <https://supabase.com> y un proyecto nuevo (**New project**). Espera a que termine de crearse.
2. En el proyecto: **SQL Editor → New query**. Pega TODO el contenido de `supabase.sql` y pulsa **Run**.
   Debe decir *Success*.
3. Ve a **Project Settings → API** (o **Connect**) y copia:
   - **Project URL** (algo como `https://abcdxyz.supabase.co`)
   - la clave **anon / publishable** (empieza con `eyJ...` o `sb_publishable_...`)
4. En GitHub abre `config.js`, pulsa el lápiz ✏️ y pega esos dos valores entre las comillas. **Commit changes**.
5. Espera 1–2 minutos y abre el juego. En **Clasificaciones** ya no debe salir "Top local".

> Usa solo la clave **anon / publishable**. **Nunca** pongas la clave `service_role` o `secret` en `config.js`.
> La clave anon es pública por diseño: la tabla está protegida y solo se puede usar a través de las 3
> funciones de `supabase.sql` (leer el Top, registrar/actualizar y borrar el propio registro).

### Cómo funciona el Top online
- Cada jugador recibe una llave secreta aleatoria en su navegador. En el servidor solo se guarda su *hash*.
  Con esa llave puede actualizar o borrar **solo su** registro.
- Los nombres son únicos (sin distinguir mayúsculas). Si el nombre está ocupado, el juego lo avisa.
- El Top guarda el **mejor puntaje** de cada jugador: si gastas clicks en la tienda, tu récord no baja.
- Se conservan los 200 mejores registros para que la tabla no crezca sin límite.
- Limitación: como el puntaje lo calcula el navegador, un jugador técnico podría enviar un número falso.
  No se puede evitar del todo sin un servidor propio que valide cada click.

## Créditos y licencias
- Fuente de respaldo Comic Neue (SIL OFL 1.1), usada solo si el sistema no tiene Comic Sans MS.
- Imágenes y sonidos: aportados por el autor del proyecto.
