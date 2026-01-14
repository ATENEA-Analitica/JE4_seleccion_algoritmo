#===============================================================================
# PROYECTO: ALGORITMO DE SELECCIÓN JE4 - JÓVENES A LA E
# ARCHIVO MAESTRO DE EJECUCIÓN (MAIN)
# FECHA CORTE: 2025-11-19
#===============================================================================

# 1. PREPARACIÓN DEL ENTORNO
#===============================================================================
# Limpiamos toda la memoria para asegurar que no haya datos viejos interferencia
rm(list = ls())
gc()

# Configuración de opciones generales
options(scipen = 999) # Evitar notación científica en IDs
options(stringsAsFactors = FALSE)

# Establecer directorio de trabajo relativo
# El script asumirá que la carpeta del proyecto es el directorio de trabajo
# Si estás en RStudio, esto suele ser automático al abrir el .Rproj o el archivo.
current_dir <- getwd()
cat("----------------------------------------------------------------\n")
cat("Directorio de trabajo establecido en:\n", current_dir, "\n")
cat("----------------------------------------------------------------\n")

#===============================================================================
# 2. CARGUE DE LIBRERÍAS
#===============================================================================
# Se cargan las librerías requeridas por todos los módulos.
# Si alguna no está instalada, el script se detendrá con error.

paquetes <- c("sqldf", "expss", "readr", "readxl", "dplyr", "tidyr", "eeptools", "openxlsx")

cat(">> Cargando librerías necesarias...\n")
for (paquete in paquetes) {
  if (!require(paquete, character.only = TRUE)) {
    stop(paste("ERROR CRÍTICO: El paquete", paquete, "no está instalado."))
  }
}

#===============================================================================
# 3. CARGUE DE DATOS (INSUMOS)
#===============================================================================
cat("\n[0/5] Cargando base de datos insumo...\n")

input_file <- file.path("data", "JE4_INSUMO.RData")

if (file.exists(input_file)) {
  load(input_file)
  cat("   -> Datos cargados exitosamente desde:", input_file, "\n")
} else {
  stop("ERROR CRÍTICO: No se encuentra el archivo 'JE4_INSUMO.RData' en la carpeta 'data/'.")
}

#===============================================================================
# 4. EJECUCIÓN MODULAR SECUENCIAL
#===============================================================================
# Se ejecutan los scripts lógicos en orden estricto.
# local = TRUE asegura que las variables creadas se mantengan en este entorno.

# MÓDULO 1: COSTOS
cat("\n[1/5] Ejecutando cálculo de Costos y Oferta...\n")
source(file.path("modules", "1_costos.R"), local = TRUE, echo = FALSE)

# MÓDULO 2: HABILITACIÓN
cat("\n[2/5] Ejecutando reglas de Habilitación (Criterios A-I)...\n")
source(file.path("modules", "2_habilitacion.R"), local = TRUE, echo = FALSE)

# MÓDULO 3: PUNTUACIÓN
cat("\n[3/5] Ejecutando Puntuación y Ordenamiento (Ranking)...\n")
source(file.path("modules", "3_puntuacion.R"), local = TRUE, echo = FALSE)

# MÓDULO 4: ASIGNACIÓN
cat("\n[4/5] Ejecutando Algoritmo de Asignación de Cupos...\n")
cat("      (Este paso puede tardar varios minutos dependiendo del procesador)\n")
source(file.path("modules", "4_asignacion.R"), local = TRUE, echo = FALSE)

# MÓDULO 5: CIERRE
cat("\n[5/5] Generando Listas de Espera y Resultados Finales...\n")
source(file.path("modules", "5_cierre.R"), local = TRUE, echo = FALSE)

#===============================================================================
# 5. EXPORTACIÓN COMPLETA (FINALIZACIÓN)
#===============================================================================

cat("\n[6/5] Guardando archivo Excel con todas las tablas de auditoría...\n")

# Definir la ruta de salida
archivo_salida <- file.path("JE4_Resultados_Completos.xlsx")

# Creamos una lista con los 4 dataframes que existen en memoria
# El nombre a la izquierda del = será el nombre de la pestaña en Excel
lista_de_hojas <- list(
  "JE4_PER_OFERTA" = JE4_PER_OFERTA, # Resultados por aspirante
  "BASE_OFERTA"    = BASE_OFERTA,    # Control de cupos y remanentes
  "BASE_FDL"       = BASE_FDL,       # Ejecución presupuestal FDL
  "BASE_ANUAL"     = BASE_ANUAL      # Ejecución presupuestal Atenea
)

# Exportar todo en un solo paso
write.xlsx(lista_de_hojas, file = archivo_salida)

cat("\n================================================================\n")
cat(" PROCESO COMPLETADO EXITOSAMENTE \n")
cat("================================================================\n")
cat("Se ha generado el archivo:", archivo_salida, "\n")
cat("Este archivo contiene las 4 hojas idénticas a la versión original.\n")