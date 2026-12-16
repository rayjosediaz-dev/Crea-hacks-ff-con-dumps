# Panther Asset Editor iOS

App de iOS para abrir archivos binarios, incluidos archivos `assetindexer` en formato UnityFS.

## Edición y exportación
- **Importar archivo:** selecciona el archivo desde Archivos.
- **Editor de archivo:** muestra los bytes de una posición hexadecimal y permite reemplazarlos por otros bytes, sin cambiar el tamaño del archivo. Admite cambios de 1 a 512 bytes cada vez.
- **Deshacer:** permite revertir hasta 20 cambios dentro de la sesión. **Restaurar original** descarta los cambios preparados.
- **Exportar archivo:** guarda una copia mediante el selector de documentos de iOS. **Compartir archivo** abre el menú para enviarla o guardarla.

El archivo importado original nunca se sobrescribe. Los bytes que no se cambian permanecen idénticos. **Editar bytes manualmente no garantiza que UnityFS siga siendo válido**: verifica la copia exportada antes de usarla.

## Packs existentes
Los packs Head, Cuello, Pecho y Cintura se mantienen. **Solo pueden aplicarse al assetindexer con SHA-256 idéntico al de `Sources/layout.json`**; para otros archivos, la interfaz deshabilita los packs automáticos y conserva la edición hexadecimal. No se han verificado offsets ni estructuras de otros archivos.

## Compilación
Sube todo el contenido (incluida `.github`) a la raíz del repositorio. En GitHub, ve a **Actions > Build IPA > Run workflow** y descarga el artefacto generado. La IPA no está firmada y requiere firma válida para instalarse.

No se incluye un archivo `assetindexer` original. Compilación y pruebas en dispositivo pendientes de verificar.
