# Plan de implementación: Administración de Data Center

**Branch**: `001-datacenter-administration` | **Date**: 2026-12-01 | **Spec**: [spec.md](spec.md)

**Status**: Approved | **Approved**: 2026-12-01

**Input**: Especificación funcional en `specs/001-datacenter-administration/spec.md`

## Summary

Implementar dos aplicaciones de terminal independientes: una en Bash para
Linux y otra en PowerShell para Windows. Cada una tendrá presentación, cinco
módulos funcionales, utilidades propias de validación/formato/errores y una
capa de acceso al sistema operativo. Ambas seguirán el mismo contrato visible
para el usuario; las fuentes nativas se mantendrán específicas de cada
plataforma y se normalizarán a los mismos significados y unidades de bytes.
No se añadirán bases de datos de la aplicación, interfaces gráficas, servicios
web o externos, código ejecutable compartido ni dependencias innecesarias.

## Technical Context

**Language/Version**: Bash 4 o superior en distribuciones Linux con las
herramientas nativas requeridas, usando Ubuntu 22.04 o superior como referencia
de pruebas. Windows 10, Windows 11 o Windows Server 2019 o superior con Windows
PowerShell 5.1 de 64 bits.

**Primary Dependencies**: Mecanismos y utilidades nativos. Candidatos Linux:
procfs, GNU coreutils/findutils, util-linux y shadow-utils. Candidatos Windows:
módulos integrados de PowerShell y proveedores CIM/WMI locales. No instalar
herramientas automáticamente; comprobar disponibilidad e informar si faltan.

**Storage**: Sin base de datos ni estado persistente administrado por la
aplicación. Los backups y catálogos serán archivos en el dispositivo extraíble
seleccionado. El catálogo será CSV UTF-8 en la raíz del backup, con rutas
relativas y fechas ISO 8601 UTC.

**Testing**: Validaciones sintácticas propias de cada plataforma y pruebas
independientes de unidad/aceptación con fixtures temporales, sin framework
externo obligatorio. Las pruebas de integración se ejecutan en el sistema
operativo correspondiente.

**Target Platform**: Distribuciones Linux con Bash 4 o superior y las
herramientas nativas requeridas; Ubuntu 22.04 o superior es la referencia de
pruebas. Windows 10, Windows 11 y Windows Server 2019 o superior con Windows
PowerShell 5.1 de 64 bits.

**Project Type**: Dos aplicaciones locales e interactivas de terminal.

**Performance Goals**: No se establece un objetivo temporal ni un límite de
tamaño para F03. Debe recorrer todos los archivos elegibles y accesibles de la
ubicación solicitada y devolver como máximo diez resultados.

**Constraints**: Mantener las cinco funcionalidades, unidades en bytes, backups
seguros, mecanismos nativos, módulos independientes y equivalencia funcional.
No añadir dependencias externas, bases de datos, interfaces gráficas, APIs,
servicios ni código ejecutable compartido.

**Scale/Scope**: Un equipo local por ejecución; cuentas locales,
almacenamiento conectado, una ubicación elegida por el usuario, memoria/swap
local y destino de backup extraíble. La administración remota queda fuera de
alcance.

## Constitution Check

**Gate previo al diseño: PASS**

- **Equivalencia multiplataforma**: ambas aplicaciones implementan los mismos
  cinco contratos y estados; cada lectura nativa se normaliza sin asumir que
  los comandos de origen tengan semántica idéntica.
- **Modularidad y separación**: puntos de entrada, menús, cinco módulos,
  utilidades de validación/formato/errores y acceso al sistema separados.
- **Compatibilidad nativa y dependencias mínimas**: solo mecanismos y
  utilidades disponibles en los sistemas compatibles; sin base de datos,
  interfaz gráfica, servicio web/API, servicio externo, framework o código
  ejecutable compartido.
- **Validación y errores**: validar entradas y dispositivos; informar estados
  parciales/no disponibles/fallidos y volver al menú tras un error.
- **Seguridad de backups**: validar origen y destino extraíble, comprobar
  conflictos antes de copiar, no sobrescribir, informar resultados parciales y
  verificar operativamente copia y catálogo.
- **Calidad y documentación**: probar cada capacidad en su plataforma y
  documentar instalación, ejecución, comportamiento, pruebas y limitaciones.

No se requiere excepción constitucional. Revaluar el gate después del diseño;
cualquier dependencia o almacenamiento persistente adicional debe rechazarse
o requerir una enmienda constitucional antes de implementarse.

## Project Structure

El repositorio ya contiene los directorios vacíos `bash/`, `powershell/` y
`docs/`. Se propone conservarlos y usar esta estructura:

```text
bash/
├── main.sh
├── menu/
│   └── menu.sh
├── modules/
│   ├── users.sh
│   ├── storage.sh
│   ├── file_analyzer.sh
│   ├── memory.sh
│   └── backup.sh
├── os/
│   ├── users.sh
│   ├── storage.sh
│   ├── file_analyzer.sh
│   ├── memory.sh
│   └── backup.sh
└── utils/
    ├── validation.sh
    ├── formatting.sh
    └── errors.sh

powershell/
├── main.ps1
├── menu/
│   └── Menu.ps1
├── modules/
│   ├── Users.ps1
│   ├── Storage.ps1
│   ├── FileAnalyzer.ps1
│   ├── Memory.ps1
│   └── Backup.ps1
├── os/
│   ├── Users.ps1
│   ├── Storage.ps1
│   ├── FileAnalyzer.ps1
│   ├── Memory.ps1
│   └── Backup.ps1
└── utils/
    ├── Validation.ps1
    ├── Formatting.ps1
    └── Errors.ps1

tests/
├── bash/
│   ├── unit/
│   └── integration/
└── powershell/
    ├── unit/
    └── integration/

docs/
├── architecture.md
├── installation.md
├── usage.md
├── testing.md
└── platform-limitations.md

specs/001-datacenter-administration/
├── plan.md
├── research.md
├── data-model.md
├── quickstart.md
└── contracts/
    ├── terminal-contract.md
    └── parity-matrix.md
```

**Structure Decision**: Mantener separadas por completo las implementaciones
Bash y PowerShell. Solo se comparte el contrato de comportamiento; cada
plataforma mantiene su presentación, reglas, lectores/adaptadores del SO y
pruebas. Se añade `os/` a la propuesta para cumplir la separación
constitucional entre lógica de negocio y acceso al sistema operativo. Las
pruebas se mantienen fuera de ambas aplicaciones.

## Architecture and Module Responsibilities

El flujo lógico de cada aplicación será:

`punto de entrada → menú/presentación → módulo funcional → acceso a plataforma`

La capa de utilidades valida entradas, normaliza valores y estados, y da
formato a los mensajes. Los módulos funcionales devuelven resultados
estructurados a presentación; solo presentación los imprime y controla la
siguiente selección. El menú no consulta registros del sistema ni ejecuta
operaciones de archivos.

| Módulo | Responsabilidad |
|---|---|
| `main` | Cargar módulos, iniciar el menú y contener la recuperación de nivel superior. |
| `menu` | Presentar cinco opciones y salida; validar y despachar la selección; volver tras éxito o error. |
| `Users` | Enumerar usuarios locales y normalizar estados de último login. |
| `Storage` | Enumerar filesystems/volúmenes y normalizar bytes y errores por dispositivo. |
| `FileAnalyzer` | Validar una ruta, recorrer archivos accesibles, mantener los diez mayores e informar análisis parcial. |
| `Memory` | Normalizar memoria física disponible y uso de swap/pagefile a bytes y porcentaje. |
| `Backup` | Validar origen/destino extraíble, detectar conflictos, copiar, crear catálogo e informar estado. |
| `Validation` | Validar selecciones, rutas, relación origen/destino y elegibilidad del dispositivo. |
| `Formatting` | Normalizar números, fechas, etiquetas y presentación al contrato común. |
| `Errors` | Convertir fallos de plataforma en estados explícitos sin ocultar detalles diagnósticos necesarios. |

### Execution Flow

1. El punto de entrada carga módulos e inicia el menú.
2. El menú valida la selección y despacha una sola capacidad.
3. La capacidad valida entradas, obtiene datos mediante su adaptador de
   plataforma y devuelve un resultado con estado.
4. Presentación muestra el resultado. Si ocurre un error, informa al usuario y
   vuelve al menú; solo la opción de salida termina la aplicación.
5. Backup valida endpoints y conflictos antes de copiar. Luego cataloga los
   archivos copiados correctamente y solo informa éxito completo si terminaron
   la copia y la generación del catálogo.

### Native Platform Mechanisms

| Capacidad | Candidato Linux/Bash | Candidato Windows/PowerShell | Límite semántico |
|---|---|---|---|
| F01 Usuarios | Enumerar cuentas locales en `/etc/passwd`; consultar mediante la interfaz nativa disponible (`lastlog`/`lastlog2`) el historial mantenido por el SO, sin crear ni administrar su almacén. | `Get-LocalUser` para cuentas locales; aceptar el campo de último login o una fuente CIM local solo si se verifica la asociación con la cuenta y los permisos. | Normalizar a timestamp ISO 8601 UTC, `never` o `unavailable`; no inferir `never` si falta una lectura confiable. |
| F02 Almacenamiento | `lsblk`/`findmnt` para identificar dispositivos y montajes; `df` en bytes para filesystems montados. Para dispositivo conectado sin filesystem montado, mostrar solo campos conocidos y espacio libre no disponible. | `Win32_DiskDrive` para identificar discos físicos y `Win32_LogicalDisk` para capacidad/espacio libre de volúmenes lógicos; relacionarlos cuando sea posible. Para dispositivo sin volumen, mostrar espacio libre no disponible. | El resultado con capacidad/libre es un filesystem/volumen lógico; disco físico y volumen no son equivalentes. No inventar espacio libre para dispositivos no montados o sin volumen. |
| F03 Archivos mayores | Recorrido nativo `find` y metadatos de archivo en flujo seguro para nombres; mantener diez candidatos principales. | `Get-ChildItem -File -Recurse`, tamaños de archivo, ordenamiento y captura explícita de errores de acceso. | Incluir archivos ocultos; omitir enlaces/reparse points sin seguirlos, informar el conteo y marcar resultado parcial. |
| F04 Memoria/swap | Leer `/proc/meminfo`; usar `MemAvailable`, `SwapTotal` y `SwapFree` si están presentes. | Datos locales de memoria y uso/capacidad de pagefile vía rendimiento/CIM; convertir KB/MB documentados a bytes. | La contabilidad de pagefile no es idéntica a swap Linux. Informar la medida nativa bajo el significado acordado, sin equiparar contadores sin fundamento. |
| F05 Backup | Identificar USB/medio extraíble montado por metadatos nativos de transporte/ascendencia y relación con el volumen; rechazar identidad ambigua. Copiar con `cp` nativo y catalogar archivos copiados. | Relacionar el volumen con el dispositivo físico mediante metadatos nativos; aceptar unidades marcadas como fijas solo si se confirma confiablemente que son USB/extraíbles; rechazar identidad ambigua. Copiar con mecanismos nativos. | Incluir archivos ocultos; omitir enlaces/reparse points sin seguirlos y marcar resultado parcial. No tratar una ruta escribible como evidencia de USB. |

Los comandos son candidatos; no se garantiza que todas las distribuciones Linux
incluyan las mismas versiones o columnas. Usar salida explícita o legible por
máquina cuando exista; no analizar tablas predeterminadas ni mensajes
localizados. Comprobar comandos, proveedores y campos en ejecución e informar
datos no disponibles en vez de inventar resultados.

El origen de login Linux puede depender de la utilidad de contabilización de
cuentas de la distribución. Se permite consultar mediante una interfaz nativa
el almacén mantenido por el SO; la aplicación no lo crea ni administra. Si el
origen no está disponible o no permite asociar con confianza la lectura a una
cuenta, se informa `unavailable`.

## Validation and Error Strategy

- Validar opciones del menú, rutas, directorio origen, identidad/montaje del
  dispositivo y permisos de escritura antes de operar.
- Verificar la identidad USB/extraíble con metadatos nativos y una relación
  confiable entre volumen y dispositivo; rechazar el destino si esa identidad
  no se puede confirmar.
- Detectar si el destino está dentro del origen o podría incorporar su propia
  salida recursivamente; rechazarlo antes de copiar.
- Comprobar conflictos de destino antes de escribir y detenerse si un archivo
  existente sería reemplazado. Mantener también una operación de escritura
  que no sobrescriba para reducir riesgos de carrera tras la comprobación.
- En consultas, conservar los registros correctos cuando otro registro o
  dispositivo no esté disponible; distinguir resultado parcial de vacío.
- En F03, capturar errores de recorrido/metadatos, devolver archivos legibles y
  marcar análisis parcial. Incluir ocultos, contar y omitir enlaces/reparse
  points. Limitar candidatos almacenados a diez cuando sea posible, sin
  afirmar que terminó el recorrido anticipadamente.
- En F05, distinguir validación, error de copia, error de catálogo, resultado
  parcial y completo; contar enlaces/reparse points omitidos y marcar el
  resultado parcial. No convertir errores nativos en respuestas de éxito.
- Usar una frontera de recuperación de nivel superior por aplicación para
  volver al menú; no ocultar errores con capturas generales y silenciosas.

## Test Strategy

- **Unidad**: Probar normalización, conversión a bytes, porcentaje de swap,
  asignación de estados, orden y detección de conflictos con entradas fijas.
- **Integración de módulo**: Probar cada capacidad con fixtures locales
  controlados y proveedores nativos de su plataforma.
- **Aceptación**: Cubrir todos los escenarios de `spec.md`: resultados vacíos,
  login nunca/no disponible, archivos inaccesibles, ausencia de swap,
  recorrido parcial, destino USB inválido, conflictos y falta de espacio.
- **Recuperación del menú**: Simular selección inválida y error en una
  capacidad; comprobar que otra selección sigue disponible y salida termina.
- **Integridad del backup**: Comparar nombres y contenidos tras la copia y
  verificar una entrada de catálogo por cada archivo copiado; comprobar que
  preflight de conflicto no altera datos existentes.
- **Salida común**: Mensajes en español; cantidades de bytes como enteros
  decimales sin separadores localizados; porcentajes con dos decimales y
  timestamps conocidos de login en ISO 8601 UTC.
- **Paridad**: Ejecutar los mismos fixtures abstractos y assertions por
  separado en Linux y Windows; comparar campos, estados, unidades, orden y
  significado, permitiendo diferencias de rutas/formato propias del SO.
- No se exige framework externo. Usar validadores sintácticos y scripts
  autocontenidos; cualquier herramienta opcional de lint no será dependencia
  de ejecución.

## Functional Equivalence and Traceability

`contracts/parity-matrix.md` es el mapa canónico de aceptación entre
plataformas. Define campos, unidades, significados de estados y pruebas. Los
lectores de cada plataforma se traducen a ese contrato; no se llaman entre sí
ni suponen que dos campos nativos homónimos signifiquen lo mismo.

| Requisito | Cobertura de diseño |
|---|---|
| FR-001–002 | Contrato equivalente de menú, despacho, recuperación y salida. |
| FR-003 | Módulo Users y entidad `LocalUserLogin`. |
| FR-004–005 | Módulo Storage con estado independiente por volumen. |
| FR-006–008 | FileAnalyzer, resultado de recorrido y estado parcial. |
| FR-009–010 | Módulo Memory, conversión a bytes y porcentaje N/A sin swap. |
| FR-011–013 | Validación/copia/catálogo Backup, preflight y estados de resultado. |
| FR-014–015 | Utilidades de validación/errores y contrato de mensajes. |
| NFR-001–005 | Implementaciones nativas separadas, matriz de pruebas, sin servicios/almacenamiento añadido y documentación. |
| BR-001–010 | Reglas de entidades y validación en `data-model.md` y pruebas de aceptación. |

**Gate posterior al diseño: PASS**. El diseño mantiene lecturas del SO en
adaptadores específicos, comparte solo el contrato de comportamiento, no agrega
almacenamiento administrado por la aplicación y vincula todos los requisitos
funcionales con módulos y verificaciones.

## Decisions and Technical Verification

### Decisiones del plan

- Normalizar cantidades como bytes enteros al salir del adaptador; calcular
  porcentaje de swap con valores normalizados. Si la capacidad total es cero,
  porcentaje “no aplicable”.
- Usar `MemAvailable` Linux y memoria disponible Windows como significado
  común candidato fijado en la especificación. Registrar la fuente y sus
  límites; no sustituir por “RAM sin uso”.
- No sobrescribir ni fusionar con archivos de destino conflictivos. Rechazar
  un destino dentro del árbol origen.
- Tratar accesos fallidos como resultados parciales y conservar lecturas
  correctas.
- Incluir archivos ocultos en F03/F05; omitir sin seguir enlaces simbólicos y
  puntos de reanálisis, informar el conteo y marcar parcial si los hay.
- Usar solo mecanismos nativos; no compartir código ejecutable ni administrar
  una base de datos del proyecto.

### Decisiones aprobadas y verificaciones técnicas

- **Aprobación y alcance**: la especificación y este plan están aprobados como
  base de implementación.
- **Compatibilidad**: Bash 4 o superior en Linux con las herramientas nativas
  requeridas, con Ubuntu 22.04 o superior como referencia de pruebas; Windows
  10, Windows 11 o Windows Server 2019 o superior con Windows PowerShell 5.1
  de 64 bits.
- **Último login**: consultar interfaces nativas y permitir el uso del almacén
  de historial mantenido por el SO, sin que la aplicación lo cree o administre.
  Windows requiere verificar asociación de cuenta y permisos; si no hay una
  lectura confiable, informar `unavailable`.
- **USB/extraíble**: exigir metadatos nativos y relación confiable entre
  volumen y dispositivo; rechazar identificaciones ambiguas.
- **Presentación y F03**: mensajes en español, bytes decimales sin separadores,
  porcentajes con dos decimales, login conocido en ISO 8601 UTC. F03 recorre
  todos los archivos elegibles; no tiene límite de tamaño ni objetivo temporal
  y devuelve como máximo diez resultados.
- **Verificaciones fundacionales antes de implementar**: después de preparar
  los runners de prueba, verificar en cada plataforma la disponibilidad de
  `lastlog`/`lastlog2`, la asociación Windows entre cuenta y último login, el
  inventario de dispositivos sin volumen y la detección de medios extraíbles
  reales. Registrar los resultados en `docs/platform-limitations.md`. T015/T016
  son gates para F01/F02 de su plataforma; T017/T018 deben confirmar
  positivamente la relación medio-volumen antes de implementar F05 en esa
  plataforma. Si no se confirma, F05 queda bloqueada allí. Estas comprobaciones
  validan fuentes nativas; no reabren las decisiones funcionales aprobadas.

## Recommended Implementation Order

1. Preparar la estructura y los puntos de entrada de ambas aplicaciones
   (T001–T004).
2. Construir las utilidades compartidas por plataforma, los menús y los runners
   de pruebas (T005–T014).
3. Ejecutar los probes nativos después de disponer de sus runners: Linux
   (T015, T017) y Windows (T016, T018); consolidar los resultados en
   `docs/platform-limitations.md` (T019). Completar esta fase antes de iniciar
   las historias de usuario.
4. Escribir primero las pruebas de cada historia y después implementar sus
   módulos. F01/F02 requieren el probe de su plataforma (T015 o T016); F05
   requiere la confirmación positiva del USB correspondiente (T017 o T018).
   F03 y F04 no tienen una dependencia técnica directa de esos probes.
5. Ejecutar las pruebas de integración y aceptación, incluida la matriz de
   paridad, después de completar las cinco historias (T052–T057).
6. Completar la documentación de arquitectura, instalación, uso y limitaciones,
   y la validación final del repositorio (T058–T063).

## Complexity Tracking

No se identifican incumplimientos constitucionales ni complejidad
arquitectónica injustificada.
