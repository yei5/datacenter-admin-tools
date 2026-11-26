# Feature Specification: Administración de Data Center

**Feature Branch**: `001-datacenter-administration`

**Created**: 2026-12-01

**Status**: Approved

**Approved**: 2026-12-01

**Input**: Definición funcional de cinco consultas y operaciones administrativas para equipos Linux y Windows.

## Clarifications

### Session 2026-12-01

- Q: ¿Cómo deben tratarse los archivos ocultos y los enlaces simbólicos o puntos de reanálisis al analizar y respaldar una carpeta? → A: Incluir archivos ocultos; omitir enlaces simbólicos y puntos de reanálisis sin seguirlos, e informar cuántos se omitieron.
- Q: ¿Qué formato común debe usar el catálogo del backup para registrar la ruta, el nombre y la fecha de modificación de cada archivo? → A: CSV UTF-8 con campos `relative_path`, `name` y `last_modified_utc`, fechas ISO 8601 UTC y archivo en la raíz del backup.
- Q: ¿Qué debe hacer el backup si la ruta de destino está dentro del directorio de origen? → A: Rechazar antes de copiar si el destino está dentro del origen.
- Q: ¿Qué aprobación otorgas a la especificación funcional y al plan actuales para que sirvan de base a la implementación? → A: La respuesta inicial fue no aprobar todavía; posteriormente, el usuario aprobó formalmente la especificación y el plan actualizados como base de implementación el 2026-12-01.
- Q: ¿Qué versiones mínimas deben quedar garantizadas como plataformas objetivo? → A: Bash 4 o superior en distribuciones Linux con las herramientas nativas requeridas, usando Ubuntu 22.04 o superior como referencia de pruebas; Windows 10, Windows 11 o Windows Server 2019 o superior con Windows PowerShell 5.1 de 64 bits.
- Q: ¿Qué política de fuentes de último login debe quedar aprobada para que F01 distinga datos conocidos, nunca realizados y no disponibles en ambas plataformas? → A: Usar interfaces nativas disponibles, permitiendo consultar el almacén que mantiene el sistema operativo sin que la aplicación lo cree o administre; en Windows, aceptar una fuente solo tras verificar la asociación con la cuenta y los permisos; si no hay una lectura confiable, informar `unavailable`.
- Q: ¿Qué evidencia debe aceptar la aplicación para confirmar que el destino del backup es una memoria USB o un dispositivo extraíble? → A: Verificar metadatos nativos y una relación confiable entre volumen y dispositivo; si la relación o el tipo no se pueden confirmar, rechazar el destino.
- Q: ¿Qué contrato común de presentación y alcance de F03 apruebas para ambas aplicaciones? → A: Mensajes en español; bytes como enteros decimales sin separadores localizados; porcentajes con dos decimales; fechas conocidas de login en ISO 8601 UTC; F03 sin límite de tamaño ni objetivo temporal, recorriendo todos los archivos elegibles y mostrando como máximo diez.
- Q: Si la consulta encuentra un disco físico conectado sin filesystem o volumen, ¿qué debe mostrar? → A: Mostrar su identificador y los campos conocidos; indicar el espacio libre como no disponible.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Consultar usuarios locales (Priority: P1)

Como administrador, quiero consultar las cuentas locales del equipo y la fecha y hora de su último inicio de sesión para conocer su actividad de acceso.

**Why this priority**: Es una de las cinco capacidades requeridas para la administración del equipo.

**Independent Test**: Consultar un equipo con cuentas que hayan iniciado sesión, cuentas que nunca lo hayan hecho y, si existe, información de login no disponible.

**Acceptance Scenarios**:

1. **Given** que existen cuentas locales con información de último login, **When** el administrador consulta usuarios, **Then** se muestra el nombre y la fecha y hora de último login para cada cuenta.
2. **Given** una cuenta que nunca ha iniciado sesión, **When** se muestran sus datos, **Then** su último login se identifica como nunca realizado, sin presentarlo como un error de consulta.
3. **Given** que la información de login de una cuenta no está disponible, **When** se muestran sus datos, **Then** se indica que el dato no está disponible y se conservan los resultados de las demás cuentas.

---

### User Story 2 - Consultar filesystems y volúmenes (Priority: P1)

Como administrador, quiero consultar los filesystems, discos o volúmenes conectados y su capacidad para conocer el almacenamiento disponible.

**Why this priority**: Permite evaluar el estado del almacenamiento local, una de las capacidades principales solicitadas.

**Independent Test**: Consultar un equipo con dispositivos accesibles y uno que no pueda consultarse; contrastar las capacidades mostradas con los valores disponibles para la prueba.

**Acceptance Scenarios**:

1. **Given** que hay filesystems o volúmenes lógicos disponibles, **When** el administrador consulta almacenamiento, **Then** cada resultado identifica el volumen y muestra capacidad total y espacio libre en bytes.
2. **Given** que hay un disco físico conectado sin filesystem o volumen, **When** el administrador consulta almacenamiento, **Then** se identifica el disco, se muestran los campos conocidos y el espacio libre se indica como no disponible.
3. **Given** que un dispositivo conectado no puede consultarse, **When** se presenta la consulta, **Then** se identifica el dispositivo y se informa que sus datos no están disponibles, sin ocultar los demás resultados.
4. **Given** que no se encuentra ningún dispositivo consultable, **When** finaliza la consulta, **Then** se informa que no hay resultados disponibles.

---

### User Story 3 - Encontrar los archivos más grandes (Priority: P1)

Como administrador, quiero indicar una ubicación de almacenamiento y obtener los archivos más grandes para localizar rápidamente los principales consumidores de espacio.

**Why this priority**: Da una vista directa de los archivos que ocupan más espacio en el almacenamiento seleccionado.

**Independent Test**: Analizar una ubicación de prueba con cero, menos de diez y más de diez archivos de tamaños conocidos; comprobar cantidad, orden y datos mostrados.

**Acceptance Scenarios**:

1. **Given** una ubicación existente y accesible con archivos, **When** el administrador solicita el análisis, **Then** se muestran como máximo diez archivos ordenados por tamaño descendente, con nombre, tamaño en bytes y trayectoria completa.
2. **Given** una ubicación existente y accesible sin archivos, **When** se completa el análisis, **Then** se informa que no hay archivos para mostrar.
3. **Given** una ruta inexistente o inaccesible, **When** el administrador solicita el análisis, **Then** se informa el problema y no se presentan resultados como si el análisis hubiera terminado correctamente.
4. **Given** que algunos archivos o directorios no pueden leerse, **When** se completa el análisis, **Then** se informa que los resultados pueden ser incompletos y se muestran los archivos que sí pudieron analizarse.
5. **Given** que la ubicación contiene archivos ocultos y enlaces simbólicos o puntos de reanálisis, **When** se analiza, **Then** se incluyen los archivos ocultos, no se siguen ni analizan los enlaces y se informa cuántos se omitieron; las omisiones hacen que el resultado sea parcial.

---

### User Story 4 - Consultar memoria y swap (Priority: P1)

Como administrador, quiero consultar la memoria física libre y el uso de swap para conocer la disponibilidad de memoria del equipo.

**Why this priority**: La memoria es uno de los recursos que el administrador necesita revisar y forma parte de las cinco capacidades obligatorias.

**Independent Test**: Consultar equipos con swap disponible y sin swap; verificar que los valores de bytes y el porcentaje concuerden con la capacidad y uso reportados.

**Acceptance Scenarios**:

1. **Given** un equipo con datos de memoria y swap disponibles, **When** el administrador consulta estos recursos, **Then** se muestran memoria física libre y swap utilizado en bytes, además del porcentaje de swap utilizado.
2. **Given** un equipo sin swap, **When** se consulta el recurso, **Then** se informa que no hay swap y el porcentaje se representa como no aplicable, sin división por cero.
3. **Given** que los datos de memoria o swap no pueden obtenerse, **When** se completa la consulta, **Then** se indica qué dato no está disponible y no se presenta un valor inventado.

---

### User Story 5 - Respaldar un directorio en una memoria USB (Priority: P1)

Como administrador, quiero copiar un directorio a una memoria USB y generar un catálogo de los archivos copiados para disponer de un respaldo identificable.

**Why this priority**: Protege información mediante la quinta capacidad obligatoria del proyecto.

**Independent Test**: Respaldar un directorio de prueba a un dispositivo extraíble con espacio suficiente y comprobar los archivos copiados, el catálogo y su correspondencia.

**Acceptance Scenarios**:

1. **Given** un directorio de origen accesible y un destino identificado como memoria USB o dispositivo extraíble, **When** el administrador inicia el respaldo, **Then** se copian los archivos y directorios y se genera en la raíz del backup un catálogo CSV UTF-8 con nombre, ubicación relativa y fecha de última modificación UTC de cada archivo copiado.
2. **Given** que el origen no existe o no es accesible, **When** se solicita el respaldo, **Then** se informa el error y no se declara que el respaldo se completó.
3. **Given** que el destino no es un dispositivo extraíble, su identidad no puede verificarse, no está disponible, no tiene permisos de escritura o no dispone de espacio suficiente, **When** se intenta realizar el respaldo, **Then** se informa la causa y el resultado se marca como fallido o incompleto.
4. **Given** que uno o más archivos de destino ya existen, **When** se valida el destino del respaldo, **Then** la operación se detiene antes de copiar, conserva intactos los datos existentes e informa del conflicto.
5. **Given** que ocurre un error durante la copia o la generación del catálogo, **When** termina el intento, **Then** se informan los errores y no se reporta éxito completo.
6. **Given** que el origen contiene archivos ocultos y enlaces simbólicos o puntos de reanálisis, **When** se realiza el respaldo, **Then** se copian los archivos ocultos, se omiten los enlaces sin seguirlos y se informa cuántos se omitieron; el resultado es parcial si hubo omisiones.
7. **Given** que el destino está dentro del directorio de origen, **When** el administrador inicia el respaldo, **Then** la aplicación rechaza la operación antes de copiar y explica el motivo.

### Shared Menu Scenario

**Given** que la aplicación está abierta, **When** el administrador selecciona una de las cinco funcionalidades y esta termina o falla, **Then** la aplicación vuelve al menú para permitir otra selección; al seleccionar finalizar, la aplicación termina normalmente.

### Edge Cases

- Una consulta puede devolver una lista vacía o datos parciales; la aplicación debe distinguir ambos casos de un resultado completo.
- Un archivo puede desaparecer o dejar de ser accesible mientras se analiza una ubicación; el resultado debe señalar que el análisis fue parcial.
- Los archivos ocultos se incluyen en F03 y F05. Los enlaces simbólicos y puntos de reanálisis se omiten sin seguirlos y se cuentan como omisiones; su presencia produce un resultado parcial.
- Un destino cuya identidad USB/extraíble no pueda confirmarse mediante metadatos nativos y una relación confiable con el dispositivo se rechaza; una clasificación ambigua no se resuelve por suposición.
- Si el destino del backup está dentro del directorio de origen, la operación se rechaza antes de copiar.
- Los tamaños y porcentajes deben ser coherentes y no negativos; el porcentaje de swap no puede exceder el 100 % para datos consistentes.
- Cuando no existe swap, su porcentaje de uso no tiene un denominador válido y se informa como no aplicable.
- En un respaldo con errores parciales, el administrador debe poder distinguir archivos copiados de archivos no copiados y conocer que el catálogo no representa necesariamente un respaldo completo.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: La aplicación MUST presentar un menú interactivo con las cinco funcionalidades y una opción para finalizar.
- **FR-002**: La aplicación MUST permitir seleccionar una funcionalidad, regresar al menú al terminar o fallar una operación y finalizar a petición del usuario.
- **FR-003**: La aplicación MUST consultar las cuentas locales y mostrar para cada una su nombre y estado de último inicio de sesión, distinguiendo un login nunca realizado de información no disponible; las fechas conocidas se muestran en ISO 8601 UTC.
- **FR-004**: La aplicación MUST identificar los filesystems, discos o volúmenes conectados y mostrar el identificador, capacidad total y espacio libre en bytes de cada filesystem o volumen lógico consultable. Si un disco físico conectado no tiene filesystem o volumen, MUST mostrar su identificador y los campos conocidos, e indicar el espacio libre como no disponible en vez de inferirlo.
- **FR-005**: La aplicación MUST informar los dispositivos que no pudo consultar sin descartar los resultados obtenidos para otros dispositivos.
- **FR-006**: La aplicación MUST permitir especificar una ubicación existente y accesible para analizar sus archivos y MUST informar las rutas inválidas o inaccesibles.
- **FR-007**: La aplicación MUST recorrer los archivos regulares, incluidos los ocultos, de la ubicación especificada; MUST omitir sin seguir los enlaces simbólicos y puntos de reanálisis, informar el número de omisiones y mostrar como máximo los diez archivos mayores, con nombre, tamaño en bytes y trayectoria completa.
- **FR-008**: La aplicación MUST informar cuando la ubicación no contiene archivos o cuando no fue posible analizar todos sus contenidos; las omisiones de enlaces producen un resultado parcial.
- **FR-009**: La aplicación MUST mostrar en bytes la memoria física disponible para nuevas aplicaciones, incluyendo la memoria recuperable, y el espacio de swap utilizado; también MUST indicar el porcentaje de swap utilizado respecto de su capacidad total.
- **FR-010**: Si el sistema no dispone de swap, la aplicación MUST indicarlo y presentar su porcentaje de uso como no aplicable.
- **FR-011**: La aplicación MUST permitir seleccionar un directorio de origen y un destino para el respaldo, validar la existencia y accesibilidad del origen, verificar mediante metadatos nativos y una relación confiable con el dispositivo que el destino sea USB o extraíble y esté disponible, rechazar destinos de identidad ambigua, y rechazar un destino dentro del origen antes de copiar.
- **FR-012**: La aplicación MUST copiar los archivos y directorios regulares, incluidos los ocultos, del origen al destino seleccionado; MUST omitir sin seguir enlaces simbólicos y puntos de reanálisis, informar el número de omisiones y generar en la raíz del backup un catálogo CSV UTF-8 con columnas `relative_path`, `name` y `last_modified_utc`, usando fechas ISO 8601 en UTC y escape de campos según RFC 4180.
- **FR-013**: La aplicación MUST detectar conflictos con archivos existentes antes de copiar y detenerse sin sobrescribirlos; MUST informar errores de lectura, escritura, permisos o espacio insuficiente, y comunicar si el resultado fue completo, incompleto o fallido.
- **FR-014**: La aplicación MUST validar todas las entradas proporcionadas por el usuario antes de ejecutar la operación correspondiente.
- **FR-015**: La aplicación MUST comunicar resultados, ausencia de datos y errores mediante mensajes comprensibles, sin cerrar inesperadamente por el fallo de una operación.

### Non-Functional Requirements

- **NFR-001**: Las aplicaciones Bash para Linux y PowerShell para Windows MUST ofrecer las mismas cinco capacidades y comportamientos funcionalmente equivalentes.
- **NFR-002**: Los resultados correspondientes MUST usar unidades y significados coherentes entre plataformas; todos los tamaños de almacenamiento y memoria MUST expresarse en bytes y mostrarse como enteros decimales sin separadores localizados.
- **NFR-003**: Los mensajes en español de resultados, ausencia de información y errores MUST permitir al administrador distinguir entre éxito completo, resultado parcial, dato no disponible y fallo.
- **NFR-004**: Las capacidades MUST poder verificarse de forma independiente en sus plataformas objetivo, incluyendo escenarios normales, entradas inválidas y condiciones excepcionales.
- **NFR-005**: La solución MUST respetar las restricciones del proyecto: no incluir bases de datos, interfaces gráficas, servicios web ni APIs, y evitar dependencias externas innecesarias.

### Business Rules and Validation

- **BR-001**: La consulta de usuarios se limita a cuentas locales registradas en el sistema; no incluye cuentas de servicios remotos.
- **BR-002**: Un estado de último login debe indicar uno de estos resultados: fecha y hora conocida, nunca inició sesión o dato no disponible. La ausencia de una lectura confiable no debe interpretarse como que nunca inició sesión.
- **BR-003**: La ubicación de F03 debe existir y ser accesible. Se incluyen archivos ocultos, no directorios ni enlaces simbólicos/puntos de reanálisis; los enlaces se omiten sin seguirlos y se reportan, y los resultados se ordenan de mayor a menor tamaño. El límite de diez resultados no limita el recorrido de archivos elegibles.
- **BR-004**: La memoria física disponible para nuevas aplicaciones (incluida la memoria recuperable), capacidad, espacio libre y swap utilizado se expresan como cantidades no negativas de bytes.
- **BR-005**: El porcentaje de swap utilizado se calcula como espacio utilizado dividido por capacidad total y multiplicado por 100, y se muestra con dos decimales. Cuando la capacidad total sea cero, el porcentaje no aplica.
- **BR-006**: El catálogo CSV UTF-8 en la raíz del backup debe identificar cada archivo por `relative_path` y `name`, e incluir `last_modified_utc` como fecha ISO 8601 UTC. Los campos deben escaparse según RFC 4180.
- **BR-007**: Un respaldo solo puede declararse completo cuando la copia y la generación del catálogo terminan sin errores ni omisiones de enlaces simbólicos/puntos de reanálisis. Los fallos y omisiones parciales deben comunicarse como tales.
- **BR-008**: Las entradas inválidas, rutas inaccesibles y destinos que no sean dispositivos extraíbles o cuya identidad extraíble no pueda verificarse no deben iniciar una operación como si fueran válidos.
- **BR-009**: Si el destino contiene archivos que entrarían en conflicto con el respaldo, la operación debe detenerse antes de copiar y conservar todos los datos existentes.
- **BR-010**: El destino del backup no puede estar dentro del directorio de origen; si lo está, la aplicación rechaza la operación antes de copiar.

### Key Entities *(include if data involved)*

- **Cuenta local**: Usuario local identificado por nombre y estado de último login (fecha y hora ISO 8601 UTC, nunca inició sesión o dato no disponible).
- **Dispositivo de almacenamiento**: Filesystem, disco o volumen conectado, con identificador, capacidad, espacio libre y estado de consulta.
- **Archivo**: Elemento encontrado en una ubicación, con nombre, trayectoria completa y tamaño en bytes.
- **Estado de memoria**: Memoria física disponible para nuevas aplicaciones (incluida memoria recuperable) y medidas de swap total, utilizado y porcentaje.
- **Respaldo**: Copia de los archivos y directorios de un origen a un dispositivo extraíble, con estado de resultado.
- **Entrada de catálogo**: Registro CSV asociado a un archivo copiado mediante `relative_path`, `name` y `last_modified_utc`.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: En ambas plataformas, el menú permite acceder a las cinco funcionalidades y a la opción de finalizar.
- **SC-002**: Para cada consulta, los datos disponibles se muestran con los campos y unidades requeridos; los datos no disponibles se identifican explícitamente.
- **SC-003**: En pruebas con más de diez archivos accesibles, F03 devuelve como máximo diez resultados ordenados por tamaño descendente; con diez o menos, devuelve todos los archivos elegibles.
- **SC-004**: En pruebas con swap disponible, el porcentaje mostrado coincide con el cálculo de espacio utilizado sobre capacidad total; sin swap, se muestra como no aplicable.
- **SC-005**: Para un respaldo sin errores, cada archivo copiado tiene una entrada de catálogo asociada; cuando hay errores, el resultado no se reporta como completo.
- **SC-006**: Una operación fallida no impide volver al menú y ejecutar otra funcionalidad.
- **SC-007**: Pruebas equivalentes en Linux y Windows confirman los mismos resultados funcionales, estados de error y unidades, admitiendo diferencias de formato propias del sistema cuando no cambien el significado.
- **SC-008**: Si el destino del backup está dentro del origen, ambas aplicaciones rechazan la operación antes de crear o modificar archivos.

## Assumptions

- El administrador ejecuta la aplicación con los permisos disponibles para consultar la información local; los permisos insuficientes se informan y no se elevan automáticamente.
- La ubicación de F03 puede ser la raíz de un filesystem o una carpeta dentro de él; el análisis comprende los archivos dentro de la ubicación indicada y sus subdirectorios accesibles.
- La memoria física libre significa memoria disponible para nuevas aplicaciones, incluida la memoria recuperable sin afectar el sistema.
- Si existen más de diez archivos con tamaños iguales en el límite del resultado, cualquiera de los empatados puede ocupar las posiciones restantes; el orden de los tamaños sí debe ser descendente.
- El catálogo identifica los archivos mediante su ubicación relativa para distinguir archivos con el mismo nombre en diferentes subdirectorios.
- F03 recorre todos los archivos elegibles de la ubicación accesible, muestra como máximo diez resultados y no tiene un límite de tamaño de análisis ni un objetivo temporal de rendimiento.
- Las plataformas garantizadas son distribuciones Linux con Bash 4 o superior y las herramientas nativas requeridas, con Ubuntu 22.04 o superior como referencia de pruebas, y Windows 10, Windows 11 o Windows Server 2019 o superior con Windows PowerShell 5.1 de 64 bits.
- F01 puede consultar fuentes nativas de historial mantenidas por el sistema operativo; la aplicación no crea ni administra el almacén, y una fuente ausente o no confiable se informa como dato no disponible.
