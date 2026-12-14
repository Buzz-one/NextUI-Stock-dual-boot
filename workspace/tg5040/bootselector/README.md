# Selector experimental Stock / NextUI para TrimUI

## Resumen y objetivo

Este cambio añade una elección de arranque entre el firmware Stock y NextUI
para **TrimUI Brick original** y **TrimUI Smart Pro**. La selección aparece
después de montar la SD y antes de lanzar cualquiera de las dos interfaces.
No se cambia el bootloader, no se escriben particiones de firmware y no se
reinicia para cambiar de opción.

El destino técnico es `tg5040`. En este repositorio, Brick original (`brick`) y
Smart Pro (`smartpro`) pertenecen a esa misma plataforma. No son plataformas
distintas por tener nombres de modelo diferentes. **Brick Pro y Smart Pro S no
son objetivos de este selector**; el despacho existente se conserva para los
demás modelos TrimUI.

### Qué paquete es este

El ZIP `Stock-NextUI-Selector-tg5040.zip` es un **complemento**, no una
instalación limpia ni un instalador de NextUI. Está pensado para una SD con
NextUI ya instalado: añade el selector y dos PAK auxiliares de instalación y
desinstalación. El ZIP no contiene ni reemplaza `.tmp_update/updater`.

Una instalación nueva de NextUI puede incluir el selector si se construye el
paquete completo desde esta rama: el flujo `MainUI` copia el selector y guarda
el arranque Stock durante la instalación inicial. Ese paquete completo de
NextUI no se generó como parte de este trabajo; el ZIP mencionado arriba es
solo el complemento.

## Compatibilidad y versión

- Modelos objetivo: TrimUI Brick original y TrimUI Smart Pro.
- Plataforma: `tg5040`, compilación AArch64 para Cortex-A53.
- Condiciones del complemento: firmware con
  `/usr/trimui/bin/runtrimui.sh`, permiso de escritura de administrador para
  instalar el despachador, y una SD montada en `/mnt/SDCARD`. NextUI se detecta
  por un `/mnt/SDCARD/.tmp_update/updater` ejecutable.
- La integración de instalación completa espera la estructura de arranque
  TrimUI de este repositorio.
- **No se ha establecido una versión mínima/máxima oficial de NextUI.** La
  implementación corresponde al código de la rama `Dualboot` en el commit
  `7c73d14` y se ha probado con simulaciones de shell, no con versiones de
  NextUI ejecutadas en consolas. No se debe interpretar como certificación de
  compatibilidad con todas las versiones publicadas.

## Comportamiento

1. `/usr/trimui/bin/runtrimui.sh` espera hasta tres segundos a que aparezca el
   montaje `/mnt/SDCARD`.
2. Si falta el ejecutable del selector, se inicia el script Stock guardado en
   `/usr/trimui/bin/runtrimui-original.sh`.
3. Si está disponible, el selector dibuja la pantalla con SDL2 y abre los
   joysticks. La cuenta atrás dura cinco segundos y su opción automática es
   Stock.
4. Izquierda/derecha (también arriba/abajo) cambian la selección; A inicia la
   opción resaltada y B inicia Stock. Si falta el updater, NextUI aparece
   deshabilitado.
5. El selector retorna `0` para Stock, `10` para NextUI y otro valor ante un
   error. El despachador solo acepta `10` si el updater sigue siendo ejecutable.
   Timeout, fallo de SDL, resultado inesperado o fallo del updater llevan a
   Stock cuando el respaldo está disponible.
6. La UI tiene un límite propio de diez segundos y el despachador usa `timeout`
   hasta doce segundos cuando existe en el firmware. Esto evita que un selector
   atascado mantenga la consola esperando.

El despachador ejecuta directamente el updater existente de NextUI o reemplaza
su propio proceso con el arranque Stock. No cambia nombres de archivos para
seleccionar y no borra el updater.

## Línea de desarrollo y decisiones

El desarrollo siguió este orden:

1. **Trazar el arranque antes de editar.** Se revisaron
   `skeleton/BOOT/trimui/app/runtrimui.sh`, `MainUI`, la detección de plataforma
   en `workspace/all/settings/settings.cpp`, la entrada SDL/controles de
   `workspace/all/common/api.c` y `workspace/tg5040/platform/platform.h`, y el
   toolchain en `makefile.toolchain` y `workspace/tg5040/platform/makefile.env`.
2. **Confirmar la plataforma real.** La detección de modelos del código asigna
   Brick original y Smart Pro a `tg5040`; Smart Pro S se asigna a `tg5050`.
   Por eso el binario se compila para `tg5040` y `MainUI` restringe su
   instalación a los dos modelos pedidos.
3. **Mantener el selector anterior al menú.** Se integra en el despachador de
   arranque, después del montaje de SD. Un PAK de Tools solo ayuda a instalar o
   quitar el despachador en una tarjeta existente; no es la interfaz de
   selección.
4. **Reutilizar SDL2 y los controles de la plataforma.** El selector usa las
   superficies SDL2 y botones SDL de la plataforma (`A`/`B`, hats y ejes).
   Renderiza texto con una fuente bitmap incluida para no depender de fuentes
   externas.
5. **Hacer fallar hacia Stock.** Se usan códigos de retorno explícitos, un
   límite de ejecución y comprobaciones de existencia/ejecutabilidad. El
   instalador conserva toda copia Stock existente y no trata un despachador
   NextUI conocido como si fuera el original Stock.
6. **No cambiar modelos fuera del alcance.** `MainUI` usa el selector solo en
   Brick original y Smart Pro; para otros modelos conserva la ruta de arranque
   previa mediante `runtrimui-legacy.sh`.
7. **Verificar sin consola.** Se compila con el contenedor `tg5040-toolchain`
   del repositorio y las pruebas de shell sustituyen Stock, updater y selector
   por programas falsos. Esto valida el despacho y la recuperación, no el
   hardware gráfico.

## Archivos y responsabilidades

- `workspace/tg5040/bootselector/boot_selector.cpp`: UI SDL2, temporizador,
  navegación de controles y códigos de salida.
- `workspace/tg5040/bootselector/Makefile`: compilación del ejecutable
  `build/boot-selector`.
- `workspace/tg5040/bootselector/install-pak/launch.sh` y
  `uninstall-pak/launch.sh`: entradas para las herramientas de instalación en
  tarjetas NextUI existentes.
- `skeleton/BOOT/trimui/app/runtrimui.sh`: despachador de arranque para el
  selector, NextUI y fallback Stock.
- `skeleton/BOOT/trimui/app/MainUI`: detecta los modelos objetivo y ejecuta el
  instalador correcto.
- `skeleton/BOOT/common/install-selector.sh` y `install-dispatcher.sh`: guardan
  el Stock original una sola vez y sustituyen el despachador de forma segura.
- `skeleton/BOOT/common/uninstall-selector.sh`: restaura Stock y elimina solo
  el ejecutable del selector; deja intactos updater y respaldo.
- `skeleton/BOOT/common/install-legacy.sh` y `runtrimui-legacy.sh`: conservan
  el flujo previo para modelos TrimUI no objetivo.
- `makefile`, `makefile.toolchain` y `workspace/makefile`: incorporan
  compilación, staging y generación del paquete.
- `tests/boot-selector/test-runtrimui.sh`: pruebas de despacho y recuperación
  ejecutables sin consola.

## Compilación y generación del paquete

Desde la raíz del repositorio:

```sh
make boot-selector
make selector-package
make selector-release
```

- `make boot-selector` compila el ejecutable con el toolchain Docker documentado
  en el repositorio.
- `make selector-package` deja los archivos en
  `build/stock-nextui-selector/SDCARD/`.
- `make selector-release` crea
  `releases/Stock-NextUI-Selector-tg5040.zip` y su archivo SHA-256. El ZIP tiene
  `.tmp_update/` y `Tools/` en su raíz para extraerlo directamente sobre la SD.
- El flujo completo de build para `tg5040` también incorpora el ejecutable al
  paquete de arranque de NextUI.

## Instalación, desinstalación y recuperación

### En una SD que ya tiene NextUI

1. Extrae el ZIP en la raíz de la SD y combina `.tmp_update/` y `Tools/` con
   las carpetas existentes; no borres su contenido.
2. En NextUI, abre Tools y ejecuta **Stock Selector Install**. El resultado se
   registra en `.tmp_update/selector-install.log`.
3. Reinicia/power-cycle una vez para activar el despachador. En arranques
   posteriores se muestra el selector; cambiar de opción no reinicia.

El paquete no contiene NextUI. Si NextUI no está instalado, la opción aparece
deshabilitada y Stock sigue siendo la opción automática.

### Instalación limpia de NextUI

Usa el paquete completo de NextUI construido desde esta rama. Durante la
instalación inicial, `MainUI` guarda el script Stock y pone el selector en la
ruta de arranque. **No uses el ZIP complemento como sustituto del instalador
completo.**

### Desinstalar o volver a Stock

Desde NextUI, ejecuta **Stock Selector Uninstall** en Tools. Esto restaura
`/usr/trimui/bin/runtrimui-original.sh` como arranque, elimina solo
`.tmp_update/boot-selector` y conserva `.tmp_update/updater` y el respaldo.
Después de desinstalar, reinicia para volver al arranque Stock.

Si puedes abrir una consola root, los mismos scripts se ejecutan así:

```sh
sh /mnt/SDCARD/.tmp_update/install-selector.sh
sh /mnt/SDCARD/.tmp_update/uninstall-selector.sh
```

Si el selector falta o falla al arrancar, el despachador intenta iniciar Stock
automáticamente cuando existe el respaldo. No se modifican bootloader,
particiones de firmware ni procesos de flasheo.

## Pruebas y límites conocidos

Pruebas de escritorio:

```sh
sh tests/boot-selector/test-runtrimui.sh
```

La suite comprueba elecciones Stock/NextUI, updater ausente, selector ausente,
error y timeout del selector, fallo del updater, rechazo de modelos no objetivo,
protección del respaldo Stock y restauración. Se verificaron compilación
AArch64, estructura del ZIP y SHA-256.

No se verificaron en hardware físico el modo de vídeo SDL, la lectura real de
controles, el arranque en Brick/Smart Pro ni una instalación completa de NextUI.
