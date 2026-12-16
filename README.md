# Panther Asset Editor iOS

Aplicación iOS para importar un archivo `assetindexer` UnityFS, aplicar los packs existentes y exportar o compartir una copia del archivo modificado.

## Interfaz original
- Importar archivo desde Archivos.
- Elegir los packs Head, Cuello, Pecho o Cintura.
- Aplicar los packs cuando la estructura del archivo coincida con el `layout.json` verificado.
- Exportar o compartir el resultado. El archivo original no se sobrescribe.

## Nombre original
La app utiliza como nombre de referencia `assetindexer.JV5ox4JAgWmTes~2BQunuAmJqR5S8~3D`. Cuando iOS agrega `(1)`, `(2)`, etc., al nombre de una copia importada, el nombre se normaliza al exportar, sin alterar los bytes del archivo.

## Compatibilidad
Se eliminó el editor hexadecimal adicional. El archivo original aportado tiene firma SHA-256 `3357a3999303698e7527e71506b5dc8093eaab8a456f1351938635f01170025b`, distinta de la versión descrita en `Sources/layout.json`. Por seguridad, la app no aplicará los packs a esa versión hasta que se haya verificado un layout compatible. No se deben reutilizar posiciones de bytes de otras versiones sin validarlas.

## Compilación
En GitHub, abre **Actions > Build IPA > Run workflow** y descarga el artefacto generado. La IPA no está firmada y necesita firma válida para instalarse.
