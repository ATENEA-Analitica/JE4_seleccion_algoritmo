# Mecanismo de Selección y Asignación de Cupos: Convocatoria JE4 (Jóvenes a la E)

<div align="center">

![R Version](https://img.shields.io/badge/R-4.4.0%2B-blue?style=for-the-badge&logo=r)
![License](https://img.shields.io/badge/Licencia-Propiedad%20ATENEA-red?style=for-the-badge)
![Status](https://img.shields.io/badge/Estado-Producci%C3%B3n%20Auditada-success?style=for-the-badge)
![Reproducibilidad](https://img.shields.io/badge/Reproducibilidad-renv%20%7C%20Seed-orange?style=for-the-badge)

**Agencia Distrital para la Educación Superior, la Ciencia y la Tecnología (ATENEA)** *Gerencia de Estrategia y Datos*

</div>

---

## 📋 Tabla de Contenidos

1. [Introducción y Contexto](#1-introducción-y-contexto)
2. [Arquitectura del Proyecto](#2-arquitectura-del-proyecto)
3. [Requisitos Técnicos](#3-requisitos-técnicos)
4. [Lógica Detallada del Algoritmo](#4-lógica-detallada-del-algoritmo)
    * [Fase 1: Proyección de Costos](#fase-1-proyección-de-costos-módulo-1)
    * [Fase 2: Habilitación y Reglas de Negocio](#fase-2-habilitación-y-reglas-de-negocio-módulo-2)
    * [Fase 3: Mecanismo de Puntuación y Desempate](#fase-3-mecanismo-de-puntuación-y-desempate-módulo-3)
    * [Fase 4: Motor de Asignación Iterativa](#fase-4-motor-de-asignación-iterativa-módulo-4)
    * [Fase 5: Cierre y Lista de Espera](#fase-5-cierre-y-lista-de-espera-módulo-5)
5. [Diccionario de Datos (Inputs y Outputs)](#5-diccionario-de-datos)
6. [Instrucciones de Ejecución](#6-instrucciones-de-ejecución)
7. [Garantía de Reproducibilidad](#7-garantía-de-reproducibilidad)

---

## 1. Introducción y Contexto

Este repositorio contiene la implementación técnica del **Algoritmo de Selección de Aspirantes** para la cuarta convocatoria del programa "Jóvenes a la E" (JE4). Este software es el responsable de procesar la base de datos de inscritos, validar el cumplimiento de los requisitos habilitantes, calcular el índice de vulnerabilidad y mérito, y asignar los cupos disponibles en las Instituciones de Educación Superior (IES) aliadas.

El algoritmo ha sido diseñado bajo los principios de:
* **Transparencia:** Reglas de negocio codificadas explícitamente sin "cajas negras".
* **Eficiencia:** Uso de procesamiento vectorial y SQL embebido (`sqldf`) para manejo de grandes volúmenes de datos.
* **Auditabilidad:** Generación de trazas intermedias y finales.
* **Reproducibilidad:** Uso de semillas criptográficas y gestión de entornos con `renv`.

---

## 2. Arquitectura del Proyecto

El código ha sido refactorizado desde un script monolítico a una arquitectura modular secuencial. Esto facilita la depuración y permite auditar cada etapa del proceso por separado.

```text
JE4_Seleccion_Algoritmo/
│
├── .gitignore                 # Configuración de exclusión de archivos sensibles
├── JE4_Main.R                 # 🔴 ORQUESTADOR PRINCIPAL (Entry Point)
├── JE4_Seleccion.Rproj        # Archivo de proyecto RStudio
├── README.md                  # Documentación técnica (Este archivo)
├── renv.lock                  # Manifiesto de dependencias exactas (Freeze)
│
├── data/                      # Carpeta de almacenamiento de insumos (Ignorada en git)
│   └── JE4_INSUMO.RData       # Base de datos (Aspirantes + Oferta + Presupuesto)
│
├── modules/                   # Lógica de Negocio desagregada
│   ├── 1_costos.R             # Cálculo financiero y proyección de giros
│   ├── 2_habilitacion.R       # Aplicación de reglas de exclusión (A-I)
│   ├── 3_puntuacion.R         # Cálculo de puntajes y ordenamiento (Ranking)
│   ├── 4_asignacion.R         # Motor iterativo de asignación de cupos y presupuesto
│   └── 5_cierre.R             # Generación de puestos y listas de espera
│
└── renv/                      # Librería local del proyecto (Aislada del sistema)

```

---

## 3. Requisitos Técnicos

Para garantizar la ejecución idéntica de los resultados, se deben cumplir las siguientes especificaciones:

### Hardware Recomendado

* **RAM:** Mínimo 16 GB (Recomendado 32 GB dado el uso de operaciones en memoria con `sqldf` y bucles anidados).
* **Procesador:** 4 núcleos o superior.
* **Espacio en Disco:** Al menos 1 GB libre para la generación de reportes Excel.

### Software

* **Lenguaje R:** Versión 4.4.0 o superior.
* **Gestor de Paquetes:** `renv` (versión 1.0.7+).

### Dependencias (Librerías R)

El entorno se restaura automáticamente usando `renv.lock`, pero las librerías base son:

| Librería | Versión (Aprox) | Función Principal |
| --- | --- | --- |
| `sqldf` | 0.4-11 | Ejecución de lógica condicional compleja tipo SQL (`CASE WHEN`). |
| `dplyr` | 1.1.4 | Manipulación de dataframes y agregaciones. |
| `tidyr` | 1.3.1 | Pivotaje de datos (Costos semestrales a filas). |
| `openxlsx` | 4.2.5 | Exportación de reportes finales en formato Excel. |
| `eeptools` | 1.2.5 | Cálculo preciso de edad a fecha de corte. |

---

## 4. Lógica Detallada del Algoritmo

A continuación, se describe la implementación técnica de cada módulo.

### Fase 1: Proyección de Costos (Módulo 1)

**Objetivo:** Transformar la oferta académica (que viene con costos totales o por cohorte) en un flujo de caja anualizado para validar contra el presupuesto fiscal (vigencias futuras).

**Lógica de Implementación:**

1. **Pivotaje:** La base `BASE_OFERTA` contiene columnas horizontales (`COSTO_SEM_1`, `COSTO_SEM_2`...). Se transforman a formato vertical (Long Format) usando `pivot_longer`.
2. **Regla de Giros:** Se aplica la política de pagos de Atenea:
* **Semestres Impares (1, 3, 5...):** Se paga el 100% del valor del semestre en la vigencia actual.
* **Semestres Pares (2, 4, 6...):** Se fragmenta el pago:
* `Pago 1` (80%): Se carga a la vigencia actual.
* `Pago 2` (20%): Se carga a la vigencia siguiente (se suma +9 meses a la fecha contable).




3. **Resultado:** Un dataframe `OFERTA_COSTO_EJECUCION` que detalla cuánto cuesta cada estudiante por año calendario (2025, 2026, ... 2031).

---

### Fase 2: Habilitación y Reglas de Negocio (Módulo 2)

**Objetivo:** Filtrar la base de inscritos (`JE4`) aplicando criterios excluyentes secuenciales. Si un aspirante falla en una validación, queda marcado inmediatamente y no continúa al proceso de puntuación.

**Criterios Implementados (SQL Logic):**

* **Criterio A (Validación de Título/Residencia):**
* Verifica que el colegio de graduación esté en Bogotá (Códigos DANE 11001).
* Si es validante, verifica que la prueba se haya presentado en Bogotá.
* *Excepción:* Se permiten colegios de Soacha u otros municipios si aplica a convenios específicos (regla `Convenio Región`).


* **Criterio B (Prueba Saber 11):**
* Verifica que el campo `SABER11_ESTADO_PUBLICACION` sea igual a `'PUBLICADO'`.
* Valida la existencia del `SABER11_PUNTAJE_GLOBAL`.


* **Criterio C (Edad):**
* Cálculo: `age_calc(FECHA_NACIMIENTO, '2025-11-19', units='years')`.
* Regla: `EDAD <= 28`. Si tiene 28 años y 1 día, queda inhabilitado.


* **Criterio D (Inhabilidades TyT / SENA):**
* Cruza con bases de datos del SENA. Si el aspirante tiene un contrato de aprendizaje activo que finaliza después del inicio de clases, se inhabilita.
* Verifica matrículas activas en programas Técnicos y Tecnológicos públicos.


* **Criterio H (Beneficiarios Previos):**
* Cruza contra bases de datos históricas de "Jóvenes a la U", "Fondos de Desarrollo Local" y "Universidad a tu Barrio".
* Si `RESTRICCION_JE == 'S'`, se marca como `1_ES_BENEF_JE` (Inhabilitado).



**Resultado:** Se genera la columna `HABILITADO`. Solo quienes tengan el valor `'HABILITADO'` pasan al Módulo 3.

---

### Fase 3: Mecanismo de Puntuación y Desempate (Módulo 3)

**Objetivo:** Asignar un puntaje numérico a cada aspirante habilitado para establecer un ranking de mérito y vulnerabilidad.

**Fórmula de Puntuación:**
$$ PuntajeTotal = C1 + C2 + C3 + C4 $$

#### Desglose de Componentes:

1. **C1: Vulnerabilidad Estructural (Máx 15 ptos)**
* Mujer: +7 pts
* Madre (con hijos): +5 pts (si mujer)
* Población Trans: +10 pts
* Etnia (Indígena/Afro/Raizal/Palenquero): +15 pts
* Víctimas del conflicto: +10 pts
* Discapacidad: +10 pts
* Colegios Rurales (Sumapaz/Ruralidad): +15 pts (Lista de códigos DANE específica).
* *Regla:* La suma se topa a 15. `MIN(SUM(Subcriterios), 15)`.


2. **C2: Vulnerabilidad Económica (Máx 40 ptos)**
* Sisbén A: 40 pts
* Sisbén B: 30 pts
* Sisbén C: 20 pts
* Sin Sisbén (pero colegio oficial rural): 40 pts.


3. **C3: Mérito Académico (Máx 40 ptos)**
* Basado en `SABER11_PERCENTIL_NACIONAL_GLOBAL`.
* 95-100: 40 pts
* 90-94: 35 pts
* ... (Escala descendente de 5 en 5) ...
* 50-59: 5 pts.


4. **C4: Trayectoria (Máx 5 ptos)**
* Participación en Consejos de Juventud, deportistas IDRD, o programas previos de inmersión: 5 pts.



#### Mecanismo de Ordenamiento (Ranking)

El ordenamiento es **estricto y determinístico**. Se utiliza la función `arrange` con la siguiente jerarquía de criterios:

1. `desc(PUNTAJE_GLOBAL)`: Mayor puntaje primero.
2. `desc(SABER11_PUNTAJE_GLOBAL)`: Mejor ICFES desempata.
3. `SISBEN4_Grupo` (Ascendente): Grupo A gana a B, B gana a C.
4. `SISBEN4_Nivel` (Ascendente): A1 gana a A2.
5. `desc(CRITERIO_1_VUL_ESTRUCTURAL)`: Más condiciones de vulnerabilidad desempatan.
6. `ORDENAMIENTO_D`: Prioridad a colegios oficiales sobre privados.
7. `SEMILLA` (Aleatorio): Número aleatorio asignado previamente.

**🛡️ Blindaje de Aleatoriedad:**
Para garantizar que el desempate aleatorio sea auditable, se ejecuta:

```r
JE4 <- JE4[order(JE4$ID_PERSONA), ] # Ordenar por ID único primero
set.seed(20251119)                  # Semilla fija (Fecha de cierre)
JE4$SEMILLA <- JE4$ID_PERSONA[sample(length(JE4$ID_PERSONA))]

```

Esto asegura que el mismo aspirante siempre reciba el mismo número aleatorio, sin importar el orden de carga de los datos.

---

### Fase 4: Motor de Asignación Iterativa (Módulo 4)

**Objetivo:** Distribuir los cupos disponibles respetando las preferencias de los aspirantes y las restricciones presupuestales de las tres bolsas de financiación: Atenea (Distrito), FDL (Localidades) y UAESP (Recicladores).

**Estructura del Algoritmo (Pseudocódigo):**

1. **Inicialización:** Se cargan los saldos de `BASE_FDL` y `BASE_ANUAL`.
2. **Iteración Principal:** Se ejecutan tres grandes ciclos en orden:
* `Ciclo 1`: Línea de Talentos Excepcionales (22% del Presupuesto).
* `Ciclo 2`: Línea General (78% del Presupuesto + Excedentes de Talentos).
* `Ciclo 3`: Asignación de Remanentes (Cupos sobrantes).


3. **Lógica dentro del Ciclo (Por Aspirante):**
```text
PARA CADA Aspirante EN Lista_Ordenada:
   PARA CADA Prioridad (1, 2, 3) EN Preferencias_Aspirante:

      OFERTA = Buscar programa seleccionado

      SI (Cupos_Disponibles > 0) Y (Aspirante NO Asignado):

         Calcular costo total de la carrera.

         # Validación Presupuestal Jerárquica
         SI (Localidad_Aspirante tiene Fondos FDL):
             Descontar de FDL.
             Marcar asignación como "FDL".
         SINO SI (Existe cupo UAESP y aplica):
             Descontar de UAESP.
             Marcar asignación como "UAESP".
         SINO SI (Existe cupo ATENEA):
             Descontar de ATENEA.
             Marcar asignación como "ATENEA".
         SINO:
             Marcar como "SIN_FINANCIACION" (No se asigna aunque haya cupo).

         SI (Asignado):
             Restar 1 al Cupo_Oferta.
             Marcar Aspirante como ELEGIBLE.
             ROMPER (Dejar de evaluar otras prioridades de este aspirante).

```



**Puntos Críticos:**

* **Idempotencia:** Antes de iniciar los bucles, se reinician las variables de presupuesto temporal para evitar el "doble descuento" si el script se corre parcialmente.
* **Gestión de Excedentes:** El dinero no usado en Talentos se suma automáticamente a la bolsa General al finalizar el primer ciclo.

---

### Fase 5: Cierre y Lista de Espera (Módulo 5)

**Objetivo:** Generar la lista de elegibles definitiva y los suplentes.

1. **Lista de Espera:**
* Por cada programa, se define un tamaño de lista de espera (igual al número de cupos asignados, o el doble si son pocos).
* Se seleccionan los aspirantes habilitados con estado `DISPONIBLE` (no quedaron en ninguna opción) que escogieron ese programa.
* Se ordenan según el ranking global.
* Se les asigna el estado `LISTA_ESPERA`.


2. **Ranking Definitivo (Puesto):**
* Se toma la tabla final unificada.
* Se genera un consecutivo (`row_number`) particionado por programa y ordenado por estado (Elegible > Lista Espera > No Elegible) y puntaje.
* Esto asigna el número de puesto oficial que ve el ciudadano (Ej: "Puesto 5 de 20").


3. **Exportación:** Se escribe el archivo Excel con 4 pestañas de auditoría.

---

## 5. Diccionario de Datos

### Input: `JE4_INSUMO.RData`

Contiene 4 dataframes inmutables:

1. **`JE4`**: Datos de los aspirantes (ID, Sisbén, ICFES, Localidad, etc.).
2. **`BASE_OFERTA`**: Catálogo de carreras (IDs, Costos, Cupos, Universidad).
3. **`BASE_FDL`**: Presupuesto disponible por cada una de las 20 localidades.
4. **`BASE_ANUAL`**: Presupuesto general de Atenea desagregado por año (2025-2032).

### Output: `JE4_Resultados_Completos.xlsx`

Archivo final con 4 pestañas:

| Hoja | Contenido Clave |
| --- | --- |
| **JE4_PER_OFERTA** | Resultado detallado por aspirante-programa. <br>

<br>• `ESTADO_ELEGIBLE`: Resultado final (ELEGIBLE/NO_ELEGIBLE).<br>

<br>• `ASIGNACION`: Fuente de recursos (FDL/ATENEA).<br>

<br>• `PUESTO`: Posición en el ranking. |
| **BASE_OFERTA** | Auditoría de cupos.<br>

<br>• `CUPOS_DISPONIBLES`: Cupos iniciales.<br>

<br>• `CUPOS_CONTROL`: Cupos restantes tras la ejecución. |
| **BASE_FDL** | Auditoría financiera local.<br>

<br>• `PRESUPUESTO_FDL`: Saldo final en la bolsa local. |
| **BASE_ANUAL** | Auditoría financiera distrital.<br>

<br>• `CONTROL_ATENEA`: Saldo final por vigencia fiscal. |

---

## 6. Instrucciones de Ejecución

Siga estos pasos estrictamente para replicar los resultados oficiales.

1. **Preparar el Entorno:**
* Instale R (4.4+) y RStudio.
* Clone este repositorio en su máquina local.


2. **Instalar Dependencias (renv):**
Abra el proyecto en RStudio (`JE4_Seleccion.Rproj`) y ejecute en la consola:
```r
# Esto descargará las versiones exactas de las librerías usadas en la auditoría
if (!require("renv")) install.packages("renv")
renv::restore()

```


3. **Cargar Insumos:**
Asegúrese de que el archivo `JE4_INSUMO.RData` (provisto por el equipo de datos) se encuentre en la carpeta `data/`.
*Nota: Este archivo no está en el repositorio público por Ley de Protección de Datos.*
4. **Ejecutar Algoritmo:**
Abra el archivo **`JE4_Main.R`** y haga clic en el botón "Source" o ejecute línea por línea.
* El script detectará automáticamente la ruta.
* Verá en consola el progreso de los 5 módulos.
* Tiempo estimado de ejecución: 10 - 20 minutos (dependiendo del hardware).


5. **Validar Resultados:**
Al finalizar, busque el archivo `JE4_Resultados_Completos.xlsx` en la raíz del proyecto.

---

## 7. Garantía de Reproducibilidad

Este algoritmo es determinístico. Esto significa que **siempre generará exactamente el mismo resultado** bajo las mismas entradas, gracias a:

1. **Ordenamiento Previo:** Antes de cualquier operación aleatoria, los datos se ordenan por llave primaria (`ID_PERSONA`).
2. **Semilla Fija:** Se utiliza `set.seed(20251119)` para los desempates aleatorios.
3. **Entorno Controlado:** El archivo `renv.lock` asegura que las funciones matemáticas de las librerías no cambien por actualizaciones de software.

---

**Desarrollado por:** SAIGC - ATENEA

**Fecha de Publicación:** Enero 2026
```