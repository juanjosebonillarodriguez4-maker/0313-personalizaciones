# 0313 Personalizaciones
Proyecto Flutter para Android. Incluye catálogo local de materiales, cotización por categoría, costos separados de materiales, máquina, mano de obra, empaque, diseño y otros, margen editable, precio sugerido, ganancia, historial y exportación de respaldo JSON.

## Compilación
Sube los archivos a GitHub en la rama main. En Actions ejecuta Build Android APK. Descarga el artefacto `0313-personalizaciones-apk`; contiene `app-release.apk`.

## Importante
Esta primera versión permite registrar el total de materiales consumidos en cada cotización. El catálogo guarda precios de referencia; todavía no calcula automáticamente el subtotal seleccionando cada material y su cantidad. El respaldo exporta datos; restaurar respaldo se añadirá en una siguiente actualización. La compilación debe probarse en GitHub Actions.
