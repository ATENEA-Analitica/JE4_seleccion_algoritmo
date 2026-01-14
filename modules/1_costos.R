#===============================================================================
# MÓDULO 1: CÁLCULO DE COSTOS Y PROYECCIÓN DE EJECUCIÓN
#===============================================================================
# Este módulo toma la BASE_OFERTA y desagrega los costos por semestre.
# Aplica la lógica de pagos (Pago 1 y Pago 2) para definir el flujo de caja
# por vigencia (Año de ejecución).
#===============================================================================

cat(">> Procesando Base de Oferta y Costos...\n")

# 1. SELECCIÓN DE VARIABLES DE COSTO
#-------------------------------------------------------------------------------
# Se toman las columnas relevantes de la base de oferta original
# Indices 1 (ID), 13 (Periodos Referencia), 17:31 (Costos por periodo)
OFERTA_COSTO <- BASE_OFERTA[,c(1,13,17:31)]

# Transponer de formato ancho (columnas por semestre) a formato largo
OFERTA_COSTO <- pivot_longer(OFERTA_COSTO, 
                             cols = 3:16, 
                             names_to = "SEMESTRE", 
                             values_to = "COSTO_SEMESTRE_ATENEA")

# 2. LIMPIEZA Y ORDENAMIENTO
#-------------------------------------------------------------------------------
# Transformar la variable SEMESTRE a solo numérico (eliminar texto "Semestre 1" -> 1)
OFERTA_COSTO$SEMESTRE <- gsub("\\D", "", OFERTA_COSTO$SEMESTRE)
OFERTA_COSTO$SEMESTRE <- as.double(OFERTA_COSTO$SEMESTRE)

# Creación de secuencia de ordenamiento por programa
OFERTA_COSTO <- OFERTA_COSTO %>% 
  group_by(ID_OFERTA_PROGRAMA) %>%  
  mutate(SECUENCIA_SEMESTRES = order(SEMESTRE))

# Depurar semestres que exceden la duración del programa (Periodos Referencia)
OFERTA_COSTO <- OFERTA_COSTO[OFERTA_COSTO$SECUENCIA_SEMESTRES <= OFERTA_COSTO$`Periodos Referencia`, ]

# 3. LÓGICA DE EJECUCIÓN DE PAGOS
#-------------------------------------------------------------------------------
# Se duplica la estructura para calcular la dispersión de pagos
OFERTA_COSTO_EJECUCION <- OFERTA_COSTO
OFERTA_COSTO_EJECUCION$ANIO_SEMESTRE_EJECUCION <- OFERTA_COSTO_EJECUCION$SEMESTRE

# Inicialización de pagos
OFERTA_COSTO_EJECUCION$Pago1 <- 1
OFERTA_COSTO_EJECUCION$Pago2 <- .2

# REGLA DE NEGOCIO:
# - Semestres PARES: El Pago 1 es el 80%
# - Semestres IMPARES: El Pago 2 es el 0% (Se paga todo en el Pago 1)
semestres_pares <- c(2,4,6,8,10,12)

OFERTA_COSTO_EJECUCION[OFERTA_COSTO_EJECUCION$SECUENCIA_SEMESTRES %in% semestres_pares, "Pago1" ] <- .8
OFERTA_COSTO_EJECUCION[!OFERTA_COSTO_EJECUCION$SECUENCIA_SEMESTRES %in% semestres_pares, "Pago2" ] <- 0

# Transponer los pagos a filas individuales
# Nota: Usamos nombres de columnas explícitos para mayor seguridad que los índices numéricos
OFERTA_COSTO_EJECUCION <- pivot_longer(OFERTA_COSTO_EJECUCION, 
                                       cols = c("Pago1", "Pago2"), 
                                       names_to = "NUMERO_PAGO", 
                                       values_to = "PORCENTAJE_PAGO")

# Se depuran los porcentajes del 0% (pagos inexistentes)
OFERTA_COSTO_EJECUCION <- OFERTA_COSTO_EJECUCION[OFERTA_COSTO_EJECUCION$PORCENTAJE_PAGO > 0,]

# 4. CÁLCULO FINAL DE COSTOS POR GIRO
#-------------------------------------------------------------------------------
# Calcular el valor monetario real del giro
OFERTA_COSTO_EJECUCION$COSTO_SEMESTRE_ATENEA_PAGO <- OFERTA_COSTO_EJECUCION$COSTO_SEMESTRE_ATENEA * OFERTA_COSTO_EJECUCION$PORCENTAJE_PAGO

# REGLA DE VIGENCIA:
# El Pago 2 pasa al siguiente periodo fiscal. Se suma constante = 9 meses/periodo contable aprox.
OFERTA_COSTO_EJECUCION[OFERTA_COSTO_EJECUCION$NUMERO_PAGO=="Pago2", "ANIO_SEMESTRE_EJECUCION" ] <- OFERTA_COSTO_EJECUCION[OFERTA_COSTO_EJECUCION$NUMERO_PAGO=="Pago2", "ANIO_SEMESTRE_EJECUCION" ] + 9

# Extraer el Año de Ejecución
OFERTA_COSTO_EJECUCION$ANIO_EJECUCION <- substr(OFERTA_COSTO_EJECUCION$ANIO_SEMESTRE_EJECUCION, 1, 4)

# Creación variable de ordenamiento final para el algoritmo de asignación
OFERTA_COSTO_EJECUCION <- OFERTA_COSTO_EJECUCION %>% 
  group_by(ID_OFERTA_PROGRAMA) %>%  
  mutate(ID_ORDEN = order(SEMESTRE, ANIO_SEMESTRE_EJECUCION))

cat(">> Módulo 1 completado: Costos de oferta calculados.\n")