# Inicio rápido: validación de las aplicaciones

Esta guía reúne las comprobaciones sintácticas, runners y escenarios de humo
para las aplicaciones implementadas. Las verificaciones de F05 con medio
extraíble requieren confirmar primero el dispositivo en el sistema nativo.

## Prerrequisitos

- Linux con Bash 4 o superior y las utilidades nativas requeridas; Ubuntu
  22.04 o superior es la referencia de pruebas.
- Windows 10, Windows 11 o Windows Server 2019 o superior con Windows
  PowerShell 5.1 de 64 bits.
- Directorios de prueba, volúmenes montados, archivos de tamaños conocidos y
  estados de memoria/pagefile representativos.
- Para integración F05, medio USB/extraíble desechable con espacio suficiente.
  No usar información valiosa en pruebas de conflicto o fallo.

## Comprobaciones de sintaxis e inicio

Linux:

```sh
bash -n bash/main.sh
bash bash/main.sh
```

Windows PowerShell:

```powershell
$parseErrors = $null
$tokens = $null
$null = [System.Management.Automation.Language.Parser]::ParseFile(
  (Resolve-Path '.\powershell\main.ps1'),
  [ref]$tokens,
  [ref]$parseErrors
)
if ($parseErrors.Count -gt 0) { $parseErrors; exit 1 }
powershell -NoProfile -File .\powershell\main.ps1
```

La validación debe terminar sin errores de análisis. La aplicación debe
presentar cinco funcionalidades y una opción de salida.

## Puntos de entrada de pruebas

```sh
bash tests/bash/run-tests.sh
```

```powershell
powershell -NoProfile -File .\tests\powershell\Run-Tests.ps1
```

Cada runner ejecuta las pruebas disponibles de utilidades/módulos y comunica
fallos con un código de salida distinto de éxito.

## Escenarios de aceptación

1. Seleccionar cada opción del menú y volver; probar una opción inválida y la
   salida explícita.
2. Verificar cuentas con login conocido, nunca realizado y no disponible.
3. Comparar valores en bytes de un volumen de prueba y probar un volumen no
   consultable.
4. Analizar un árbol con cero, menos de diez y más de diez archivos; incluir
   archivos ocultos, enlaces y contenido inaccesible. Confirmar conteo de
   enlaces omitidos y estado parcial.
5. Probar memoria con swap/pagefile y sin capacidad; verificar bytes,
   porcentaje y estado no aplicable.
6. Respaldar un árbol fixture con archivos ocultos y enlaces a un medio
   extraíble cuya identidad se haya confirmado mediante metadatos nativos;
   comprobar contenido, omisiones y relación con el catálogo. Verificar que
   cada archivo elegible se copió íntegramente y tiene exactamente una entrada
   de catálogo, y que el respaldo solo se informa completo tras esas
   comprobaciones.
   Verificar el CSV UTF-8 en la raíz, sus tres columnas, fechas ISO 8601 UTC y
   escape de campos RFC 4180. Repetir con conflicto y verificar que los datos
   existentes no cambien. Intentar además usar una ruta de destino dentro del
   origen y confirmar que se rechaza antes de copiar.
7. Probar permisos denegados, error de escritura simulado y falta de espacio;
   verificar que el menú siga disponible tras cada error.

## Estado actual de gates

Las pruebas PowerShell de F05 usan fixtures y metadatos USB simulados. El probe
Linux/WSL confirmó la relación USB-volumen y una prueba física Linux se ejecutó
en una carpeta temporal nueva que se eliminó. Antes de liberar, ejecutar
aceptación física F05 también desde Windows en un medio dedicado.

Para campos y estados esperados, consultar
[`contracts/terminal-contract.md`](contracts/terminal-contract.md) y
[`contracts/parity-matrix.md`](contracts/parity-matrix.md). Las reglas de
entidades están en [`data-model.md`](data-model.md).
