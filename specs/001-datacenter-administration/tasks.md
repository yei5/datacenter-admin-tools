---

description: "Tareas de implementación de datacenter-admin-tools"
---

# Tasks: Administración de Data Center

**Input**: Documentos de diseño en `specs/001-datacenter-administration/`

**Prerequisites**: `plan.md`, `spec.md`, `research.md`, `data-model.md` y `contracts/`

**Tests**: Se incluyen tareas de pruebas porque el pedido exige pruebas unitarias, funcionales, de integración y de paridad. Se usarán scripts autocontenidos y fixtures, sin framework externo obligatorio.

**Organization**: Las tareas se agrupan por historia de usuario para permitir implementación y verificación independiente. Cada historia separa los archivos Bash, PowerShell y pruebas.

## Format: `[ID] [P?] [Story] Description`

- **[P]**: La tarea puede ejecutarse en paralelo con tareas de archivos distintos y sin dependencias pendientes.
- **[Story]**: Historia de usuario relacionada (`US1`–`US5`); no se usa en Setup, Foundational ni Polish.
- Cada descripción indica la ruta de los archivos afectados y los requisitos cubiertos.

## Path Conventions

- Aplicación Bash: `bash/`; pruebas: `tests/bash/`.
- Aplicación PowerShell: `powershell/`; pruebas: `tests/powershell/`.
- Documentación del proyecto: `docs/` y `README.md` en la raíz.

---

## Phase 1: Setup

**Purpose**: Preparar la estructura y los puntos de entrada independientes de ambas aplicaciones.

- [X] T001 [P] Crear y verificar `bash/menu/`, `bash/modules/`, `bash/os/`, `bash/utils/`, `tests/bash/unit/` y `tests/bash/integration/` según `plan.md`.
- [X] T002 [P] Crear y verificar `powershell/menu/`, `powershell/modules/`, `powershell/os/`, `powershell/utils/`, `tests/powershell/unit/` y `tests/powershell/integration/` según `plan.md`.
- [X] T003 [P] Crear `bash/main.sh` para resolver las rutas relativas al propio script, cargar utilidades, adaptadores, módulos y menú, e iniciar la aplicación sin incluir lógica funcional (FR-001–002).
- [X] T004 [P] Crear `powershell/main.ps1` para cargar utilidades, adaptadores, módulos y menú desde la ruta del script, e iniciar la aplicación sin incluir lógica funcional (FR-001–002).

---

## Phase 2: Foundational

**Purpose**: Preparar la base compartida y completar, antes de las historias, las verificaciones nativas que habilitan F01, F02 y F05.

- [X] T005 [P] Implementar `bash/utils/validation.sh` para validar selección de menú, rutas existentes/accesibles, directorios de origen y relación entre origen y destino, devolviendo errores explícitos (FR-006, FR-011, FR-014, BR-008, BR-010).
- [X] T006 [P] Implementar `bash/utils/formatting.sh` para presentar mensajes en español, bytes como enteros decimales sin separadores localizados, porcentajes con dos decimales y login en ISO 8601 UTC; representar estados sin reemplazar datos ausentes por cero (FR-003–015, NFR-002–003).
- [X] T007 [P] Implementar `bash/utils/errors.sh` para informar validación fallida, dato no disponible, resultado parcial y fallo sin terminar la aplicación (FR-005, FR-008, FR-013, FR-015).
- [X] T008 [P] Implementar `powershell/utils/Validation.ps1` para validar selección de menú, rutas existentes/accesibles, directorios de origen y relación entre origen y destino, devolviendo errores explícitos (FR-006, FR-011, FR-014, BR-008, BR-010).
- [X] T009 [P] Implementar `powershell/utils/Formatting.ps1` para presentar mensajes en español, bytes como enteros decimales sin separadores localizados, porcentajes con dos decimales y login en ISO 8601 UTC; representar estados sin reemplazar datos ausentes por cero (FR-003–015, NFR-002–003).
- [X] T010 [P] Implementar `powershell/utils/Errors.ps1` para informar validación fallida, dato no disponible, resultado parcial y fallo sin terminar la aplicación (FR-005, FR-008, FR-013, FR-015).
- [X] T011 [P] Implementar `bash/menu/menu.sh` con cinco opciones funcionales, salida explícita, validación de selección, despacho a módulos y retorno al menú después de éxito o error (FR-001–002).
- [X] T012 [P] Implementar `powershell/menu/Menu.ps1` con cinco opciones funcionales, salida explícita, validación de selección, despacho a módulos y retorno al menú después de éxito o error (FR-001–002).
- [X] T013 [P] Crear `tests/bash/run-tests.sh` para ejecutar los scripts de `tests/bash/unit/` e `tests/bash/integration/`, propagar fallos con código distinto de éxito y no requerir dependencias externas (NFR-004–005).
- [X] T014 [P] Crear `tests/powershell/Run-Tests.ps1` para ejecutar las pruebas de `tests/powershell/unit/` y `tests/powershell/integration/`, propagar fallos y no requerir dependencias externas (NFR-004–005).
- [X] T015 [P] Crear `tests/bash/integration/test-native-sources.sh` después de T013 para verificar en Linux las fuentes nativas definidas en `specs/001-datacenter-administration/research.md` para cuentas/último login y dispositivos/filesystems/capacidad/libre; distinguir login nunca realizado de fuente no disponible y comprobar el caso de dispositivo conectado sin filesystem (FR-003–005, BR-001–002).
- [X] T016 [P] Crear `tests/powershell/integration/Test-NativeSources.ps1` después de T014 para verificar en Windows las fuentes nativas definidas en `specs/001-datacenter-administration/research.md` para cuentas/último login y discos/volúmenes/capacidad/libre; comprobar asociación confiable de login y el caso de dispositivo sin volumen (FR-003–005, BR-001–002).
- [X] T017 [P] Crear `tests/bash/integration/test-usb-detection.sh` después de T013 para verificar únicamente los metadatos nativos de Linux que identifican el medio extraíble y la relación entre el dispositivo y el volumen; probar con un USB dedicado y registrar como no verificable una identidad ambigua o incompleta. Si no se confirma positivamente la relación, marcar el gate como bloqueado y no iniciar F05 de Bash (FR-011, BR-008).
- [X] T018 [P] Crear `tests/powershell/integration/Test-UsbDetection.ps1` después de T014 para verificar únicamente los metadatos nativos de Windows que identifican el medio extraíble y la relación entre el dispositivo y el volumen; probar con un USB dedicado y registrar como no verificable una identidad ambigua o incompleta. Si no se confirma positivamente la relación, marcar el gate como bloqueado y no iniciar F05 de PowerShell (FR-011, BR-008).
- [X] T019 Crear `docs/platform-limitations.md` después de T015–T018 y consolidar sus resultados, indicando sistema/versión probados, fuentes nativas verificadas, campos disponibles y limitaciones de login, almacenamiento y USB; dejar como bloqueada cualquier verificación no ejecutada (NFR-001–003, NFR-005).

**Checkpoint**: T005–T014 preparan utilidades, menús y runners; T015–T019 completan los probes y documentan sus resultados. La Phase 2 debe completarse antes de iniciar las historias; además, los probes positivos requeridos son gates explícitos para implementar las funciones dependientes.

---

## Phase 3: User Story 1 - Consultar usuarios locales (Priority: P1) 🎯 MVP

**Goal**: Consultar cuentas locales y distinguir último login conocido, nunca realizado o no disponible.

**Independent Test**: En ambas plataformas, probar datos conocidos, una cuenta sin historial y una lectura no disponible; comprobar que las demás cuentas se conservan y los estados no se confunden.

### Tests for User Story 1

- [X] T020 [P] [US1] Crear `tests/bash/unit/test-users.sh` con fixtures para login conocido, nunca realizado, dato no disponible y fallo individual que no suprima otras cuentas (FR-003, BR-001–002, NFR-004).
- [X] T021 [P] [US1] Crear `tests/powershell/unit/Test-Users.ps1` con fixtures para login conocido, nunca realizado, dato no disponible y fallo individual que no suprima otras cuentas (FR-003, BR-001–002, NFR-004).

### Implementation for User Story 1

- [X] T022 [P] [US1] Implementar `bash/os/users.sh` después de T015 y las pruebas T020 para enumerar cuentas locales y obtener el último login mediante una interfaz nativa según la política de `specs/001-datacenter-administration/research.md`; devolver explícitamente datos no disponibles si la lectura no es confiable (FR-003, BR-001–002).
- [X] T023 [P] [US1] Implementar `bash/modules/users.sh` después de T022 y de las pruebas T020 para normalizar cada registro a `name`, `last_login_state` (`known`, `never` o `unavailable`) y fecha cuando sea conocida, sin descartar otras cuentas por un fallo individual (FR-003, BR-001–002).
- [X] T024 [P] [US1] Implementar `powershell/os/Users.ps1` después de T016 y las pruebas T021 para enumerar cuentas locales y obtener el último login mediante una fuente Windows cuya asociación y permisos sean confiables según `specs/001-datacenter-administration/research.md`; devolver explícitamente datos no disponibles en caso contrario (FR-003, BR-001–002).
- [X] T025 [P] [US1] Implementar `powershell/modules/Users.ps1` después de T024 y de las pruebas T021 para normalizar cada registro a `name`, `last_login_state` (`known`, `never` o `unavailable`) y fecha cuando sea conocida, sin descartar otras cuentas por un fallo individual (FR-003, BR-001–002).

**Checkpoint**: F01 se puede verificar por separado en Linux y Windows con estados de login diferenciados.

---

## Phase 4: User Story 2 - Consultar filesystems y volúmenes (Priority: P1)

**Goal**: Enumerar filesystems/volúmenes consultables e informar capacidad y espacio libre en bytes sin perder resultados independientes.

**Independent Test**: Comparar identificadores, capacidad total y bytes libres de volúmenes disponibles; introducir o simular un volumen no consultable y comprobar que el resto permanece visible.

### Tests for User Story 2

- [X] T026 [P] [US2] Crear `tests/bash/unit/test-storage.sh` con fixtures de volúmenes montados, dispositivo conectado no montado, resultado vacío y fallo de un dispositivo; verificar bytes, espacio no disponible y conservación de otros resultados (FR-004–005, NFR-004).
- [X] T027 [P] [US2] Crear `tests/powershell/unit/Test-Storage.ps1` con fixtures de volúmenes accesibles, dispositivo conectado no consultable, resultado vacío y fallo de un dispositivo; verificar bytes, espacio no disponible y conservación de otros resultados (FR-004–005, NFR-004).

### Implementation for User Story 2

- [X] T028 [P] [US2] Implementar `bash/os/storage.sh` después de T015 y las pruebas T026 para enumerar filesystems montados y dispositivos conectados no montados; obtener los campos disponibles en bytes, indicar espacio libre no disponible cuando corresponda y aislar errores por dispositivo (FR-004–005).
- [X] T029 [P] [US2] Implementar `bash/modules/storage.sh` después de T028 y de las pruebas T026 para normalizar cada volumen a identificador, bytes enteros no negativos y estado por volumen; no sustituir capacidad desconocida por cero (FR-004–005, NFR-002).
- [X] T030 [P] [US2] Implementar `powershell/os/Storage.ps1` después de T016 y las pruebas T027 para enumerar volúmenes lógicos y dispositivos conectados no consultables; obtener los campos disponibles en bytes, indicar espacio libre no disponible cuando corresponda y aislar errores por dispositivo (FR-004–005).
- [X] T031 [P] [US2] Implementar `powershell/modules/Storage.ps1` después de T030 y de las pruebas T027 para normalizar cada volumen a identificador, bytes enteros no negativos y estado por volumen; no sustituir capacidad desconocida por cero (FR-004–005, NFR-002).

**Checkpoint**: F02 distingue volúmenes completos, no disponibles y vacíos, con bytes consistentes.

---

## Phase 5: User Story 3 - Encontrar los archivos más grandes (Priority: P1)

**Goal**: Analizar una ubicación accesible y mostrar como máximo diez archivos elegibles, ordenados por tamaño descendente.

**Independent Test**: En ambas plataformas, probar árbol vacío, menos de diez archivos, más de diez, archivos ocultos, enlaces omitidos, ruta inválida y recorrido parcialmente inaccesible; verificar límite, orden, bytes, rutas y estado.

### Tests for User Story 3

- [X] T032 [P] [US3] Crear `tests/bash/unit/test-file-analyzer.sh` con fixtures de cero, menos de diez y más de diez archivos y una enumeración controlada donde un archivo de mayor tamaño se emita al final; verificar que se recorra la secuencia completa, que ese archivo aparezca y que se seleccionen correctamente los diez mayores en orden descendente, además de nombre, ruta completa, bytes, ocultos, enlaces contados y estados de ruta inaccesible/recorrido parcial (FR-006–008, BR-003, NFR-004).
- [X] T033 [P] [US3] Crear `tests/powershell/unit/Test-FileAnalyzer.ps1` con fixtures de cero, menos de diez y más de diez archivos y una enumeración controlada donde un archivo de mayor tamaño se emita al final; verificar que se recorra la secuencia completa, que ese archivo aparezca y que se seleccionen correctamente los diez mayores en orden descendente, además de nombre, ruta completa, bytes, ocultos, puntos de reanálisis contados y estados de ruta inaccesible/recorrido parcial (FR-006–008, BR-003, NFR-004).

### Implementation for User Story 3

- [X] T034 [P] [US3] Implementar `bash/os/file_analyzer.sh` después de las pruebas T032 para recorrer la ubicación completa, obtener archivos regulares con nombre, rutas completa/relativa y tamaño en bytes, incluir ocultos, contar y omitir enlaces simbólicos sin seguirlos, y conservar errores de recorrido (FR-006–008, BR-003).
- [X] T035 [P] [US3] Implementar `bash/modules/file_analyzer.sh` después de T034 para validar la ubicación y devolver como máximo diez archivos ordenados por tamaño descendente; distinguir `empty`, `partial` y `failed`, incluyendo omisiones y errores (FR-006–008, BR-003).
- [X] T036 [P] [US3] Implementar `powershell/os/FileAnalyzer.ps1` después de las pruebas T033 para recorrer la ubicación completa, obtener archivos regulares con nombre, rutas completa/relativa y tamaño en bytes, incluir ocultos, contar y omitir puntos de reanálisis sin seguirlos, y conservar errores de recorrido (FR-006–008, BR-003).
- [X] T037 [P] [US3] Implementar `powershell/modules/FileAnalyzer.ps1` después de T036 para validar la ubicación y devolver como máximo diez archivos ordenados por tamaño descendente; distinguir `empty`, `partial` y `failed`, incluyendo omisiones y errores (FR-006–008, BR-003).

**Checkpoint**: F03 cumple el límite de diez, el orden, la validación de ubicación y el estado parcial ante errores u omisiones.

---

## Phase 6: User Story 4 - Consultar memoria y swap (Priority: P1)

**Goal**: Mostrar memoria física disponible, swap/pagefile usado en bytes y porcentaje, sin división por cero ni datos inventados.

**Independent Test**: Probar valores conocidos con y sin swap; comprobar conversión a bytes, cálculo `used / total × 100`, porcentaje no aplicable con capacidad cero y reporte de datos faltantes.

### Tests for User Story 4

- [X] T038 [P] [US4] Crear `tests/bash/unit/test-memory.sh` para verificar bytes, porcentaje conocido, ausencia de swap, datos no disponibles y valores inconsistentes (FR-009–010, BR-004–005, NFR-004).
- [X] T039 [P] [US4] Crear `tests/powershell/unit/Test-Memory.ps1` para verificar conversión a bytes, porcentaje conocido, pagefile ausente, datos no disponibles y valores inconsistentes (FR-009–010, BR-004–005, NFR-004).

### Implementation for User Story 4

- [X] T040 [P] [US4] Implementar `bash/os/memory.sh` después de las pruebas T038 para leer memoria física disponible y total/libre de swap de la fuente aprobada, normalizando cantidades a bytes y señalando datos ausentes (FR-009–010, BR-004–005).
- [X] T041 [P] [US4] Implementar `bash/modules/memory.sh` después de T040 para calcular swap usado y porcentaje desde valores enteros en bytes; con total cero devolver porcentaje no aplicable, y rechazar valores negativos o inconsistentes sin sustituirlos por cero (FR-009–010, BR-004–005).
- [X] T042 [P] [US4] Implementar `powershell/os/Memory.ps1` después de las pruebas T039 para leer memoria física disponible y total/uso de pagefile de las fuentes aprobadas, convertir cantidades a bytes y señalar datos ausentes (FR-009–010, BR-004–005).
- [X] T043 [P] [US4] Implementar `powershell/modules/Memory.ps1` después de T042 para calcular el porcentaje desde valores enteros en bytes; con total cero devolver porcentaje no aplicable, y rechazar valores negativos o inconsistentes sin sustituirlos por cero (FR-009–010, BR-004–005).

**Checkpoint**: F04 produce unidades coherentes y maneja ausencia de swap sin división por cero.

---

## Phase 7: User Story 5 - Respaldar un directorio en una memoria USB (Priority: P1)

**Goal**: Copiar archivos elegibles a un dispositivo extraíble, evitar sobrescrituras y crear un catálogo asociado a los archivos copiados.

**Independent Test**: Respaldar un fixture con directorios, archivos ocultos y nombres repetidos en subdirectorios; comprobar contenido, catálogo, omisiones, destino no elegible o ambiguo rechazado antes de copiar, conflicto, destino dentro del origen y resultado parcial/fallido.

### Tests for User Story 5

- [X] T044 [P] [US5] Crear `tests/bash/unit/test-backup.sh` con fixtures para verificar igualdad de contenido copiado, correspondencia exacta archivo/entrada y encabezados CSV en orden exacto `relative_path`, `name`, `last_modified_utc`; validar bytes UTF-8 con un valor no ASCII y que la fecha ISO 8601 represente UTC (offset cero); comprobar RFC 4180: campos con coma, comilla o CRLF entrecomillados, comillas internas duplicadas y valores conservados al leer el catálogo; además, verificar ocultos, enlaces omitidos, origen/destino inválido, destino anidado, conflicto sin modificación, permisos, escritura y espacio insuficiente, y estados completo/parcial/fallido (FR-011–013, BR-006–010, NFR-004).
- [X] T045 [P] [US5] Crear `tests/powershell/unit/Test-Backup.ps1` con fixtures para verificar igualdad de contenido copiado, correspondencia exacta archivo/entrada y encabezados CSV en orden exacto `relative_path`, `name`, `last_modified_utc`; validar bytes UTF-8 con un valor no ASCII y que la fecha ISO 8601 represente UTC (offset cero); comprobar RFC 4180: campos con coma, comilla o CRLF entrecomillados, comillas internas duplicadas y valores conservados al leer el catálogo (para CRLF, usar una entrada de catálogo de prueba sin requerir un nombre de archivo no permitido por Windows); además, verificar ocultos, puntos de reanálisis omitidos, origen/destino inválido, destino anidado, conflicto sin modificación, permisos, escritura y espacio insuficiente, y estados completo/parcial/fallido (FR-011–013, BR-006–010, NFR-004).
- [X] T046 [P] [US5] Crear `tests/bash/unit/test-usb-validation.sh` con metadatos de fixture ambiguos o insuficientes para comprobar que la validación de la aplicación rechaza el destino USB antes de copiar; verificar estado de fallo/no elegible, mensaje comprensible y ausencia de archivos creados o modificados en el destino. Debe ejecutarse antes de implementar F05 Bash (FR-011, FR-013, FR-015, BR-008).
- [X] T047 [P] [US5] Crear `tests/powershell/unit/Test-UsbValidation.ps1` con metadatos de fixture ambiguos o insuficientes para comprobar que la validación de la aplicación rechaza el destino USB antes de copiar; verificar estado de fallo/no elegible, mensaje comprensible y ausencia de archivos creados o modificados en el destino. Debe ejecutarse antes de implementar F05 PowerShell (FR-011, FR-013, FR-015, BR-008).

### Implementation for User Story 5

- [X] T048 [P] [US5] Implementar `bash/os/backup.sh` después de que T017 verifique positivamente la detección/relación del medio y de las pruebas T044 y T046 para identificar el dispositivo extraíble mediante metadatos nativos según `specs/001-datacenter-administration/research.md`; rechazar identidad ambigua, copiar archivos/directorios regulares incluidos los ocultos sin seguir enlaces, evitar sobrescrituras y devolver por archivo éxitos y errores de lectura/escritura (FR-011–013, BR-007–010).
- [X] T049 [P] [US5] Implementar `bash/modules/backup.sh` después de T048 para validar origen y destino, rechazar destino dentro del origen y conflictos antes de copiar, coordinar la copia, verificar que el contenido de cada archivo copiado coincide con el origen y crear en la raíz del backup un CSV UTF-8 con `relative_path`, `name` y `last_modified_utc` ISO 8601 UTC escapados según RFC 4180; cada archivo copiado con éxito debe tener una única entrada (FR-011–013, BR-006–010).
- [X] T050 [P] [US5] Implementar `powershell/os/Backup.ps1` después de que T018 verifique positivamente la detección/relación del medio y de las pruebas T045 y T047 para identificar el dispositivo extraíble mediante metadatos nativos según `specs/001-datacenter-administration/research.md`; rechazar identidad ambigua, copiar archivos/directorios regulares incluidos los ocultos sin seguir puntos de reanálisis, evitar sobrescrituras y devolver por archivo éxitos y errores de lectura/escritura (FR-011–013, BR-007–010).
- [X] T051 [P] [US5] Implementar `powershell/modules/Backup.ps1` después de T050 para validar origen y destino, rechazar destino dentro del origen y conflictos antes de copiar, coordinar la copia, verificar que el contenido de cada archivo copiado coincide con el origen y crear en la raíz del backup un CSV UTF-8 con `relative_path`, `name` y `last_modified_utc` ISO 8601 UTC escapados según RFC 4180; cada archivo copiado con éxito debe tener una única entrada (FR-011–013, BR-006–010).

**Checkpoint**: F05 conserva los datos existentes ante conflicto, rechaza destinos anidados y solo informa éxito completo si copia y catálogo terminan sin errores ni omisiones.

---

## Phase 8: Polish & Cross-Cutting Concerns

**Purpose**: Verificar navegación integrada, aceptación, equivalencia, documentación y cumplimiento constitucional.

- [X] T052 [P] Crear `tests/bash/integration/test-menu.sh` para ejecutar el punto de entrada y comprobar las cinco opciones, selección inválida, retorno tras éxito/error y salida explícita (FR-001–002, FR-015).
- [X] T053 [P] Crear `tests/powershell/integration/Test-Menu.ps1` para ejecutar el punto de entrada y comprobar las cinco opciones, selección inválida, retorno tras éxito/error y salida explícita (FR-001–002, FR-015).
- [X] T054 [P] Crear `tests/bash/integration/test-acceptance.sh` para probar F01–F05 en Linux, incluidos errores y fixtures; ejecutar una prueba de F05 en medio extraíble dedicado o registrar explícitamente el bloqueo si no está disponible (FR-003–015, NFR-004).
- [X] T055 [P] Crear `tests/powershell/integration/Test-Acceptance.ps1` para probar F01–F05 en Windows, incluidos errores y fixtures; ejecutar una prueba de F05 en medio extraíble dedicado o registrar explícitamente el bloqueo si no está disponible (FR-003–015, NFR-004).
- [X] T056 Crear `docs/testing.md` con prerrequisitos, ejecución de los runners, escenarios normales/erróneos, fixtures, validación sintáctica y condiciones de prueba con medio extraíble, siguiendo `specs/001-datacenter-administration/quickstart.md` (NFR-004–005).
- [X] T057 Ejecutar en ambos sistemas los mismos escenarios de `specs/001-datacenter-administration/contracts/parity-matrix.md`, comparar campos, estados, unidades y significado, y registrar resultados y diferencias justificadas en `docs/testing.md` (NFR-001–004).
- [X] T058 [P] Crear `docs/architecture.md` describiendo puntos de entrada, menús, separación `modules/`/`os/`/`utils/` y responsabilidades de ambas plataformas según `plan.md` (NFR-005).
- [X] T059 [P] Crear `docs/installation.md` con las versiones y mecanismos nativos aprobados en `specs/001-datacenter-administration/plan.md`, requisitos nativos y pasos de preparación, sin instalar dependencias automáticamente (NFR-005).
- [X] T060 [P] Crear `docs/usage.md` con inicio de cada aplicación, menú, entradas esperadas, campos/estados de resultados y ejemplos de ejecución compatibles con el contrato terminal (NFR-003, NFR-005).
- [X] T061 [P] Actualizar `docs/platform-limitations.md` con las diferencias observadas durante las pruebas de aceptación para último login, volúmenes, memoria/pagefile y medios extraíbles, manteniendo explícitas las limitaciones y datos no disponibles (NFR-001–003, NFR-005).
- [X] T062 [P] Crear `README.md` en la raíz con propósito del proyecto, enlaces a arquitectura/instalación/uso/pruebas/limitaciones y comandos de ejecución Bash y PowerShell (NFR-005).
- [X] T063 Ejecutar `bash -n bash/main.sh`, el análisis sintáctico de `powershell/main.ps1`, ambos runners y la revisión de cobertura FR/NFR/BR; corregir fallos y registrar el resultado final en `docs/testing.md` (FR-001–015, NFR-001–005, BR-001–010). Bash: 10 pruebas/probes, 0 fallos; PowerShell: 10 pruebas, 0 fallos; Bash syntax y 26 scripts PowerShell parseados correctamente. Aceptación física Linux completada por separado con autorización; PowerShell registra el bloqueo por dispositivo no disponible en Windows.

**Checkpoint**: Las aplicaciones pasan aceptación por plataforma, la paridad está registrada y la documentación refleja el comportamiento implementado y sus limitaciones.

---

## Requirement Coverage

| Requisito | Tareas |
|---|---|
| FR-001–002: menú, selección, retorno y salida | T003–004, T011–012, T052–T053 |
| FR-003 y BR-001–002: usuarios y último login | T015–T016, T020–T025 |
| FR-004–005: almacenamiento | T015–T016, T026–T031 |
| FR-006–008 y BR-003: archivos mayores | T032–T037 |
| FR-009–010 y BR-004–005: memoria y swap | T038–T043 |
| FR-011–013 y BR-006–010: backup, catálogo y seguridad | T017–T019, T044–T051, T054–T055 |
| FR-014: validación de entradas | T005, T008, T011–T012, T020–T051 |
| FR-015: mensajes comprensibles y recuperación | T007, T010–T012, T052–T055 |
| NFR-001–003: paridad, unidades y estados | T006, T009, T019, T057, T061 |
| NFR-004–005: pruebas y restricciones del proyecto | T013–T014, T015–T018, T020–T055, T056–T063 |

No se detectan requisitos funcionales o no funcionales sin tareas asociadas.

---

## Dependencies & Execution Order

### Phase Dependencies

- **Setup (Phase 1)**: T001 y T002 no tienen dependencias y pueden comenzar en paralelo. T003 depende de T001; T004 depende de T002.
- **Foundational (Phase 2)**: después de Setup, T005–T014 preparan utilidades, menús y runners. T015/T017 dependen de T013; T016/T018 dependen de T014. Los cuatro probes pueden ejecutarse en paralelo una vez listos ambos runners. T019 depende de T015–T018. Completar T005–T019 habilita el inicio de las historias.
- **User Stories (Phases 3–7)**: todas dependen de Setup y de la Phase 2 completa. Además, T015/T016 son gates directos de F01/F02 en sus respectivas plataformas; T017/T018 deben confirmar positivamente la relación medio-volumen antes de F05. F03/F04 no dependen técnicamente de esos probes, aunque respetan la barrera de Phase 2. Las historias son independientes entre sí.
- **Polish (Phase 8)**: depende de las cinco historias. T057 requiere resultados de aceptación de ambas plataformas; T063 requiere pruebas y documentación terminadas.

### User Story Dependencies

- **US1 (P1)**: independiente después de Foundational; la implementación Bash requiere T015 y la PowerShell T016.
- **US2 (P1)**: independiente después de Foundational; la implementación Bash requiere T015 y la PowerShell T016.
- **US3 (P1)**: independiente después de completar Foundational; no depende directamente de los probes nativos ni de otra historia.
- **US4 (P1)**: independiente después de completar Foundational; no depende directamente de los probes nativos ni de otra historia.
- **US5 (P1)**: independiente después de Foundational; la implementación Bash requiere que T017 verifique positivamente el medio y que pasen T044/T046; la PowerShell requiere T018 positivo y que pasen T045/T047. T046/T047 prueban el rechazo de la aplicación con metadatos ambiguos; no sustituyen los probes de metadatos T017/T018. Si no se confirma la relación medio-volumen, F05 de esa plataforma queda bloqueada. La integración también debe comprobar la identificación real antes de liberar (T054–T055). No depende de otra historia.

### Within Each User Story

- Las pruebas de ambas plataformas se escriben en paralelo primero y deben fallar antes de iniciar la implementación de la historia. En US5, T017/T018 verifican metadatos nativos; T046/T047 verifican por separado el rechazo de la aplicación con fixtures ambiguos. Los adaptadores F01/F02/F05 esperan además sus gates nativos y pruebas de historia.
- Los adaptadores Bash/PowerShell pueden desarrollarse en paralelo una vez satisfechos sus gates; cada módulo depende del adaptador de su plataforma, y los módulos de ambas plataformas también pueden avanzar en paralelo.
- No se comparten archivos ejecutables entre Bash y PowerShell; la comparación se hace contra los contratos comunes.

### Parallel Opportunities

- **Setup**: T001 con T002; luego T003 con T004.
- **Foundational**: T005–T010 pueden distribuirse por archivos/plataforma; T011 con T012; T013 con T014. Después, T015 y T017 pueden correr en paralelo tras T013, y T016 y T018 en paralelo tras T014. T019 espera los cuatro probes.
- **Historias**: las fases US1–US5 pueden asignarse a responsables distintos tras Foundational. Dentro de cada fase, las tareas de adaptador Bash/PowerShell y las tareas de pruebas separadas son paralelizables.
- **Polish**: T052 con T053 y T054 con T055; T058–T062 pueden redactarse en paralelo en archivos distintos después de implementar las historias.

### Parallel Examples by User Story

| Historia | Pruebas iniciales en paralelo | Adaptadores en paralelo tras pruebas fallidas | Módulos en paralelo tras sus adaptadores |
|---|---|---|---|
| US1 | T020 y T021 | T022 (tras T015) y T024 (tras T016) | T023 y T025 |
| US2 | T026 y T027 | T028 (tras T015) y T030 (tras T016) | T029 y T031 |
| US3 | T032 y T033 | T034 y T036 | T035 y T037 |
| US4 | T038 y T039 | T040 y T042 | T041 y T043 |
| US5 | T044–T047 | T048 (tras T017, T044 y T046) y T050 (tras T018, T045 y T047) | T049 y T051 |

## Implementation Strategy

### MVP First

1. Completar Setup y toda la Phase 2 (T005–T019) antes de entrar a las historias; T015/T016 habilitan F01/F02 en su plataforma y T017/T018 habilitan F05.
2. Escribir T020–T021 y comprobar que fallan antes de implementar F01.
3. Validar F01 de forma independiente antes de continuar.
4. US1 es el primer incremento técnico; no representa una entrega completa del proyecto, que requiere las cinco funcionalidades.

### Incremental Delivery

1. Completar Setup + Foundational (T005–T019), incluidos los probes nativos y el registro de resultados, antes de iniciar cualquier historia.
2. Escribir las pruebas de cada historia, comprobar que fallan y luego implementar Bash y PowerShell según las dependencias de la tabla de paralelización.
3. Completar integración de menús, aceptación nativa y paridad.
4. Finalizar documentación y revisión constitucional antes de la entrega.

### Notes

- Cada tarea es un elemento de checklist con ID secuencial y único; `[P]` se usa solo para trabajo paralelo y `[USn]` solo dentro de una fase de historia.
- Las decisiones funcionales y técnicas aprobadas están registradas en los documentos de diseño; las fuentes nativas se verifican en T015–T018 antes de implementar las funciones dependientes y sus resultados se consolidan en T019.
- Los scripts de prueba deben devolver código de fallo cuando falle una aserción; no se agrega un framework externo.
- Las rutas de documentación y tests siguen `plan.md` y `quickstart.md`; las fuentes nativas concretas quedan sujetas a las decisiones fundacionales.
