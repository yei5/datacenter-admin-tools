# Datacenter Admin Tools

Herramientas locales de administración para consultar información básica del
sistema y respaldar un directorio en una memoria USB. El proyecto contiene dos
aplicaciones independientes:

- **Linux:** Bash.
- **Windows:** Windows PowerShell.

## Ejecución nativa: no se necesita una máquina virtual

Ejecute cada aplicación directamente en un equipo con su sistema operativo
correspondiente. No necesita WSL, una máquina virtual, Docker, bases de datos,
servicios externos ni instalar dependencias de terceros. La aplicación Linux
no se ejecuta en Windows y la aplicación PowerShell no se ejecuta en Linux.

El programa funciona localmente y presenta un menú en la terminal. No administra
equipos remotos, no programa copias periódicas y no incluye una función de
restauración.

## Requisitos

| Sistema | Requisitos |
|---|---|
| Linux | Distribución Linux con Bash 4 o superior y herramientas nativas como `find`, `stat`, `base64`, `sort`, `sed`, `lsblk`, `findmnt` y `df`. Ubuntu 22.04 o superior es la referencia del proyecto. |
| Windows | Windows 10, Windows 11 o Windows Server 2019 o superior, con Windows PowerShell 5.1 de 64 bits y proveedores CIM locales habilitados. |

Algunas consultas pueden devolver datos no disponibles si el sistema no tiene
la fuente correspondiente o el usuario no tiene permisos de lectura. Ejecute
la aplicación con una cuenta autorizada para consultar la información
requerida; no la ejecute como administrador o `root` salvo que su política
local lo requiera.

## Obtener el proyecto

Si todavía no tiene una copia local del repositorio:

```sh
git clone https://github.com/yei5/datacenter-admin-tools.git
cd datacenter-admin-tools
```

Los siguientes comandos deben ejecutarse desde la raíz del repositorio, donde
se encuentran las carpetas `bash/` y `powershell/`.

## Iniciar en Linux

1. Abra una terminal en Linux y entre a la carpeta del repositorio.
2. Compruebe Bash si lo desea:

   ```sh
   bash --version
   ```

3. Inicie la aplicación:

   ```sh
   bash bash/main.sh
   ```

La aplicación utiliza los comandos nativos instalados en la distribución.
Inicie una terminal local del sistema Linux; no hace falta iniciar una VM ni
abrir WSL.

## Iniciar en Windows

1. Abra **Windows PowerShell 5.1** o Windows Terminal con un perfil de
   PowerShell en el equipo Windows.
2. Cambie a la carpeta raíz del repositorio, por ejemplo:

   ```powershell
   Set-Location C:\ruta\al\datacenter-admin-tools
   ```

3. Compruebe la versión si lo desea:

   ```powershell
   $PSVersionTable.PSVersion
   ```

4. Inicie la aplicación:

   ```powershell
   powershell -NoProfile -File .\powershell\main.ps1
   ```

No cambie la política de ejecución del equipo para usar el programa. Si una
política corporativa impide ejecutar el script, solicite instrucciones al
administrador del equipo.

## Menú

Las dos aplicaciones muestran las mismas opciones:

| Opción | Funcionalidad | Qué solicita o muestra |
|---|---|---|
| `1` | Usuarios y último inicio de sesión | Cuentas del sistema y la fecha/hora del último inicio conocido. Los estados `never` y `unavailable` distinguen entre nunca confirmado y dato no disponible. |
| `2` | Almacenamiento | Filesystems, discos o volúmenes detectados, capacidad total y espacio libre en bytes. Un dato desconocido no se presenta como cero. |
| `3` | Diez archivos más grandes | Solicita una ruta existente, recorre los archivos elegibles y muestra hasta diez resultados ordenados por tamaño, con bytes y ruta completa. |
| `4` | Memoria y swap | Muestra memoria libre y swap/pagefile utilizado en bytes y porcentajes cuando el sistema puede obtener esos datos. |
| `5` | Backup en USB | Solicita un directorio de origen y un directorio de destino ya existente en un USB/medio extraíble que el sistema pueda verificar. |
| `6` | Salir | Cierra la aplicación. |

Después de una operación, el menú vuelve a mostrarse. Una entrada incorrecta
o un error de una funcionalidad no debería cerrar toda la aplicación.

## Uso de las consultas

### Usuarios

El programa consulta las cuentas locales y su último inicio de sesión
disponible. La disponibilidad de la fecha depende de las fuentes nativas del
sistema. En Windows, el uso de pagefile/swap no tiene exactamente la misma
contabilidad que swap en Linux; consulte
[Limitaciones de plataforma](docs/platform-limitations.md).

### Almacenamiento

Se enumeran los dispositivos o volúmenes detectables por el sistema. Los
tamaños se expresan en bytes. El sistema puede mostrar varias filas para
particiones o filesystems diferentes del mismo disco.

### Archivos más grandes

Introduzca una ruta que exista y que su cuenta pueda leer. El análisis recorre
los elementos elegibles bajo esa ruta, incluye archivos ocultos y muestra como
máximo los diez mayores. Enlaces simbólicos o elementos no accesibles pueden
omitirse; el programa informa estados parciales cuando corresponde. La salida
usa las rutas nativas de cada sistema operativo.

### Memoria y swap

Se informa memoria libre y uso de swap/pagefile en bytes. Los porcentajes se
presentan cuando se puede obtener una capacidad válida; si no hay swap o no se
puede consultar su capacidad, el porcentaje puede figurar como no disponible.

## Preparar y ejecutar un backup F05

La opción 5 escribe datos en el destino seleccionado. Antes de usarla,
compruebe cuidadosamente el origen y el USB:

1. Conecte físicamente la memoria USB al equipo donde ejecuta la aplicación.
2. Espere a que el sistema la detecte.
   - En Linux, móntela mediante el mecanismo habitual de su distribución
     (por ejemplo, el explorador de archivos). Compruebe que el punto de
     montaje corresponde a la memoria USB.
   - En Windows, compruebe en el Explorador de archivos que el USB aparece con
     una letra de unidad.
3. Cree en el USB una carpeta de destino **nueva y vacía**. No la cree dentro
   de la carpeta de origen.
4. En el menú, seleccione `5`.
5. Introduzca la ruta completa del directorio de origen y luego la ruta
   completa de la carpeta de destino en el USB. Use las rutas que correspondan
   al sistema donde inició el programa.
6. Revise el estado final, los conteos de archivos y la ruta de `catalog.csv`.

Ejemplos ilustrativos —reemplace las rutas por las de su equipo—:

```text
Linux origen:  /home/usuario/documentos
Linux destino: /media/usuario/USB/respaldos/documentos-2026-12-01
```

```text
Windows origen:  C:\Users\usuario\Documents
Windows destino: E:\respaldos\documents-2026-12-01
```

El punto de montaje de Linux y la letra de unidad de Windows varían entre
equipos. No copie esos ejemplos literalmente sin confirmar primero el
dispositivo. No seleccione una carpeta local que solo tenga un nombre parecido
a la del USB: la aplicación debe poder verificar la relación entre el destino
y un medio USB/extraíble.

### Protección del backup

- El origen debe existir y ser accesible; el destino debe ser una carpeta
  existente y accesible en un volumen USB/extraíble verificado y montado.
- No seleccione como destino el propio origen ni una carpeta dentro de él.
- Si ya existen archivos de destino o `catalog.csv`, la aplicación rechaza el
  backup para evitar sobrescrituras. Use una carpeta nueva y vacía para cada
  ejecución.
- Se comprueba el espacio disponible. Los archivos copiados se verifican
  comparando su hash SHA-256 con el origen.
- Al terminar, revise el estado: `complete` indica copia completa; `partial`
  señala elementos omitidos o errores; `failed` indica que no se completó el
  backup.
- Los enlaces simbólicos u otros elementos no elegibles pueden omitirse.
  Revise los conteos y mensajes antes de considerar completo un resultado
  parcial.

El backup conserva la estructura relativa de directorios bajo el destino y
genera `catalog.csv` en la raíz de la carpeta seleccionada. El catálogo está
codificado en UTF-8 y tiene estas columnas:

```text
relative_path,name,last_modified_utc
```

Las fechas de modificación se expresan en UTC (ISO 8601). El CSV escapa comas,
comillas y saltos de línea conforme a RFC 4180. Guarde el catálogo junto con
los archivos respaldados.

## Salir

Seleccione `6` para cerrar el programa. Si la entrada estándar termina, el
programa también finaliza.

## Verificación y pruebas

Las pruebas usan fixtures temporales y no requieren frameworks externos:

```sh
bash -n bash/main.sh
bash tests/bash/run-tests.sh
```

En Windows PowerShell:

```powershell
powershell -NoProfile -File .\tests\powershell\Run-Tests.ps1
```

Las pruebas automatizadas no escriben en un USB físico. La suite de fixtures
de F05 pasa en ambas plataformas; se completó además una prueba física Linux
autorizada en una carpeta temporal que luego se eliminó. La aceptación física
desde Windows queda por verificar en un equipo donde el USB esté disponible
para Windows.

## Problemas frecuentes

| Situación | Qué comprobar |
|---|---|
| No se puede iniciar el script | Ejecute el comando desde la raíz del repositorio y confirme que usa Bash en Linux o Windows PowerShell 5.1 en Windows. |
| Una consulta muestra datos no disponibles | Confirme que la fuente nativa existe y que su cuenta tiene permisos para consultarla. El programa no sustituye datos desconocidos por cero. |
| F03 no encuentra algunos archivos | Revise la ruta, permisos y si los archivos son enlaces u otros elementos que se omiten. |
| F05 rechaza el destino | Confirme que el USB está conectado y montado/reconocido, que eligió la carpeta en ese dispositivo y que el sistema puede identificarlo como USB/extraíble. |
| F05 encuentra conflicto | Use una carpeta de destino nueva y vacía; no borre archivos preexistentes para forzar la copia. |
| F05 informa espacio insuficiente o error de escritura | Compruebe el espacio libre y los permisos de escritura del USB; no desconecte el dispositivo durante la operación. |

## Documentación adicional

- [Arquitectura](docs/architecture.md)
- [Instalación y prerrequisitos](docs/installation.md)
- [Uso](docs/usage.md)
- [Pruebas](docs/testing.md)
- [Limitaciones de plataforma](docs/platform-limitations.md)
- [Plan técnico](specs/001-datacenter-administration/plan.md)
