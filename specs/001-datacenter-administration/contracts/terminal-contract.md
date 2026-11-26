# Contrato de interacción en terminal

Define el comportamiento observable de ambas aplicaciones: significado y campos
de resultados, no detalles de implementación. Los mensajes y etiquetas visibles
se presentan en español; los estados de este documento son valores canónicos.

## Menú y flujo

- Presentar exactamente cinco opciones funcionales, correspondientes a F01–F05,
  y una opción explícita para salir.
- Rechazar selecciones inválidas con un mensaje comprensible y volver a mostrar
  el menú.
- Regresar al menú al completar una funcionalidad o al informar un error.
- Un error de operación no debe cerrar la aplicación.
- Los prompts de F03/F05 identifican la ubicación o endpoint solicitado;
  validar valores antes de iniciar la operación.
- F03 y F05 incluyen archivos ocultos. Omiten enlaces simbólicos y puntos de
  reanálisis sin seguirlos; informan su cantidad y marcan el resultado parcial
  cuando existen.

## Campos de resultados

| Funcionalidad | Campos obligatorios |
|---|---|
| F01 | Nombre de cuenta; timestamp de último login, `never` o `unavailable`. |
| F02 | Identificador de volumen/filesystem; bytes totales; bytes libres; estado por volumen cuando algún dato no esté disponible. |
| F03 | Nombre, tamaño en bytes y ruta completa; máximo diez resultados ordenados de mayor a menor; conteo de enlaces omitidos y estado completo/parcial/vacío/fallido. |
| F04 | Bytes de memoria física disponible; bytes de swap usado; porcentaje de uso; sin swap, porcentaje no aplicable. |
| F05 | Identidad de origen/destino; estado completo/parcial/fallido; errores y conteo de enlaces omitidos; catálogo CSV UTF-8 con `relative_path`, `name`, `last_modified_utc` (ISO 8601 UTC, RFC 4180), en raíz del backup. |

Los tamaños se muestran como enteros decimales que representan bytes, sin
separadores localizados. Los porcentajes se muestran con dos decimales y las
fechas conocidas de último login en ISO 8601 UTC. No sustituir lecturas no
disponibles por `0`.

## Estados y errores

- **Completo**: terminó todo el trabajo y la generación requerida del catálogo.
- **Parcial**: algunos datos/archivos se obtuvieron y otros fallaron; indicar
  qué quedó incompleto.
- **No disponible**: no se pudo leer la fuente, dispositivo o métrica.
- **Fallido**: la validación u operación no produjo un resultado válido.
- **Vacío**: la consulta terminó correctamente sin coincidencias.

Informar errores de validación antes de causar efectos secundarios. Si el
destino de backup contiene un archivo que sería reemplazado, detenerse antes de
copiar y conservar los datos existentes. También rechazar antes de copiar si
el destino está dentro del árbol de origen. El backup solo se informa completo
tras verificar la copia de todos los archivos elegibles y su correspondencia
uno a uno con las entradas del catálogo.

## Formato lógico del catálogo

Cada archivo copiado correctamente tiene un registro CSV UTF-8 con columnas
`relative_path`, `name` y `last_modified_utc`, con fecha ISO 8601 UTC y escape
RFC 4180. El catálogo se guarda en la raíz del backup.
