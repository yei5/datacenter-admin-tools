# Pruebas

Las pruebas usan runners propios y fixtures temporales; no requieren framework
externo.

## Comandos

Linux:

```sh
bash -n bash/main.sh
bash tests/bash/run-tests.sh
```

Windows:

```powershell
powershell -NoProfile -File .\tests\powershell\Run-Tests.ps1
```

Para analizar sintácticamente todos los scripts PowerShell:

```powershell
$files = Get-ChildItem .\powershell, .\tests\powershell -Recurse -Filter *.ps1
foreach ($file in $files) {
  $tokens = $null
  $errors = $null
  $null = [System.Management.Automation.Language.Parser]::ParseFile(
    $file.FullName, [ref]$tokens, [ref]$errors
  )
  if ($errors.Count -gt 0) { $errors; exit 1 }
}
```

## Cobertura ejecutada

- En la validación final: runner PowerShell, 10 pruebas y 0 fallos; runner
  Bash, 10 pruebas/probes y 0 fallos. `bash -n bash/main.sh` pasó y se
  analizaron sintácticamente 26 archivos PowerShell.
- Los probes Bash comprueban las fuentes nativas de usuarios, historial,
  almacenamiento y disponibilidad USB.
- Las pruebas unitarias cubren usuarios, almacenamiento, recorrido completo
  de F03, memoria y estados/validaciones.
- Las pruebas PowerShell cubren los módulos implementados, CSV UTF-8 sin BOM,
  encabezados y orden de columnas, UTC, escapes RFC 4180, igualdad de contenido,
  conflictos, destinos anidados, falta de espacio, puntos de reanálisis y
  fallos de escritura/catálogo.
- La integración de menú PowerShell verifica las cinco opciones, selección
  inválida, recuperación tras error y salida explícita.

## Gates y límites

El probe Linux ejecutado en WSL reporta `USB gate=POSITIVE`: `lsblk` confirma
el transporte USB y la partición con filesystem asociada. Con autorización, se
realizó una copia F05 a una carpeta temporal nueva del volumen montado; se
verificaron hashes, archivos ocultos, CSV UTC y contenido, y se eliminó esa
carpeta. No se alteraron archivos preexistentes. El medio no estaba disponible
en Windows mientras permanecía conectado a WSL, por lo que la aceptación física
PowerShell sigue pendiente.

Los runners automatizados no escriben en medios físicos: registran el gate
como bloqueado si no se autoriza explícitamente una escritura real durante esa
ejecución. La aceptación física Linux indicada arriba se realizó por separado
con autorización.

Windows confirmó una asociación USB-volumen antes de transferir el medio a
WSL. Tras la transferencia, el probe Windows reportó que el dispositivo ya no
estaba disponible para el host. El adaptador se contrastó con la asociación
inicial. Las pruebas de copia usan directorios temporales y metadatos
simulados; no se realizó una copia física desde Windows. La aceptación Windows
en un medio dedicado sigue pendiente.

## Comparación de paridad por fixtures

| Capacidad | Resultado comparado | Diferencia nativa documentada |
|---|---|---|
| F01 | Ambas suites distinguen login conocido, nunca confirmado y no disponible sin descartar otras cuentas. | Linux usa `lastlog`; Windows asocia perfiles CIM cuando la relación es confiable. |
| F02 | Capacidad y espacio libre se normalizan a bytes; un valor ausente no se presenta como cero. | Linux enumera block devices/filesystems; Windows enumera discos y volúmenes lógicos. |
| F03 | Ambas recorren el conjunto elegible completo, conservan archivos ocultos, omiten enlaces y ordenan hasta diez mayores. | Los caminos conservan separadores propios del sistema operativo. |
| F04 | Fixtures comprueban bytes, porcentaje conocido, cero/no disponible e inconsistencias. | Linux informa swap; Windows usa métricas de pagefile, que no son equivalentes en contabilidad. |
| F05 | Fixtures verifican estado completo/parcial/fallido, integridad de copias, conflictos, rutas anidadas y el mismo esquema CSV/UTC/RFC 4180; Linux también completó una copia temporal física. | La elegibilidad se prueba con `lsblk`/`findmnt` en Linux y asociaciones CIM en Windows. La copia física Windows sigue pendiente. |

Los resultados comparan contratos y semánticas, no texto crudo de comandos.
La aceptación física F05 Windows debe repetirse cuando el dispositivo vuelva
a estar disponible para el host Windows.

Las pruebas verifican fuentes y comportamientos del entorno actual; no
garantizan que todos los proveedores, campos o dispositivos estén disponibles
en cada sistema compatible. La ausencia de datos debe permanecer explícita.
