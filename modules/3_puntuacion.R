#===============================================================================
# MÓDULO 3: PUNTUACIÓN, DESEMPATE Y PREPARACIÓN DE ELEGIBLES
#===============================================================================
# Este módulo calcula los puntajes de vulnerabilidad, mérito y trayectoria.
# Aplica los criterios de desempate (incluyendo el aleatorio) para generar el 
# ranking definitivo (JE4_LLAVE_PER). Finalmente, prepara el dataframe TMP_ELEGIBLE
# aplicando filtros específicos de las IES (ej. Uniandes).
#===============================================================================

cat(">> Iniciando cálculo de puntajes y ordenamiento...\n")

#=================================================================================================================================
#         CALCULO CRITERIOS DE PUNTUACION
# 5.1.4. Actividad 2. Aplicación del mecanismo de asignación de cupos.
#=================================================================================================================================

#-------------------------------------------------------------------------------
# CRITERIO 1 : Vulnerabilidad estructural (Acumulable hasta 15 puntos)
#-------------------------------------------------------------------------------

JE4 <- sqldf("SELECT *,
                     CASE WHEN SEXO IN ('MUJER') THEN 7 else 0 END C1_1, 
                     CASE WHEN SEXO IN ('MUJER') AND INFO_HIJOS IS NOT NULL AND INFO_HIJOS !='SINHIJOS' AND ATENEA_PUNTUA_HIJOS == 'S'  THEN 5 else 0 END C1_2,
                     CASE WHEN IDENTIDAD_GENERO IN ('HOMBRE TRANSGENERO', 'MUJER TRANSGENERO') THEN 10 else 0 END C1_3,
                     CASE WHEN ETNIA != 'NINGUNO' AND ATENEA_PUNTUA_ETNIA =='S' THEN 15 else 0 END C1_4,
                     CASE WHEN RA_VICTIMAS =='S'                        THEN 10 ELSE 0 END C1_5,  
                     CASE WHEN RA_VIOLENCIA_GENERO =='S'                THEN 10 ELSE 0 END C1_6,
                     CASE WHEN RA_REINCORPORADOS_REINSERTADOS =='S'     THEN 10 ELSE 0 END C1_7,  
                     CASE WHEN RA_DISCAPACIDAD_MINSALUD =='S'           THEN 10 ELSE 0 END C1_8,
                     CASE WHEN RA_MINDEFENSA_LEY1699 =='S'              THEN 10 ELSE 0 END C1_9,
                     CASE WHEN UAESP is not null                        THEN 15 ELSE 0 END C1_10,
                     
                     --Egresados colegios oficiales Localidad Sumapaz o en zonas rurales a más de 3 km
                     CASE WHEN SIMAT_GM_CODIGO_DANE_SEDE is not null AND  SIMAT_GM_CODIGO_DANE_SEDE in (211850001473,211850000833,211001076346,211850000094,211850000876,211001027485,211850001121,211850001171) THEN 15
                          WHEN MEN_GM_CODIGO_DANE_SEDE is not null AND  MEN_GM_CODIGO_DANE_SEDE in (211850001473,211850000833,211001076346,211850000094,211850000876,211001027485,211850001121,211850001171) THEN 15
                                                                                                        
                           ELSE 0 END C1_11
                     
                     FROM JE4")

# SE TOTALIZAN EL CALCULO DE LAS VARIABLES QUE CONFORMAN EL CRITERIO
JE4$C1_TOTAL <- JE4$C1_1 + JE4$C1_2 + JE4$C1_3 + JE4$C1_4 +  JE4$C1_5 + JE4$C1_6 + JE4$C1_7 + JE4$C1_8 + JE4$C1_9 + JE4$C1_10 + JE4$C1_11
 
# Se calcula el criterio teniendo en cuenta que es Acumulable hasta 15 puntos
JE4 <- sqldf("SELECT *,
                   CASE 
                        WHEN C1_TOTAL > 15 THEN 15 ELSE C1_TOTAL END CRITERIO_1_VUL_ESTRUCTURAL
                   FROM JE4")

#-------------------------------------------------------------------------------
# CRITERIO 2 : Vulnerabilidad económica- No acumulable - Hasta 40 puntos
#-------------------------------------------------------------------------------

# CALCULO PERSONA CON SISBEN
JE4 <- sqldf("SELECT *,
                     CASE WHEN SISBEN4_Grupo  =='A'  THEN 40  
                          WHEN SISBEN4_Grupo  =='B'  THEN 30
                          WHEN SISBEN4_Grupo  =='C'  THEN 20
                          ELSE 0 END C2_1
                     FROM JE4")

# CALCULO PERSONA SIN SISBEN
JE4 <- sqldf("SELECT *,
                     CASE 
                          --GRADUADOS SIMAT (OFICIAL-RURAL)
                          WHEN C2_1==0 AND SISBEN4_Grupo =='NA' AND SIMAT_GM_SECTOR =='OFICIAL' AND SIMAT_GM_ZONA == 'RURAL'  THEN 40
                          --GRADUADOS MEN (OFICIAL-RURAL)
                          WHEN C2_1==0 AND SISBEN4_Grupo =='NA' AND MEN_GM_SECTOR =='OFICIAL' AND MEN_GM_ZONA == 'RURAL'  THEN 40
                          
                          -- ETNIA INDIGENA
                            WHEN C2_1==0 AND SISBEN4_Grupo =='NA' AND ETNIA =='INDIGENA' AND ATENEA_PUNTUA_ETNIA =='S'  THEN 30
                            
                          --GRADUADOS SIMAT
                          WHEN C2_1==0 AND SISBEN4_Grupo =='NA' AND SIMAT_GM_SECTOR =='OFICIAL' THEN 15
                          --GRADUADOS MEN
                          WHEN C2_1==0 AND SISBEN4_Grupo =='NA' AND MEN_GM_SECTOR =='OFICIAL' THEN 15
                          
                          ELSE 0 END C2_2
                     FROM JE4")

# LA SUMATORIA DE LOS CALCULOS DEFINE EL CRITERIO 2
JE4$CRITERIO_2_VUL_ECONOMICA <- JE4$C2_1 + JE4$C2_2

# Detalle descriptivo del Criterio 2 (Para reportes)
JE4 <- sqldf("SELECT *,
                     CASE WHEN SISBEN4_Grupo  =='A'  THEN 'SISBEN A'  
                          WHEN SISBEN4_Grupo  =='B'  THEN 'SISBEN B'
                          WHEN SISBEN4_Grupo  =='C'  THEN 'SISBEN C'
                          ELSE '0' END DTLL_CRITERIO_2_VUL_ECONOMICA
                     FROM JE4")

JE4[JE4$DTLL_CRITERIO_2_VUL_ECONOMICA=="0" & JE4$C2_2==40, "DTLL_CRITERIO_2_VUL_ECONOMICA"] <-"Personas sin SISBEN egresadas de colegio oficial rural"
JE4[JE4$DTLL_CRITERIO_2_VUL_ECONOMICA=="0" & JE4$C2_2==15, "DTLL_CRITERIO_2_VUL_ECONOMICA"] <-"Personas sin SISBEN egresadas de colegio oficial urbano"
JE4[JE4$DTLL_CRITERIO_2_VUL_ECONOMICA=="0" & JE4$C2_2==30, "DTLL_CRITERIO_2_VUL_ECONOMICA"] <-"Aspirantes con pertenencia étnica indígena sin SISBEN"
JE4[JE4$DTLL_CRITERIO_2_VUL_ECONOMICA=="0", "DTLL_CRITERIO_2_VUL_ECONOMICA"] <-NA

#-------------------------------------------------------------------------------
# CRITERIO 3 : Mérito académico
#-------------------------------------------------------------------------------
JE4 <- sqldf("SELECT *,
                     CASE 
                     
                     --POR PERCENTIL
                     WHEN SABER11_PERIODO >= 20161 AND SABER11_PERCENTIL_NACIONAL_GLOBAL between 95 and 100 THEN 40
                     WHEN SABER11_PERIODO >= 20161 AND SABER11_PERCENTIL_NACIONAL_GLOBAL between 90 and 94 THEN 35
                     WHEN SABER11_PERIODO >= 20161 AND SABER11_PERCENTIL_NACIONAL_GLOBAL between 85 and 89 THEN 30
                     WHEN SABER11_PERIODO >= 20161 AND SABER11_PERCENTIL_NACIONAL_GLOBAL between 80 and 84 THEN 25
                     WHEN SABER11_PERIODO >= 20161 AND SABER11_PERCENTIL_NACIONAL_GLOBAL between 75 and 79 THEN 20
                     WHEN SABER11_PERIODO >= 20161 AND SABER11_PERCENTIL_NACIONAL_GLOBAL between 70 and 74 THEN 15
                     WHEN SABER11_PERIODO >= 20161 AND SABER11_PERCENTIL_NACIONAL_GLOBAL between 60 and 69 THEN 10
                     WHEN SABER11_PERIODO >= 20161 AND SABER11_PERCENTIL_NACIONAL_GLOBAL between 50 and 59 THEN 5
                     
                     --POR PUESTO
                     WHEN SABER11_PERIODO < 20161 AND SABER11_PUESTO between 1 and 50 THEN 40
                     WHEN SABER11_PERIODO < 20161 AND SABER11_PUESTO between 51 and 100 THEN 35
                     WHEN SABER11_PERIODO < 20161 AND SABER11_PUESTO between 101 and 150 THEN 30
                     WHEN SABER11_PERIODO < 20161 AND SABER11_PUESTO between 151 and 200 THEN 25
                     WHEN SABER11_PERIODO < 20161 AND SABER11_PUESTO between 201 and 250 THEN 20
                     WHEN SABER11_PERIODO < 20161 AND SABER11_PUESTO between 251 and 350 THEN 15
                     WHEN SABER11_PERIODO < 20161 AND SABER11_PUESTO between 351 and 450 THEN 10
                     WHEN SABER11_PERIODO < 20161 AND SABER11_PUESTO between 451 and 499 THEN 5
                   
                     ELSE 0 END CRITERIO_3_MERITO_ACADEMICO
                     FROM JE4")

# Detalle descriptivo del Criterio 3 (Para reportes)
JE4 <- sqldf("SELECT *,
                     CASE 
                     
                     --POR PERCENTIL
                     WHEN SABER11_PERIODO >= 20161 AND SABER11_PERCENTIL_NACIONAL_GLOBAL between 95 and 100 THEN 'Percentil 95 a 100'
                     WHEN SABER11_PERIODO >= 20161 AND SABER11_PERCENTIL_NACIONAL_GLOBAL between 90 and 94 THEN 'Percentil 90 a 94'
                     WHEN SABER11_PERIODO >= 20161 AND SABER11_PERCENTIL_NACIONAL_GLOBAL between 85 and 89 THEN 'Percentil 85 a 89'
                     WHEN SABER11_PERIODO >= 20161 AND SABER11_PERCENTIL_NACIONAL_GLOBAL between 80 and 84 THEN 'Percentil 80 a 84'
                     WHEN SABER11_PERIODO >= 20161 AND SABER11_PERCENTIL_NACIONAL_GLOBAL between 75 and 79 THEN 'Percentil 75 a 79'
                     WHEN SABER11_PERIODO >= 20161 AND SABER11_PERCENTIL_NACIONAL_GLOBAL between 70 and 74 THEN 'Percentil 70 a 74'
                     WHEN SABER11_PERIODO >= 20161 AND SABER11_PERCENTIL_NACIONAL_GLOBAL between 60 and 69 THEN 'Percentil 60 a 69'
                     WHEN SABER11_PERIODO >= 20161 AND SABER11_PERCENTIL_NACIONAL_GLOBAL between 50 and 59 THEN 'Percentil 50 a 59'
                     WHEN SABER11_PERIODO >= 20161 THEN 'Percentil Menor a 50'
                     
                     --POR PUESTO
                     WHEN SABER11_PERIODO < 20161 AND SABER11_PUESTO between 1 and 50 THEN 'Puesto 1 a 50'
                     WHEN SABER11_PERIODO < 20161 AND SABER11_PUESTO between 51 and 100 THEN 'Puesto 51 a 100'
                     WHEN SABER11_PERIODO < 20161 AND SABER11_PUESTO between 101 and 150 THEN 'Puesto 101 a 150'
                     WHEN SABER11_PERIODO < 20161 AND SABER11_PUESTO between 151 and 200 THEN 'Puesto 151 a 200'
                     WHEN SABER11_PERIODO < 20161 AND SABER11_PUESTO between 201 and 250 THEN 'Puesto 201 a 250'
                     WHEN SABER11_PERIODO < 20161 AND SABER11_PUESTO between 251 and 350 THEN 'Puesto 251 a 350'
                     WHEN SABER11_PERIODO < 20161 AND SABER11_PUESTO between 351 and 450 THEN 'Puesto 351 a 450'
                     WHEN SABER11_PERIODO < 20161 AND SABER11_PUESTO between 451 and 499 THEN 'Puesto 451 a 499'
                    WHEN SABER11_PERIODO < 20161 THEN 'Puesto Mayor a 499'
                   
                     ELSE 'Sin Prueba Saber 11' END DTLL_CRITERIO_3_MERITO_ACADEMICO
                     FROM JE4")

#-------------------------------------------------------------------------------
# CRITERIO 4 : Fomento a trayectorias- No acumulable Hasta 5 puntos
#-------------------------------------------------------------------------------

JE4 <- sqldf("SELECT *,
                     CASE WHEN RESTRICCION_JE =='NA'  THEN 5
                          WHEN RESTRICCION_UTC =='NA'  THEN 5
                          WHEN RA_CONSEJERO_JUVENTUD_ELECTO =='S'  THEN 5
                          WHEN RA_DEPORTISTA_IDRD  =='S'  THEN 5
                          WHEN RA_JOVENES_OPORTUNIDADES  =='S'  THEN 5
                          
                          ELSE 0 END CRITERIO_4_TRAYECTORIA
                     FROM JE4")

#-------------------------------------------------------------------------------
# SUMATORIA CRITERIOS PARA PUNTAJE_GLOBAL
#-------------------------------------------------------------------------------
JE4$CRITERIO_1_VUL_ESTRUCTURAL <- as.double(JE4$CRITERIO_1_VUL_ESTRUCTURAL)
JE4$CRITERIO_2_VUL_ECONOMICA <- as.double(JE4$CRITERIO_2_VUL_ECONOMICA)
JE4$CRITERIO_3_MERITO_ACADEMICO <- as.double(JE4$CRITERIO_3_MERITO_ACADEMICO)
JE4$CRITERIO_4_TRAYECTORIA <- as.double(JE4$CRITERIO_4_TRAYECTORIA)

JE4$PUNTAJE_GLOBAL <- JE4$CRITERIO_1_VUL_ESTRUCTURAL + JE4$CRITERIO_2_VUL_ECONOMICA + JE4$CRITERIO_3_MERITO_ACADEMICO + JE4$CRITERIO_4_TRAYECTORIA


#-------------------------------------------------------------------------------
# ORDENAMIENTO
# Criterios de desempate.
#-------------------------------------------------------------------------------

#-------------------------------------------------------------------------------
# 9.De persistir el empate, la Agencia aplicará la priorización aleatoria por medio de una herramienta estadística.
# SEMILLA 2025-11-19 (Cierre de convocatoria)
#-------------------------------------------------------------------------------

# !!! BLINDAJE DE REPRODUCIBILIDAD !!!
# Se ordena el dataframe por ID_PERSONA para asegurar que el sample aleatorio sea determinístico
# independiente del orden de carga de los datos originales.
JE4 <- JE4[order(JE4$ID_PERSONA), ]

set.seed(20251119)
JE4$SEMILLA <-  JE4$ID_PERSONA[sample(length(JE4$ID_PERSONA))]

#d)Se privilegiará el ingreso de egresados de colegios oficiales.
#----------------------------------
JE4$ORDENAMIENTO_D <-3
JE4[!is.na(JE4$SIMAT_GM_SECTOR) & JE4$SIMAT_GM_SECTOR=="OFICIAL", "ORDENAMIENTO_D" ] <- 1 
JE4[!is.na(JE4$SIMAT_GM_SECTOR) & JE4$SIMAT_GM_SECTOR!="OFICIAL", "ORDENAMIENTO_D" ] <- 2 
JE4[!is.na(JE4$MEN_GM_SECTOR) & JE4$MEN_GM_SECTOR=="OFICIAL", "ORDENAMIENTO_D" ] <- 1 
JE4[!is.na(JE4$MEN_GM_SECTOR) & JE4$MEN_GM_SECTOR!="OFICIAL", "ORDENAMIENTO_D" ] <- 2 

#----------------------------------------
# VARIABLES PARA ORDENAMIENTO_GENERAL
# 5.1.4.2. Aplicación de criterios de desempate
#----------------------------------------
TMP <- JE4[JE4$SUBLINEA_TALENTOS=="GENERAL",c("ID_PERSONA","SUBLINEA_TALENTOS","PUNTAJE_GLOBAL","SABER11_PUNTAJE_GLOBAL","SISBEN4_Grupo","SISBEN4_Nivel","CRITERIO_1_VUL_ESTRUCTURAL","ORDENAMIENTO_D","VOTO","SEMILLA")] 

ORDENAMIENTO_GENERAL <-TMP %>%  arrange(desc(PUNTAJE_GLOBAL),
                                desc(SABER11_PUNTAJE_GLOBAL),
                                SISBEN4_Grupo, SISBEN4_Nivel, 
                                desc(CRITERIO_1_VUL_ESTRUCTURAL),
                                ORDENAMIENTO_D,
                                desc(VOTO),
                                SEMILLA, na.last=TRUE)

ORDENAMIENTO_GENERAL$JE4_LLAVE_PER <- as.double(row.names(ORDENAMIENTO_GENERAL)) 


#----------------------------------------
# VARIABLES PARA ORDENAMIENTO_TALENTOS
# 5.2.4.2. Aplicación de criterios de desempate para la Línea Talentos Excepcionales
#----------------------------------------
TMP <- JE4[JE4$SUBLINEA_TALENTOS!="GENERAL",c("ID_PERSONA","SUBLINEA_TALENTOS","SABER11_PUNTAJE_GLOBAL","SISBEN4_Grupo","SISBEN4_Nivel","CRITERIO_1_VUL_ESTRUCTURAL","VOTO","SEMILLA")] 

ORDENAMIENTO_TALENTOS <-TMP %>%  arrange(desc(SABER11_PUNTAJE_GLOBAL),
                                        SISBEN4_Grupo, SISBEN4_Nivel, 
                                        desc(CRITERIO_1_VUL_ESTRUCTURAL),
                                        desc(VOTO),
                                        SEMILLA, na.last=TRUE)

ORDENAMIENTO_TALENTOS$JE4_LLAVE_PER <- as.double(row.names(ORDENAMIENTO_TALENTOS)) 

#PEGAR RESULTADO A DATAFRAME PERSONA UNICA
ORDENAMIENTO <- union_all(ORDENAMIENTO_GENERAL[,c("ID_PERSONA","JE4_LLAVE_PER")],ORDENAMIENTO_TALENTOS[,c("ID_PERSONA","JE4_LLAVE_PER")] )

JE4<- merge(x=JE4, y=ORDENAMIENTO[,c("ID_PERSONA","JE4_LLAVE_PER")], by="ID_PERSONA", all = FALSE)


#=================================================================================================================================
# PREPARACIÓN PARA ASIGNACION DE ELEGIBLES (VALIDACIONES IES)
#=================================================================================================================================

# PEGAR ESTADO DE HABILITACION, ORDENAMIENTO, MARCA UAESP
JE4_PER_OFERTA <- merge(x=JE4_PER_OFERTA, y=JE4[,c("JE4_LLAVE_PER","ID_PERSONA","HABILITADO","UAESP")], by="ID_PERSONA", all = FALSE )

# CONSTRUCCION DATAFRAME DE HABILITADOS POR PERSONA
TMP_ELEGIBLE<- JE4_PER_OFERTA[JE4_PER_OFERTA$HABILITADO=="HABILITADO" 
                                     , c("JE4_LLAVE_PER","ID_OFERTA_PROGRAMA", "PRIORIDAD","CODIGO_SNIES_IES", "NOMBRE_INSTITUCION_SUPERIOR","CODIGO_SNIES_PROGRAMA","NOMBRE_PROGRAMA","NIVEL_FORMACION", "ID_PERSONA","ID_PERSONA_OFERTA","codloc","LOCALIDAD","UAESP", "HABILITADO")]

#-----------------------------------------------------------
# VALIDACIONES POR CONDICIONES ESPECIFICAS IES Y PROGRAMAS
#-----------------------------------------------------------

TMP_ELEGIBLE <- merge(x=TMP_ELEGIBLE, y=JE4[,c("ID_PERSONA","SUBLINEA_TALENTOS", "VALIDACION_ICFES_REGISTRO_SNP","SABER11_PERIODO","SABER11_PUNTAJE_GLOBAL")], by="ID_PERSONA", all = FALSE)


TMP_ELEGIBLE$HABILITADO_IES <- NA

# UNIVERSIDAD DE LOS ANDES
# INGENIERIAS y ECONOMIA
TMP_ELEGIBLE[TMP_ELEGIBLE$CODIGO_SNIES_IES==1813 & TMP_ELEGIBLE$SUBLINEA_TALENTOS=="GENERAL" & TMP_ELEGIBLE$CODIGO_SNIES_PROGRAMA %in% c(1535,1541,4690) &  !is.na(TMP_ELEGIBLE$SABER11_PUNTAJE_GLOBAL) & TMP_ELEGIBLE$SABER11_PUNTAJE_GLOBAL >=370, "HABILITADO_IES"] <- "1-HABILITADO"
TMP_ELEGIBLE[TMP_ELEGIBLE$CODIGO_SNIES_IES==1813 & TMP_ELEGIBLE$SUBLINEA_TALENTOS=="GENERAL" & is.na(TMP_ELEGIBLE$HABILITADO_IES), "HABILITADO_IES"] <-"2-INHABILITA_CRITERIO_IES" 

# MARCACION VACIOS COMO HABILITADO
TMP_ELEGIBLE[is.na(TMP_ELEGIBLE$HABILITADO_IES), "HABILITADO_IES"] <- "0-NOAPLICA"

# PEGUE RESULTADO HABILITADO IES
JE4_PER_OFERTA <- merge(x=JE4_PER_OFERTA, y=TMP_ELEGIBLE[,c("ID_PERSONA_OFERTA","HABILITADO_IES")],  by="ID_PERSONA_OFERTA", all.x = TRUE )

# EXCLUIR REGISTROS QUE NO CUMPLEN LOS CRITERIOS DE LAS IES
TMP_ELEGIBLE <- TMP_ELEGIBLE[TMP_ELEGIBLE$HABILITADO_IES != "2-INHABILITA_CRITERIO_IES",]

# CREACION VARIABLE PARA EL CALCULO DE ELEGIBLES
TMP_ELEGIBLE$ELEGIBLE <- NA
TMP_ELEGIBLE$ASIGNACION <- NA

#CRACION DE GRUPO
TMP_ELEGIBLE$GRUPO_TALENTO <- 0
TMP_ELEGIBLE[TMP_ELEGIBLE$SUBLINEA_TALENTOS=="TALENTOS-CAPACIDADES", "GRUPO_TALENTO"] <-4
TMP_ELEGIBLE[TMP_ELEGIBLE$SUBLINEA_TALENTOS=="TALENTOS-DEPORTES", "GRUPO_TALENTO"] <-3
TMP_ELEGIBLE[TMP_ELEGIBLE$SUBLINEA_TALENTOS=="TALENTOS-CULTURA", "GRUPO_TALENTO"] <-2
TMP_ELEGIBLE[TMP_ELEGIBLE$SUBLINEA_TALENTOS!="GENERAL" & TMP_ELEGIBLE$CODIGO_SNIES_PROGRAMA %in% c(1295,1779,2518,4911,5116,20044), "GRUPO_TALENTO"] <-1

cat(">> Módulo 3 completado: Puntajes asignados y aspirantes ordenados.\n")