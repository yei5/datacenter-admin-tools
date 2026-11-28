# Uso

Inicie la aplicación correspondiente desde la raíz del repositorio:

```sh
bash bash/main.sh
```

```powershell
powershell -NoProfile -File .\powershell\main.ps1
```

El menú presenta cinco operaciones y una opción explícita para salir. Una
selección inválida muestra un error y vuelve al menú. Los fallos de una
operación no deben cerrar la aplicación.

| Opción | Funcionalidad | Entrada y resultado |
|---|---|---|
| 1 | Usuarios | Cuenta y último login conocido en UTC, `never` o `unavailable`. |
| 2 | Almacenamiento | Identificador de volumen/filesystem, capacidad y espacio libre en bytes; los datos no disponibles no se sustituyen por cero. |
| 3 | Archivos mayores | Ruta existente; hasta diez archivos ordenados por tamaño descendente con tamaño en bytes y ruta completa. Se incluyen ocultos; enlaces omitidos se cuentan y producen estado parcial. |
| 4 | Memoria y swap | Memoria disponible y swap/pagefile usado en bytes, porcentaje con dos decimales; sin capacidad de swap, el porcentaje no aplica. |
| 5 | Backup | Directorio de origen y carpeta existente en un destino USB confirmado. Informa estado, conteos, errores y catálogo `catalog.csv` UTF-8 en la raíz del backup. |

El catálogo tiene las columnas `relative_path`, `name` y
`last_modified_utc`; las fechas son ISO 8601 UTC y los campos siguen RFC 4180.
El backup rechaza destinos no confirmados, rutas anidadas en el origen y
conflictos antes de copiar. No use un dispositivo con información valiosa para
pruebas destructivas.

**Disponibilidad actual:** F05 está implementada en ambas plataformas y las
pruebas con fixtures pasan. La aceptación física Linux se ejecutó en una
carpeta temporal dedicada y se limpió; Windows no pudo acceder al USB mientras
estaba conectado a WSL.
