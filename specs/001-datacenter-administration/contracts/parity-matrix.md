# Matriz de paridad entre plataformas

Las mismas situaciones de aceptación y significados normalizados aplican a
ambas aplicaciones. Las fuentes nativas pueden variar; las pruebas comparan
campos del contrato, estados, unidades y comportamiento esperado, no la salida
cruda de plataforma.

| Requisito | Fuente Linux/Bash | Fuente Windows/PowerShell | Afirmación común |
|---|---|---|---|
| F01 cuentas locales | Cuentas locales y la interfaz nativa disponible para historial de login (`lastlog`/`lastlog2`). | Cuentas locales; aceptar una fuente de último login solo si se verifica su asociación con la cuenta y los permisos. | Timestamp ISO 8601 UTC, `never` o `unavailable`; un historial ausente o no confiable no significa `never`. |
| F02 almacenamiento | Metadatos nativos de dispositivos/filesystems y capacidad/libre en bytes cuando estén disponibles. | `Win32_DiskDrive` para dispositivos físicos y `Win32_LogicalDisk` para volúmenes lógicos; relacionarlos solo cuando sea posible. | Informar identificadores y campos conocidos; espacio libre no disponible para dispositivos sin volumen; aislar errores por dispositivo. |
| F03 archivos mayores | Recorrido recursivo y metadatos de archivo nativos. | Enumeración recursiva del proveedor filesystem y longitud de archivo. | Incluir ocultos; omitir y contar enlaces sin seguirlos; mismo límite/orden/campos; omisión implica parcial. |
| F04 memoria | `MemAvailable`; `SwapTotal - SwapFree`. | Memoria física disponible y uso/capacidad agregados del pagefile. | Bytes; porcentaje de uso/total; sin swap, no aplicable. Documentar límites de las métricas. |
| F05 backup | Metadatos nativos y relación confiable entre volumen y dispositivo; rechazar identidad ambigua. | Metadatos nativos y relación confiable entre volumen y dispositivo; rechazar identidad ambigua. | Incluir ocultos; omitir/contar enlaces sin seguirlos; validar endpoints y rechazar destino dentro del origen/conflictos; mismo CSV UTF-8/RFC 4180 con rutas relativas y fechas UTC; verificar copia y catálogo, y declarar completo solo sin errores ni omisiones. |
| RG01–04 menú | Bucle de terminal Bash. | Bucle de terminal PowerShell. | Cinco opciones y salida; selección inválida controlada; retorno tras operación/error. |
| RG05–08 general | Contrato abstracto común. | Contrato abstracto común. | Significado/estado equivalente; bytes; validar entradas; mensajes comprensibles. |

## Reglas de normalización

- Convertir cantidades nativas a bytes enteros antes de comparar, calcular,
  ordenar o mostrar.
- Normalizar login a timestamp, `never` o `unavailable`; no inferir “nunca”
  cuando falta una respuesta del proveedor.
- Mostrar los mensajes en español, los bytes como enteros decimales sin
  separadores localizados, los porcentajes con dos decimales y el login conocido
  como ISO 8601 UTC.
- Normalizar fallos a parcial/no disponible/fallido conservando resultados
  independientes exitosos.
- Preservar rutas nativas completas. No se requiere que una ruta Linux y una
  ruta Windows sean idénticas como cadenas.
- Aplicar el significado aclarado de memoria: disponible para nuevas
  aplicaciones, incluida memoria recuperable. Documentar diferencias de
  estimación entre sistemas.
- Identificar USB/medio extraíble mediante metadatos nativos y relación
  verificable con el dispositivo; rechazar una relación ausente o ambigua.
- Calcular porcentaje de swap/pagefile con valores nativos de total y uso. El
  pagefile Windows es análogo; no se afirma que coincida con el contador swap
  Linux.

## Método de pruebas de paridad

Para cada situación de aceptación, usar contenido de fixture equivalente y
resultados abstractos esperados en ambos SO. Comparar valores exactos cuando
el fixture sea controlado; en otro caso comprobar unidades, límites, estados
y relaciones. Ejecutar integración de proveedores/dispositivos en cada SO
nativo, incluyendo al menos una prueba real de medio extraíble por plataforma
antes de liberar.
