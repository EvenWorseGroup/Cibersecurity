# PROTOCOL GENESIS

### Windows Security Policy Management & Defensive Intelligence

**An Even Worse Group community project — EWG-002**

![Status](https://img.shields.io/badge/Status-Architecture%20%26%20Design-orange)
![Platform](https://img.shields.io/badge/Target-Windows%20Server%202019-blue)
![Language](https://img.shields.io/badge/Language-C%23-512BD4)
![Architecture](https://img.shields.io/badge/Architecture-Modular-333333)
![Community](https://img.shields.io/badge/Community-Even%20Worse%20Group-black)

*Understand the system. Define its boundaries. Control its evolution.*

---

## ¿Qué es Génesis?

Génesis es un proyecto comunitario orientado al desarrollo de una aplicación de escritorio para la administración, análisis y endurecimiento de políticas de seguridad en sistemas Windows.

Su propósito es proporcionar al administrador una visión comprensible del estado de seguridad del sistema, permitiéndole diseñar, validar y aplicar políticas defensivas de manera controlada, trazable y recuperable.

Génesis busca aprovechar los mecanismos de seguridad nativos de Windows mediante una arquitectura modular, evitando dependencias innecesarias y operaciones privilegiadas permanentes.

## Estado del proyecto

**Fase 0 — Architecture & Design**

Actualmente, Génesis se encuentra en su etapa fundacional. Las capacidades descritas representan objetivos de desarrollo y no funcionalidades implementadas.

### Documento fundacional

**[GENESIS — Architecture & Vision v0.1](./GENESIS_ARCHITECTURE_AND_VISION_v0.1.md)**

Este documento constituye la referencia principal del proyecto y reúne:

- Arquitectura propuesta.
- Visión y objetivos.
- Catálogo de funcionalidades.
- Ideas experimentales y futuras.
- Modelo de amenazas.
- Fronteras de confianza.
- Estrategia de desarrollo.
- Criterios de seguridad y recuperación.

## Arquitectura conceptual

| Módulo | Responsabilidad |
|---|---|
| FOUNDATION | Arquitectura, contratos y fundamentos. |
| LENS | Inspección del sistema y sus capacidades. |
| LEX | Motor de políticas y análisis de reglas. |
| AEGIS | Ejecución segura, Lockout Guard y recuperación. |
| PRISM | Interfaz gráfica y experiencia del operador. |
| VIGIL | Inteligencia defensiva, MITRE ATT&CK y telemetría. |
| CRUCIBLE | Pruebas, validación e integración. |

## Capacidades proyectadas

- Administración avanzada de Windows Firewall.
- Creación de perfiles defensivos personalizados.
- Análisis de conflictos entre políticas.
- Vista previa del impacto de los cambios.
- Prevención de bloqueos administrativos mediante Lockout Guard.
- Gestión de mitigaciones nativas y reglas ASR.
- Ejecución privilegiada puntual mediante UAC.
- Auditoría, respaldo y recuperación de configuraciones.
- Playbooks defensivos relacionados con MITRE ATT&CK.
- Integración con Microsoft Defender y fuentes nativas de telemetría.
- Inspección de memoria bajo demanda.

Génesis no pretende sustituir inicialmente un antivirus, EDR o SIEM. Su objetivo es proporcionar una capa de administración e inteligencia sobre las capacidades defensivas existentes.

## Ciclos de desarrollo

| Ciclo | Objetivo |
|---|---|
| R1 — FOUNDATION | Conocer, inspeccionar y representar el sistema. |
| R2 — ENFORCEMENT | Administrar políticas de manera controlada. |
| R3 — INTELLIGENCE | Incorporar inteligencia defensiva y análisis avanzado. |

## Principios de diseño

1. Mínimo privilegio.
2. Seguridad verificable.
3. Modularidad.
4. Transparencia operativa.
5. Recuperación y trazabilidad.
6. Respeto a las políticas administrativas del sistema.
7. Desarrollo comunitario basado en evidencia.

## Origen e historia

Génesis tiene su origen en **ClínicaLab**, un proyecto académico de ciberseguridad desarrollado alrededor de Windows Server 2019, seguridad de aplicaciones, control de acceso, recuperación de información y validación de controles defensivos.

El historial académico y las contribuciones originales se conservan en las referencias históricas del repositorio.

Génesis representa una nueva etapa del proyecto, con una arquitectura y un propósito independientes de la implementación clínica original.

## Desarrollo comunitario

Génesis forma parte del ecosistema de proyectos de [Even Worse Group](https://github.com/EvenWorseGroup).

Las propuestas arquitectónicas, nuevas funcionalidades y decisiones técnicas podrán discutirse colectivamente. Las contribuciones estarán sujetas a revisión, validación técnica y aprobación administrativa.

La licencia y las condiciones de distribución se definirán antes de publicar una versión comunitaria.

---

**PROTOCOL GENESIS**

*Security begins with understanding.*

**Even Worse Group — EWG-002**