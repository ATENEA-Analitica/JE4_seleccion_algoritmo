# Proyecto JE4: Algoritmo de Habilitación, Puntuación y Asignación de Aspirantes

<p align="center">
  <img src="https://img.shields.io/badge/Hecho%20con-R-276DC3.svg?style=for-the-badge&logo=R&logoColor=white" alt="Hecho con R">
  <img src="https://img.shields.io/badge/Estado%20-Publicado-green.svg?style=for-the-badge" alt="Estado del Proyecto">
  <img src="https://img.shields.io/badge/Versión-2025.11.19-lightgrey.svg?style=for-the-badge" alt="Versión">
</p>

<br>

## Descripción

Este repositorio contiene el código fuente en R (orquestado por `JE4_Main.R`) correspondiente al **Mecanismo de Selección de Aspirantes** de la convocatoria JE4. Su objetivo es validar requisitos, calcular puntajes y asignar cupos a los jóvenes inscritos en el programa, garantizando transparencia y reproducibilidad.

El algoritmo procesa la base de inscritos aplicando reglas de negocio estrictas divididas en tres fases fundamentales:

1.  **Habilitación:** Verificación del cumplimiento de requisitos habilitantes (Edad, Bachillerato, Inhabilidades, etc.).
2.  **Puntuación:** Cálculo del Índice de Vulnerabilidad, Mérito Académico y Trayectoria.
3.  **Asignación Presupuestal:** Distribución de cupos basada en el ordenamiento y la disponibilidad de recursos de distintas fuentes (FDL, Atenea, UAESP).

---

## Flujo del Proceso

El proyecto se ha modularizado para facilitar su auditoría y ejecución. El script maestro (`JE4_Main.R`) ejecuta secuencialmente los siguientes módulos:

### 1. Cálculo de Costos (Módulo 1)
* **Proyección Financiera:** Toma la `BASE_OFERTA` y proyecta los costos de matrícula para cada semestre.
* **Reglas de Giro:** Aplica la lógica de pagos diferenciada:
    * Pago único (100%) para semestres impares.
    * Pago dividido (80% vigencia actual / 20% vigencia futura) para semestres pares.
* **Resultado:** Genera una matriz de costos por programa y año fiscal para validar contra el presupuesto disponible.

### 2. Habilitación de Aspirantes (Módulo 2)
Verifica los criterios de exclusión e inclusión (A - I):
* **Criterio A:** Validación de residencia y procedencia del título de bachiller.
* **Criterio B:** Verificación de Pruebas Saber 11 (Estado publicado).
* **Criterio C:** Validación de edad (hasta 28 años a la fecha de corte `2025-11-19`).
* **Inhabilidades:** Cruce con bases de datos de otros programas (Jóvenes a la U, TyT, Egresados universitarios, etc.).

### 3. Puntuación y Desempate (Módulo 3)
Asigna el puntaje global a los habilitados sumando cuatro componentes:
1.  **Vulnerabilidad Estructural (C1):** Género, Etnia, Víctimas, Discapacidad, etc. (Tope 15 pts).
2.  **Vulnerabilidad Económica (C2):** Grupo Sisbén (A, B, C) o condiciones de ruralidad (Tope 40 pts).
3.  **Mérito Académico (C3):** Puntaje o Percentil Saber 11 (Tope 40 pts).
4.  **Trayectoria (C4):** Participación en programas previos o consejos de juventud (Tope 5 pts).

**Mecanismo de Desempate:**
Se aplica un ordenamiento estricto basado en Puntaje Global $\rightarrow$ Saber 11 $\rightarrow$ Sisbén $\rightarrow$ Criterio Aleatorio.
> **Nota Técnica:** Se utiliza una semilla aleatoria fija (`set.seed(20251119)`) y un ordenamiento previo por ID para garantizar que el desempate sea 100% reproducible en cualquier máquina.

### 4. Algoritmo de Asignación (Módulo 4)
Es el motor principal (`for loops`) que recorre a los aspirantes ordenados por mérito y prioridad:
1.  **Talentos Excepcionales (22% Presupuesto):** Asignación prioritaria para líneas especiales (Deportes, Cultura, Capacidades).
2.  **Línea General (78% + Excedentes):** Asignación masiva para el resto de aspirantes.
3.  **Fuentes de Financiación:** El algoritmo descuenta dinámicamente el presupuesto de tres bolsas distintas:
    * **FDL:** Fondos de Desarrollo Local (Prioridad por localidad del joven).
    * **UAESP:** Cupos específicos para población recicladora.
    * **Atenea:** Presupuesto distrital general.

### 5. Cierre y Lista de Espera (Módulo 5)
* **Lista de Espera:** Genera una lista ordenada de suplentes para cubrir posibles renuncias, duplicando el número de cupos asignados por programa.
* **Ranking Final:** Asigna el número de puesto definitivo a cada aspirante por programa.

---

## Requisitos

### Dependencias de R
El script requiere las siguientes bibliotecas para su ejecución:

```r
sqldf
expss
readr
readxl
dplyr
tidyr
eeptools
openxlsx
```

### Archivos de Entrada

El script depende de un único archivo de datos anonimizado ubicado en la carpeta `data/`:

* `JE4_INSUMO.RData`: Contiene los dataframes base (`JE4` aspirantes, `BASE_OFERTA`, `BASE_FDL`, `BASE_ANUAL`).

---

## Cómo Ejecutar

1. **Clonar el repositorio:** Descargue todos los archivos manteniendo la estructura de carpetas (`modules/`, `data/`).
2. **Verificar Insumos:** Asegúrese de que el archivo `JE4_INSUMO.RData` se encuentre dentro de la carpeta `data/`.
3. **Abrir el Proyecto:** Abra el archivo principal `JE4_Main.R` en RStudio o su entorno de R preferido.
4. **Ejecutar:**
* No es necesario configurar rutas (`setwd`), el script detecta automáticamente la raíz del proyecto.
* Ejecute todo el código de `JE4_Main.R`.


5. **Resultados:** Al finalizar, el objeto `JE4_PER_OFERTA` contendrá la asignación final. Puede exportarlo usando el comando sugerido al final del script.

---

*Este algoritmo garantiza la inmutabilidad de los resultados mediante semillas criptográficas y ordenamiento determinístico de datos.*

```