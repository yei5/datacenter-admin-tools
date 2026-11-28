# Limitaciones y verificaciones de plataforma

Registro de probes nativos ejecutados el 2026-12-01. Los probes consultan
metadatos y fuentes locales; no alteran dispositivos ni archivos de usuario.

## Linux / Bash

- **Entorno probado**: Ubuntu 24.04.4 LTS en WSL2; Bash 5.2.21.
- **Usuarios y último login**: `/etc/passwd` y `lastlog` están disponibles.
  `lastlog2` no está disponible. `lastlog -u root` identifica explícitamente
  que root nunca inició sesión; los resultados ausentes o no asociados a una
  cuenta deben permanecer como `unavailable`, nunca inferirse como `never`.
- **Almacenamiento**: `lsblk`, `findmnt` y `df` están disponibles; `lsblk`
  produce inventario legible por máquina y `df -B1` informa capacidades en
  bytes. El entorno mostró discos virtuales WSL y filesystems montados.
  No se encontró un dispositivo conectado sin filesystem en este probe.
- **USB/extraíble**: el gate es **positivo** tras conectar por `usbipd` un
  dispositivo de almacenamiento USB dedicado. `lsblk` identificó un disco con
  `TRAN=usb`, `RM=1` y una partición `exfat` asociada; el volumen no estaba
  montado durante el probe. Posteriormente, con autorización, se probó la
  aplicación en una carpeta temporal nueva del volumen montado: contenido y
  catálogo se verificaron y la carpeta temporal se eliminó. No se alteraron
  archivos preexistentes.

## Windows / PowerShell

- **Entorno probado**: Windows 10.0.26300.0; Windows PowerShell 5.1.26100.10068.
- **Usuarios y último login**: `Get-LocalUser` y
  `Win32_NetworkLoginProfile` están disponibles. El probe pudo asociar el
  perfil de login de una cuenta local; no todas las cuentas tuvieron asociación.
  La implementación debe aceptar solo datos asociados de forma confiable y
  reportar los demás como `unavailable`, sin confundirlos con `never`.
- **Almacenamiento**: `Win32_DiskDrive`, `Win32_DiskPartition` y
  `Win32_LogicalDisk` están disponibles. El probe observó dos discos físicos,
  cinco particiones y dos volúmenes lógicos. No se encontró un disco conectado
  sin volumen en este entorno. Los datos no consultables deben conservarse
  como no disponibles.
- **USB/extraíble**: gate **positivo**. Se confirmó mediante metadatos nativos
  y asociaciones CIM una relación entre un dispositivo USB extraíble y un
  volumen lógico antes de transferir el dispositivo a WSL. Después de
  conectarlo a WSL con `usbipd`, una repetición del probe Windows quedó
  bloqueada porque el dispositivo ya no estaba disponible para el host. El
  adaptador de la aplicación se verificó contra la asociación inicial. No se
  ejecutó una copia física desde Windows.

## Alcance de los resultados

Los probes verifican disponibilidad de fuentes y asociaciones en estas
máquinas; no garantizan la presencia de las mismas utilidades, dispositivos o
campos en toda versión compatible. La aceptación física F05 se completó en
Linux mediante una carpeta temporal autorizada y luego eliminada. La prueba
física desde Windows sigue pendiente: durante esa validación el dispositivo
estaba conectado a WSL y no disponible para el host Windows.
