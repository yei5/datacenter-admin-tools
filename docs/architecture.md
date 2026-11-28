# Arquitectura

El repositorio contiene dos aplicaciones locales e independientes: `bash/` para
Linux y `powershell/` para Windows. No comparten código ejecutable; ambas
siguen los mismos significados de salida definidos en
`specs/001-datacenter-administration/contracts/`.

## Flujo y responsabilidades

`main` carga utilidades, adaptadores nativos, módulos funcionales y el menú.
El menú valida la selección y despacha una operación; no consulta directamente
el sistema operativo ni realiza copias.

| Capa | Responsabilidad |
|---|---|
| `menu/` | Presentación, entrada de opción, despacho y retorno al menú. |
| `modules/` | Validación de entradas, reglas de negocio, normalización de resultados y presentación de cada funcionalidad. |
| `os/` | Lecturas y operaciones mediante herramientas nativas del sistema correspondiente. |
| `utils/` | Validación común de rutas/entradas, formato de bytes y fechas, y mensajes de error/estado. |
| `tests/` | Pruebas independientes y probes nativos, separados por plataforma. |

Las funcionalidades son usuarios (`Users`), almacenamiento (`Storage`),
análisis de archivos (`FileAnalyzer`), memoria y swap/pagefile (`Memory`) y
backup (`Backup`). Los módulos reciben datos de sus adaptadores de SO y no
dependen de las fuentes específicas de la otra plataforma.

## Estado de disponibilidad

Ambas plataformas implementan F01–F05 y cargan los cinco módulos desde sus
puntos de entrada. Las pruebas F05 con fixtures pasan. La aceptación física
Linux pasó con un directorio temporal dedicado; Windows no pudo repetirla
mientras el USB estaba conectado a WSL.
