# Panther Asset Editor iOS
Sube todo el contenido (incluida .github) a la raíz del repositorio. Actions > Build IPA > Run workflow. Descarga el artefacto y extrae la IPA sin firmar. Requiere firma válida para instalar.

Compatible exclusivamente con el assetindexer original suministrado (SHA-256 exacto). El motor utiliza el bloque sin compresión de ese UnityFS y los offsets comprobados de ambos recursos. No acepta otras versiones ni archivos ya modificados. Selecciona todos los packs deseados de una vez. Los packs se editan como JSON; name es el nombre del pack y changes contiene los bloques. Los cambios que exceden el espacio original se rechazan. Solo se admiten hashes indexados. No se incluye el archivo original. No se ha compilado con Xcode ni probado en iPhone.

Cyber Red: interfaz de solo selección de packs, sin editor JSON visible. Los packs nuevos se configuran en el código fuente. Aplicar prepara una copia en memoria; Exportar abre Archivos. Motor binario original sin cambios, limitado al archivo compatible por SHA-256. No verificado en Xcode ni dispositivo.
