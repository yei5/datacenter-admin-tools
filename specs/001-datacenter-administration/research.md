# Investigación: Administración de Data Center

## Resumen

El alcance funcional puede cubrirse con lectores nativos e independientes y un
contrato de comportamiento común. Linux y Windows exponen modelos distintos
para cuentas, volúmenes, memoria, swap/pagefile y medios extraíbles. La paridad
debe verificarse en significado, campos y resultados, no mediante comandos
compartidos ni suponiendo que las fuentes tienen semántica idéntica.

## Hallazgos y decisiones

### F01 — Usuarios locales y último login

- **Decisión**: Enumerar únicamente cuentas locales. En Linux, usar la
  interfaz nativa disponible (`lastlog`/`lastlog2`) para consultar el
  historial mantenido por el SO. En Windows, usar LocalAccounts y aceptar el
  último login solo si la fuente expone un dato confiable asociado a la cuenta
  y los permisos lo permiten; `Win32_NetworkLoginProfile` requiere esa
  verificación. Si la fuente falla o la asociación no es confiable, devolver
  `unavailable`, no `never`.
- **Justificación**: `getent passwd` sigue la configuración Name Service
  Switch y puede incluir fuentes no locales; la necesidad es consultar cuentas
  locales. `lastlog` informa el estado de usuario que nunca inició sesión y
  `lastlog2` ofrece ese mismo significado con un almacén más reciente.
  Microsoft documenta `Get-LocalUser` para cuentas locales; el proveedor
  `Win32_NetworkLoginProfile` expone `LastLogon`, pero requiere validar relación
  y privilegios en el sistema objetivo.
- **Alternativas consideradas**: Usar `getent` sin filtrar (descartado porque
  podría incluir identidades remotas); analizar directamente el historial
  `wtmp` (descartado por rotación y complejidad de interpretación).
- **Restricción aprobada**: La aplicación puede consultar por la interfaz
  nativa un almacén de historial mantenido por el SO, incluido el que usa
  `lastlog2`; no crea ni administra ese almacén. Su disponibilidad se valida
  en las distribuciones objetivo y su ausencia produce `unavailable`.

### F02 — Filesystems y capacidad

- **Decisión**: Informar filesystems/volúmenes lógicos con capacidad y espacio
  libre; usar metadatos explícitos de `lsblk`/`findmnt` y `df` en Linux, y
  `Win32_LogicalDisk` en Windows. Identificar con fuentes nativas los
  dispositivos conectados sin volumen cuando sea posible; reportar solo los
  campos conocidos y espacio libre no disponible.
- **Justificación**: En Linux los dispositivos de bloque y filesystems no
  mantienen correspondencia uno a uno; `df` no consulta filesystems
  desmontados. La documentación de `lsblk` recomienda seleccionar columnas
  explícitas porque el formato predeterminado puede cambiar. Las propiedades
  del disco lógico Windows exponen tamaño y espacio libre en bytes.
- **Alternativas consideradas**: Informar solo discos físicos (descartado
  como sustituto del volumen, porque el espacio libre pertenece al filesystem);
  depender del formato por defecto (descartado por no ser contrato estable).
- **Límite**: Una fila de filesystem/volumen lógico no representa
  necesariamente un disco físico. Para dispositivos sin volumen, no inferir
  espacio libre ni convertir la falta de métrica en cero.

### F03 — Diez archivos mayores

- **Decisión**: Recorrer el árbol solicitado con el enumerador nativo de cada
  sistema, obtener tamaños en bytes, conservar los diez mayores y mantener los
  resultados legibles con estado parcial cuando haya errores de acceso.
  Incluir ocultos; omitir enlaces y puntos de reanálisis sin seguirlos, contar
  las omisiones y marcar el resultado parcial.
- **Justificación**: GNU `find` admite recorrido recursivo, salida delimitada
  por NUL y política explícita para enlaces. PowerShell `Get-ChildItem` admite
  recorrido recursivo y `-LiteralPath`; los errores no deben transformarse
  silenciosamente en resultados vacíos.
- **Alternativas consideradas**: Analizar salida legible de `du` o listados del
  shell (descartado por unidades, localización y escape de nombres); seguir
  todos los enlaces como regla general (descartado como predeterminado por
  ciclos o recorrido fuera del árbol solicitado).

### F04 — Memoria disponible y swap/pagefile

- **Decisión**: Linux usa `MemAvailable` y calcula swap usada como
  `SwapTotal - SwapFree`; Windows usa proveedor nativo de memoria física
  disponible y datos CIM/rendimiento de uso/capacidad de pagefile. Convertir
  unidades antes de formatear y calcular porcentaje con valores normalizados.
- **Justificación**: Linux define `MemAvailable` como estimación de memoria
  disponible para iniciar aplicaciones sin swap y documenta su presencia desde
  kernel 3.14. Windows CIM expone `FreePhysicalMemory` en KB y
  `Win32_PageFileUsage` informa uso/asignación en MB. Pagefile es el análogo
  nativo más cercano, no un contador idéntico al swap Linux.
- **Alternativas consideradas**: Linux `MemFree` (descartado porque excluye
  memoria recuperable y contradice la decisión funcional); comparar contadores
  sin convertirlos (descartado por diferencias de unidades y significado).
- **Caso límite**: Si la capacidad total de swap/pagefile es cero, el porcentaje
  no aplica; no se divide por cero.

### F05 — Destino extraíble, copia y catálogo

- **Decisión**: Identificar el destino como volumen montado USB/extraíble a
  partir de metadatos nativos y una relación confiable entre volumen y
  dispositivo. Si la identidad es ambigua, rechazar el destino. Validar rutas
  y conflictos antes de usar copia nativa y generar el catálogo a partir del
  conjunto copiado con éxito.
  Incluir ocultos; omitir enlaces/reparse points sin seguirlos y comunicar su
  conteo como resultado parcial.
- **Justificación**: Una letra de unidad no demuestra que un destino Windows
  sea extraíble. `lsblk` expone transporte/removibilidad en Linux, pero
  ningún indicador es universal para todos los puentes/dispositivos USB.
  Windows requiere relacionar el volumen lógico con metadatos del disco físico;
  no se acepta una ruta cuyo dispositivo no pueda verificarse.
  GNU `cp` y PowerShell `Copy-Item` permiten copias recursivas nativas, aunque
  sus semánticas de enlaces y metadatos difieren.
- **Alternativas consideradas**: Aceptar cualquier ruta escribible
  (descartado porque se requiere un destino extraíble); sobrescribir/fusionar
  (descartado por BR-009); informar éxito al iniciar copia (descartado porque
  la copia y el catálogo deben completarse).
- **Contrato resuelto**: catálogo CSV UTF-8 en raíz del backup con columnas
  `relative_path`, `name` y `last_modified_utc`; fecha ISO 8601 UTC y escape
  de campos según RFC 4180. Un destino dentro del origen se rechaza antes de
  copiar, conforme a la aclaración funcional.
- **Verificación**: el resultado completo requiere confirmar la copia de todos
  los archivos elegibles y la generación del catálogo; las pruebas con fixtures
  comparan el contenido copiado y la correspondencia uno a uno con el catálogo.

## Compatibilidad y contrato de salida aprobados

- Bash 4 o superior en distribuciones Linux con las herramientas nativas
  requeridas; Ubuntu 22.04 o superior es la referencia de pruebas.
- Windows 10, Windows 11 o Windows Server 2019 o superior con Windows
  PowerShell 5.1 de 64 bits.
- Mensajes en español; cantidades de bytes como enteros decimales sin
  separadores localizados; porcentajes con dos decimales; fechas conocidas de
  login en ISO 8601 UTC.
- F03 recorre todos los archivos elegibles y accesibles, devuelve como máximo
  diez resultados y no tiene límite de tamaño ni objetivo temporal.

## Pruebas entre plataformas

- Comparar campos, estados, unidades y resultados de aceptación, no la salida
  cruda de comandos ni la identidad de cada cuenta/métrica del sistema.
- Verificar disponibilidad de proveedores/campos en cada SO/versión aprobada.
  La ausencia de herramienta o campo no puede convertirse en cero.
- Usar fixtures para ordenamiento, conversión, estados y relación de catálogo;
  ejecutar las pruebas de proveedor y medio extraíble en sus SO nativos.

## Fuentes

### Linux

- [`getent(1)` — enumeración Name Service Switch](https://man7.org/linux/man-pages/man1/getent.1.html)
- [`lastlog(8)` — último login y estado nunca inició sesión](https://man7.org/linux/man-pages/man8/lastlog.8.html)
- [`lastlog2(8)` — interfaz nueva de último login](https://man7.org/linux/man-pages/man8/lastlog2.8.html)
- [`lsblk(8)` — dispositivos, filesystems y columnas explícitas](https://man7.org/linux/man-pages/man8/lsblk.8.html)
- [`df(1)` — espacio de filesystem montado y unidades](https://man7.org/linux/man-pages/man1/df.1.html)
- [`proc_meminfo(5)` — `MemAvailable`, swap y unidades](https://man7.org/linux/man-pages/man5/proc_meminfo.5.html)
- [`find(1)` — recorrido, salida NUL y enlaces simbólicos](https://man7.org/linux/man-pages/man1/find.1.html)
- [GNU `cp` — copia recursiva y enlaces](https://www.gnu.org/software/coreutils/manual/html_node/cp-invocation.html)

### Windows

- [Microsoft `Get-LocalUser` — alcance de cuentas y limitación del host](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.localaccounts/get-localuser?view=powershell-5.1)
- [`Win32_NetworkLoginProfile` — campo `LastLogon`](https://learn.microsoft.com/en-us/windows/win32/cimwin32prov/win32-networkloginprofile)
- [`Win32_LogicalDisk` — tipo, tamaño y espacio libre](https://learn.microsoft.com/en-us/windows/win32/cimwin32prov/win32-logicaldisk)
- [`Win32_DiskDrive` — disco físico e identidad PNP](https://learn.microsoft.com/en-us/windows/win32/cimwin32prov/win32-diskdrive)
- [`Win32_OperatingSystem` — memoria física y paginación](https://learn.microsoft.com/en-us/windows/win32/cimwin32prov/win32-operatingsystem)
- [`Win32_PageFileUsage` — uso y asignación del pagefile](https://learn.microsoft.com/en-us/windows/win32/cimwin32prov/win32-pagefileusage)
- [PowerShell `Get-ChildItem` — recorrido y rutas literales](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.management/get-childitem?view=powershell-5.1)
- [PowerShell `Copy-Item` — copia del filesystem nativo](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.management/copy-item?view=powershell-5.1)
