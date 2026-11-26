# Modelo de datos: Administración de Data Center

Modelo independiente de plataforma para normalizar lecturas del SO en los
contratos de `contracts/`. Define conceptos de resultado, no clases de
implementación ni almacenamiento persistente de la aplicación.

## Estados de resultado

| Valor | Significado |
|---|---|
| `complete` | La operación solicitada terminó y obtuvo todos los datos aplicables. |
| `partial` | Se obtuvieron algunos datos/archivos, pero una o más lecturas o copias fallaron. |
| `unavailable` | No se pudo obtener el dato, dispositivo o información solicitada. |
| `failed` | Falló la validación u operación y no existe un resultado válido completo. |
| `empty` | La consulta terminó correctamente y no encontró elementos. |

`empty` es distinto de `unavailable`, `partial` y `failed`.

## Entidades

### LocalUserLogin

| Campo | Significado y validación |
|---|---|
| `name` | Nombre no vacío de cuenta local. |
| `last_login_state` | `known`, `never` o `unavailable`. |
| `last_login` | Fecha y hora ISO 8601 UTC si el estado es `known`; en otro caso, ausente. |

Cada registro representa una cuenta local. La falta de datos de login de una
cuenta no oculta esa cuenta ni otros resultados.

### StorageVolume

| Campo | Significado y validación |
|---|---|
| `identifier` | Identificador nativo del volumen/filesystem, no vacío si está disponible. |
| `total_bytes` | Capacidad entera no negativa si está disponible; si no, ausente con estado no disponible explícito. |
| `free_bytes` | Espacio libre entero no negativo si está disponible; no supera capacidad si la fuente es consistente. Si no está disponible, se omite explícitamente. |
| `status` | Estado por volumen; el fallo de uno no invalida otros registros. |
| `message` | Mensaje opcional que explica un resultado parcial o no disponible. |

El elemento reportado es un filesystem/volumen lógico, no necesariamente un
disco físico. En Linux puede haber una relación muchos-a-muchos entre discos y
filesystems.

### FileEntry y FileScanResult

| Campo | Significado y validación |
|---|---|
| `name` | Nombre de archivo con sus caracteres originales. |
| `full_path` | Ruta completa del archivo en el filesystem seleccionado. |
| `relative_path` | Ruta relativa a la raíz indicada, útil para correlacionar el archivo y el catálogo. |
| `size_bytes` | Tamaño entero no negativo. |
| `last_modified` | Fecha de última modificación del origen; al generar el catálogo se normaliza a UTC. |

`FileScanResult` incluye la raíz solicitada, hasta diez `FileEntry` ordenados
por `size_bytes` descendente, un `ResultStatus`, un conteo de enlaces/reparse
points omitidos e información suficiente para explicar un análisis parcial.
Un recorrido vacío exitoso usa `empty`; errores u omisiones producen `partial`.
La especificación no define el desempate de archivos con igual tamaño.

### MemorySnapshot

| Campo | Significado y validación |
|---|---|
| `physical_available_bytes` | Memoria no negativa disponible para nuevas aplicaciones, incluida la recuperable. |
| `swap_total_bytes` | Capacidad total de swap/pagefile no negativa, si está disponible. |
| `swap_used_bytes` | Uso no negativo de swap/pagefile; no supera el total si la lectura es consistente. |
| `swap_used_percent` | `used / total × 100`; ausente/no aplicable cuando el total es cero. |
| `status` | `complete` si se obtuvieron todas las lecturas; `partial` si solo algunas; `unavailable` si ninguna. |

Las fuentes y limitaciones de las métricas dependen de la plataforma y se
detallan en la matriz de paridad.

### BackupRequest y BackupResult

`BackupRequest` contiene el directorio de origen validado y el destino extraíble
seleccionado. El destino no puede estar dentro del árbol de origen.

`BackupResult` contiene estado, cantidad de archivos copiados/fallidos,
cantidad de enlaces/reparse points omitidos, explicación para el usuario y
entradas de catálogo de archivos copiados con éxito. Su ciclo de vida es:

`requested → validated → preflighted → copying → cataloging → complete | partial | failed`

Un origen/destino inválido o cualquier conflicto preexistente falla en
preflight y no inicia la copia. Un fallo de copia/catalogación o cualquier
enlace/reparse point omitido nunca puede producir estado `complete`.

### CatalogEntry

| Campo | Significado y validación |
|---|---|
| `relative_path` | Ruta única dentro del origen que conserva la estructura de subdirectorios. |
| `name` | Nombre del archivo. |
| `last_modified_utc` | Fecha ISO 8601 en UTC del archivo de origen, registrada para cada archivo copiado. |

Cada archivo copiado con éxito tiene exactamente una entrada. Los archivos que
no se copiaron no pueden aparecer como respaldados exitosamente. El éxito
completo requiere verificar operativamente los archivos copiados y la relación
uno a uno con el catálogo. Las entradas se serializan en CSV UTF-8 con campos
escapados según RFC 4180, en la raíz del backup.

## Relaciones

- Una consulta local devuelve cero o más `LocalUserLogin`.
- Una consulta de almacenamiento devuelve cero o más `StorageVolume`.
- Un `FileScanResult` devuelve de cero a diez `FileEntry`.
- Un `MemorySnapshot` contiene una lectura de memoria física y una lectura
  agregada de swap/pagefile.
- Un `BackupRequest` produce un `BackupResult`; sus entradas de catálogo se
  relacionan uno a uno con los archivos copiados del origen.

## Validación transversal

- Todos los tamaños de almacenamiento y memoria se manejan como bytes enteros,
  nunca como cadenas formateadas usadas en cálculos.
- Una fecha conocida debe distinguirse de “nunca inició sesión” y
  “no disponible”.
- Las fechas conocidas de último login y las fechas del catálogo usan ISO 8601
  UTC.
- Los estados distinguen resultados vacíos, parciales, no disponibles y
  fallidos.
- No sustituir datos faltantes por cero.
- Los tamaños se muestran como enteros decimales sin separadores localizados;
  los porcentajes se muestran con dos decimales.
- Rechazar valores negativos o inconsistentes; informar el dato afectado como
  parcial/no disponible en vez de limitarlo silenciosamente.
- Antes del backup, comprobar que el destino no se superpone con el origen y
  no contiene archivos conflictivos; nunca reemplazar datos existentes.
