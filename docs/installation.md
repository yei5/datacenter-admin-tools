# Instalación y prerrequisitos

No se instalan dependencias externas ni se configura estado persistente.
Las aplicaciones usan mecanismos nativos y se ejecutan localmente.

## Linux / Bash

- Bash 4 o superior y herramientas nativas disponibles en la distribución
  (incluyendo `find`, `stat`, `base64`, `sort`, `sed`, `lsblk`, `findmnt` y
  `df` para las funciones implementadas).
- Ubuntu 22.04 o superior es la referencia aprobada; los probes actuales se
  ejecutaron en Ubuntu bajo WSL2.
- Ejecutar desde la raíz del repositorio:

  ```sh
  bash bash/main.sh
  ```

El probe de metadatos USB-volumen es positivo en el entorno WSL conectado.
Para F05 se debe montar el volumen y seleccionar un directorio existente en
él; la aplicación vuelve a comprobar la relación nativa antes de copiar.
Se validó la copia Linux en una carpeta temporal dedicada que se eliminó al
terminar; no se ejecutó la aceptación física desde Windows.

## Windows / PowerShell

- Windows 10, Windows 11 o Windows Server 2019 o superior.
- Windows PowerShell 5.1 de 64 bits y proveedores CIM locales habilitados.
- Desde la raíz del repositorio:

  ```powershell
  powershell -NoProfile -File .\powershell\main.ps1
  ```

El adaptador USB usa metadatos CIM y asociaciones entre disco, partición y
volumen. El entorno de prueba confirmó la asociación; las pruebas funcionales
usan directorios temporales y no escriben en un medio físico.

Las políticas de ejecución y permisos del equipo son responsabilidad de su
administrador. No se recomienda reducirlas para ejecutar estas herramientas.
