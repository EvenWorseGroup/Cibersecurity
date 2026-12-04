# PROTOCOLO GÉNESIS

**EWG-002 — Even Worse Group**  
**Documento fundacional: visión, arquitectura y registro de ideas**  
Versión 0.1 · 2026-12-03 (fecha local de la decisión)  
Estado: concepto aprobado; arquitectura propuesta, pendiente de validación e implementación.

> Génesis es una aplicación de escritorio para comprender, planificar, administrar y verificar políticas defensivas locales de Windows. Aprovecha mecanismos nativos del sistema operativo, conserva evidencia de sus operaciones y prioriza la prevención de cambios inseguros y la recuperación verificable.

## 1. Origen y decisiones

Génesis sucede al laboratorio académico ClínicaLab, alojado anteriormente como Cibersecurity. No pretende convertir su API clínica en una aplicación de escritorio mediante un refactor. Se trata de un producto nuevo dentro del mismo repositorio, conservando la historia y aprovechando patrones de diseño y conocimientos adquiridos.

Decisiones adoptadas en la conversación fundacional:

- Nombre oficial: Génesis; denominación documental: Protocolo Génesis. Identificador EWG-002.
- Desarrollo de escritorio orientado a políticas defensivas personalizadas, con administración local como primer alcance.
- Preservar las ramas académicas y desarrollar el nuevo producto desde `main`, sin fusionar el árbol de ClínicaLab ni crear una historia huérfana.
- Documentación antes de implementación. El iniciador del proyecto construirá una pequeña base cuando disponga de tiempo; no se asignan tareas ni fechas al resto de la comunidad todavía.
- Conservar todas las ideas de la lluvia de ideas, incluidas aquellas que no formen parte del MVP. Su inclusión en este documento no autoriza su implementación ni implica compromiso de lanzamiento.
- Aprovechar mecanismos nativos de seguridad Windows; evitar un antivirus o EDR propio como requisito del núcleo.

**Estados utilizados en este documento:** objetivo aprobado = dirección del producto; candidato = diseño pendiente de ensayo; experimental = investigación sin compromiso; diferido = fuera del alcance inicial; NV = no verificado. Las fases R1–R3 son propuestas de secuenciación, no fechas de entrega.

## 2. Baseline y patrimonio académico

La auditoría de Codex del 3 de diciembre de 2026 identifica `main` en `2be1d563aa51835763c61fe9a15ea806f5c4a408`, con un README narrativo. La rama técnica más completa es `feature/humbertos`, en `dbe77457d19d8982be3b0280186b93983fc65df3`, con 82 archivos. Se observaron 20 commits, cinco ramas de trabajo remotas y 83 rutas históricas. Las 19 pruebas HTTP con store SQL simulado son evidencia histórica; el SDK .NET no estaba disponible para repetirlas. El CI histórico validó un paquete de QA, no una aplicación de escritorio en Server 2019.

ClínicaLab incluye ASP.NET Core 10, JWT y roles, API clínica con acceso SQL, auditoría volátil, scripts de recuperación SQL, xUnit, PowerShell, Postman/Burp, fixtures y CI. Su despliegue real en IIS, TLS, SQL y la VM no se verificaron. No se encontraron reglas WFAS exportadas, ni implementaciones de ASR, Exploit Protection, AppLocker, WDAC, Sysmon o Auditpol en el historial revisado. No existe una aplicación desktop o motor de reglas reutilizable.

| Aprovechar | Conservar separado |
|---|---|
| DI, interfaces, stores simulados, pruebas de contratos | Modelos clínicos, cuentas, JWT de la API y datos SQL |
| Guardas de destino, preimagen, ensayo de recuperación, postcondiciones | Scripts SQL y runners HTTP, colecciones y destinos originales |
| Correlación, evidencia por SHA, formatos QA y handoff saneados | Informes, documentación y CI académica sin reinterpretar resultados |
| Referencias defensivas T1110, T1078 y DET0560 | Afirmaciones de detección operativa no comprobadas |

La licencia y los derechos de redistribución están pendientes de confirmación. No se heredará una licencia inexistente por inferencia. El escaneo completo de secretos no se pudo efectuar durante la auditoría; las referencias y evidencias deben revisarse antes de nueva exposición o distribución. No reproducir credenciales, identificadores de infraestructura ni datos personales innecesarios.

## 3. Visión y límites

El producto debe ayudar al operador a responder: ¿qué protege este sistema?, ¿qué política está realmente activa?, ¿qué quiero cambiar?, ¿qué riesgo introduce?, ¿qué se aplicó de verdad?, ¿cómo recupero un estado conocido? Debe distinguir configuración, estado efectivo, inferencia, ausencia de evidencia y verificación. No será un indicador simplista de «equipo seguro».

Principios:

- Inspeccionar antes de escribir; planificar antes de elevar; releer después de ejecutar.
- Mínimo privilegio, autorización Windows y consentimiento explícito para cambios.
- No evadir GPO, MDM, políticas de dominio ni restricciones de procesos protegidos.
- Fallar de forma segura ante datos incompletos, autoridad desconocida, cambios concurrentes o pérdida de capacidad de recuperación.
- No confundir presencia de control con eficacia defensiva ni un indicador heurístico con malware confirmado.
- La interfaz no ejecuta scripts arbitrarios ni administra otros hosts por defecto.
- Separar la configuración del producto de la configuración del SO; cada proveedor declara límites y requisitos.
- Conservar autoría y evidencia histórica; no publicar conclusiones sin revisión.

## 4. Registro integral de capacidades e ideas

Las siguientes capacidades recogen la conversación, la lluvia de ideas con Gemini y la evaluación de Codex. La fase es una recomendación, no una eliminación de ideas.

| ID | Capacidad / idea | Fase sugerida y límites |
|---|---|---|
| GEN-01 | Dashboard, estado de seguridad, perfiles activos, salud de consulta y capacidades | R1; no score absoluto de seguridad |
| GEN-02 | System Inspector: inventario de reglas, perfiles, servicios, interfaces, red, estado y procedencia | R1; lectura local; distinguir observabilidad y permiso |
| GEN-03 | Rule Explorer: búsqueda, filtros, detalle y exportación saneada | R1; edición posterior |
| GEN-04 | Policy Engine: modelos tipados, validación, normalización, snapshots, diff y planes | R1; puro y testeable |
| GEN-05 | Conflict Analyzer: duplicados, solapamientos, contradicciones, reglas demasiado amplias y shadowing | R1; análisis conservador, no simulador universal de tráfico |
| GEN-06 | Frontera GPO/MDM: almacén, origen, estado efectivo y no editabilidad | R1; autoridad ambigua se muestra solo lectura |
| GEN-07 | Rule Manager: crear, editar, habilitar, deshabilitar y retirar reglas propias de alcance delimitado | R2; administración legítima, no cambios globales ni reglas administradas en el piloto |
| GEN-08 | Lockout Guard: conectividad de administración, rutas, DNS, dependencias y recuperación | R1 análisis; R2 condición de ejecución |
| GEN-09 | Privileged Executor: elevación efímera UAC, IPC autenticado, operación tipada | R2; sin servicio SYSTEM permanente |
| GEN-10 | Audit Engine: identidad, intención, preimagen, resultado efectivo, retención y exportación | R1 esquema; R2 journal durable |
| GEN-11 | Recovery Engine: snapshot, compensación por operación, restauración supervisada | R2; no prometer rollback universal o atómico |
| GEN-12 | Policy Profiles: preferencias, perfiles reutilizables, importación/exportación JSON | R1 offline; R2 aplicación acotada; lotes después de validar fallos parciales |
| GEN-13 | Exploit Protection / Process Mitigations: DEP, ASLR, CFG y ACG | R2 candidato tras validar compatibilidad y recuperación por control |
| GEN-14 | ASR: perfiles preventivos frente a comportamientos de riesgo, protección de credenciales y scripts | R2 candidato; comprobar requisitos por regla, modo y autoridad; no reducir protecciones |
| GEN-15 | Analizador de compatibilidad de mitigaciones, modo auditoría cuando exista, advertencias JIT | R2/R3; ACG y otras mitigaciones pueden romper software legítimo |
| GEN-16 | MITRE Knowledge: técnicas, subtécnicas, controles, telemetría, mitigación, validación y fuentes | R1 catálogo mínimo; R3 expansión |
| GEN-17 | Playbooks defensivos: traducir intención a propuesta de políticas, por ejemplo reducir exposición a movimiento lateral | R3; propuestas revisables, no aplicación automática |
| GEN-18 | Windows Event Log, Defender, eventos de ASR y Security Mitigations | R3; acceso y canales según capacidades; no activar auditoría por defecto |
| GEN-19 | Sysmon, correlación de eventos y fuentes de telemetría adicionales | R3; opcional si instalado, configurado y autorizado |
| GEN-20 | ETW y proveedor Microsoft-Antimalware-Scan-Interface como hipótesis de observación | R3 experimental; validar existencia, permisos, esquema y utilidad por build |
| GEN-21 | AMSI: explorar observación/integración con defensas nativas, no motor antivirus propio | R3 experimental; cobertura limitada a aplicaciones integradas; no asumir captura universal de payloads |
| GEN-22 | Memory Triage: procesos, metadatos de regiones privadas ejecutables/RWX, módulos, rutas y firmas | R3 bajo demanda; solo metadatos autorizados; no lectura del contenido de RAM ni modificación de procesos |
| GEN-23 | Consulta de mitigaciones de procesos y correlación con eventos; solicitud de escaneo nativo Defender | R3; evaluar API soportada, incluido MSFT_MpScan/CIM como candidato; consentimiento y alcance documentados |
| GEN-24 | LSA Protection y Credential Guard | R3 candidato; verificar edición, requisitos, reinicios y recuperación; cambios separados de firewall |
| GEN-25 | AppLocker, WDAC y control de ejecución; auditoría avanzada y Auditpol | Diferido; estudiar capacidades y compatibilidad de políticas por separado |
| GEN-26 | WFP, filtros de bajo nivel y extensiones especializadas | Diferido; no requisito de WFAS ni autorización de desarrollo kernel |
| GEN-27 | Compatibilidad con Windows 11, Server 2022/2025, Server Core y Windows 10 | Windows 11 candidato secundario; otras ediciones requieren matriz y decisión propia |
| GEN-28 | Antivirus propio en tiempo real, firmas, ELAM, drivers kernel, EDR, servicio privilegiado persistente | Idea registrada, excluida del alcance inicial por coste y riesgo; ninguna implementación aprobada |
| GEN-29 | Administración remota o masiva, agentes, SIEM/EDR e integración empresarial | Diferido, requiere nueva arquitectura de confianza y aprobación independiente |
| GEN-30 | Automatización ofensiva, extracción de credenciales, volcados de procesos protegidos o modificación de memoria | Excluido del producto; no es necesario para sus objetivos defensivos |

## 5. Arquitectura lógica

```mermaid
flowchart TD
  UI[Desktop UI / MVVM] --> APP[Application Core]
  APP --> POLICY[Policy Engine]
  APP --> KNOW[Knowledge Engine / Playbooks]
  APP --> READ[Capability Registry / Read Adapters]
  POLICY --> SAFETY[Lockout Guard / Impact Preview]
  KNOW --> POLICY
  READ --> WINDOWS[Windows native controls]
  APP --> LOCAL[Local profiles / snapshots]
  SAFETY --> PLAN[Reviewed ChangePlan]
  PLAN -->|Consent and UAC| EXEC[Ephemeral Privileged Executor]
  EXEC --> WINDOWS
  EXEC --> JOURNAL[Protected journal / recovery]
  JOURNAL --> APP
  WINDOWS --> READ
```

La presentación no conoce comandos de administración. Application coordina casos de uso. Domain/Policy implementa lógica de reglas sin dependencias Windows ni UI. Los adaptadores de lectura consultan el estado y reportan procedencia, errores y límites. Knowledge propone, nunca aplica. El ejecutor elevado vuelve a validar todo, independientemente de lo mostrado por la UI. El journal registra intención y resultado; sus permisos no hacen que sea invulnerable a un administrador del host.

### 5.1 Proveedores y contratos

Proveedores iniciales: Firewall (WFAS), System/Connectivity, Hardening (Exploit Protection y ASR), Telemetry (Event Log/Defender y fuentes opcionales), Process Inspector. Los dos últimos no requieren ofrecer escritura. Cada familia tiene DTOs propios; no crear una regla universal que pierda semántica.

Contrato conceptual de capacidades: `CanInspect`, `CanPlan`, `CanApply`, `CanVerify`, `CanRecover`, `RequiresElevation`, `SupportedPlatform`, `PolicyAuthority`. Separar interfaz de inspección de la de mutación. Versionar contratos. Estado de capacidad: disponible, no soportado, no autorizado, administrado externamente, incompleto o error. Nunca transformar un valor desconocido en permitido, deshabilitado o comodín.

Entidades propuestas:

| Entidad | Responsabilidad |
|---|---|
| CapabilityDescriptor | Proveedor, versión, build, requisitos, autoridad, permisos y límites |
| FirewallRule | Identidad nativa y del producto, almacén, origen, dirección, acción, habilitación, perfiles, protocolo, puertos y direcciones locales/remotos, aplicación, servicio, filtros adicionales |
| HardeningPolicy | Tipo de mitigación, alcance sistema/proceso, modo, valor configurado/efectivo, autoridad y requisitos de reinicio o compatibilidad |
| SystemSnapshot | Host lógico, UTC, plataforma, perfil, reglas observadas, procedencia, completitud y huella de precondición |
| Finding | Evidencia, alcance, severidad propuesta, confianza, incertidumbre y recomendación |
| ChangePlan / ChangeOperation | ID, versión, objetivo, operaciones tipadas, precondiciones, diff, riesgos, consentimiento, vigencia y resultado esperado |
| ExecutionReceipt | ID de operación, identidad verificada, timestamps, estado anterior/esperado/observado, error y compensación |
| PolicyProfile | Versión de esquema, origen, intención, metadatos, compatibilidad y operaciones declarativas; nunca código ejecutable |
| TechniqueRef / ControlMapping | ID MITRE, versión, plataforma, tipo de control, justificación, limitaciones y fuente |
| TelemetryRequirement / ValidationRecord | Fuente, calidad, campos mínimos, método y evidencia documental/sintética/observada |

Los metadatos propios (UUID, etiquetas, justificación, fechas, actor, referencias MITRE) no se confunden con campos nativos. Identidad estable por proveedor, almacén y origen; el nombre de pantalla no identifica una regla de forma unívoca. Mantener listas, rangos, valores especiales y desconocidos tipados; limitar tamaños, cardinalidad y versiones aceptadas.

### 5.2 Adaptadores Windows

NetSecurity/PowerShell 5.1 como candidato de referencia para consultas estructuradas de reglas y filtros. Distinguir ActiveStore y PersistentStore y evaluar procedencia con TracePolicyStoreSource. COM INetFwPolicy2 como alternativa para operaciones acotadas; CIM/WMI si hay paridad de datos y permisos. Comparar resultados en la plataforma real antes de combinar mecanismos. Event Log, Defender, mitigaciones, ETW y APIs de procesos se evalúan independientemente. WFP queda fuera del MVP. No interpretar texto de consola como éxito; utilizar contratos estructurados, timeouts y errores explícitos. No habilitar remoting ni aceptar scripts suministrados por el operador.

## 6. Lockout Guard y análisis de conflictos

Cuatro componentes: Connectivity Inspector (dependencias observables), Conflict Analyzer (solapamiento y autoridad), Impact Preview (diff y explicación), Recovery Guard (precondiciones de recuperación). Evaluar dirección, perfil, protocolo, puertos, redes, interfaces, aplicación, servicio, reglas de seguridad y procedencia. Los bloqueos explícitos normalmente prevalecen sobre permisos en conflicto, con excepciones de bypass autenticado; no ordenar reglas por nombre como si fuera un motor first-match. Si faltan filtros o semántica, marcar posible solapamiento y no prometer decisión efectiva.

Considerar RDP, WinRM, SSH, SMB, rutas administrativas, DNS, interfaces VPN, gateways y puertos personalizados. Un puerto no prueba una sesión ni una dependencia; la detección debe utilizar contexto y señalar lo que no puede observar. No aprobar un cambio crítico solo por una confirmación del operador. En el piloto, bloquear cambios generales, reglas ajenas/administradas y riesgo de pérdida de acceso. Requerir consola alternativa y ensayo de recuperación para pruebas de mutación.

Niveles propuestos: sin conflicto detectado (no garantía), advertencia, crítico y desconocido. El último es motivo de bloqueo si afecta una precondición de seguridad. La UI explica la razón, el origen de cada regla y la alternativa de revisión.

## 7. Frontera privilegiada, auditoría y recuperación

```mermaid
sequenceDiagram
  actor O as Operador
  participant U as UI/Core sin elevación permanente
  participant X as Ejecutor efímero
  participant W as Windows local
  participant J as Journal protegido
  O->>U: Consulta y revisa diff
  U-->>O: Impacto, límites y plan
  O->>X: Confirma operación y UAC
  X->>W: Relee origen, estado y precondiciones
  alt Plan válido, autorizado y recuperable
    X->>J: Persiste intención y preimagen
    X->>W: Aplica operación propia acotada
    X->>W: Verifica estado configurado y efectivo
    X->>J: Registra resultado o fallo parcial
  else Estado cambió o no autorizado
    X->>J: Registra rechazo
  end
  X-->>U: Resultado con evidencia
```

El ejecutor vive solo durante la operación aprobada. IPC local autenticado con identidad Windows verificada, ACL, versión, nonce, vigencia, identidad del host y huella de estado. Validar esquema y autorización en ambos lados; proteger binarios y rutas de instalación frente a escritura de usuarios estándar. No aceptar shell, scripts, rutas o destinos arbitrarios. No tratar el consentimiento UAC como sustituto de autorización de la operación. Evitar servicio privilegiado permanente en R1/R2.

Estados propuestos: borrador, revisado, autorizado, rechazado, aplicando, aplicado y verificado, parcial, compensado, requiere intervención. Guardar intención antes de escribir. Después de un fallo, detener lote, releer, comprobar que no se sobreescribirá un cambio externo y compensar únicamente acciones propias recuperables. Si la inversa no es completa o no es autorizada, escalar a recuperación supervisada. La importación de una política completa de Windows no es una función ordinaria de deshacer. Un JSON del producto no es un backup completo de WFAS. No prometer atomicidad entre proveedores; el almacenamiento transaccional del journal no crea transacciones en Windows. En el MVP no se aplican lotes masivos ni defaults globales.

## 8. Hardening, memoria y conocimiento defensivo

### 8.1 Mitigaciones nativas

Evaluar Process Mitigations/Exploit Protection por control y proceso: DEP, ASLR, CFG, ACG. Cada proveedor informa compatibilidad, estado, procedencia, efectos y necesidad de reinicio. Explorar ASR para reducir comportamientos de riesgo, incluidos los asociados a protección de LSASS y scripts ofuscados; gestionar solo configuraciones compatibles y autorizadas. No activar todas las mitigaciones indiscriminadamente; la compilación JIT y otros requisitos legítimos pueden entrar en conflicto. LSA Protection, Credential Guard, AppLocker/WDAC y auditoría avanzada se mantienen como candidatos posteriores; requieren decisiones y validación propias. La compatibilidad específica en Server 2019 es NV.

### 8.2 Telemetría y triage

Priorizar Event Log, Microsoft Defender y eventos documentados de mitigaciones; Sysmon si existe. ETW y AMSI son investigación: no asumir disponibilidad de un proveedor específico ni acceso universal a contenido de memoria. AMSI es una interfaz de integración con proveedores antimalware, no un observador universal de procesos. No recolectar payloads, credenciales o scripts sensibles. Registrar calidad, permisos, versión, retención, timestamps y correlación. Ausencia de evento no prueba ausencia de amenaza.

Memory Triage bajo demanda: mostrar metadatos de procesos y regiones, protección y tipo de memoria, módulos, rutas categorizadas, firma y mitigaciones cuando sean observables. RWX, falta de firma y rutas temporales son indicadores inespecíficos; pueden aparecer en programas legítimos. No asignar veredicto de malware con uno solo. No leer contenido de memoria, volcar procesos protegidos, terminar procesos automáticamente ni modificar sus regiones. Escalar a revisión y ofrecer, si el mecanismo documentado lo permite, solicitud explícita de análisis al motor nativo Defender. No construir antivirus propio.

### 8.3 MITRE ATT&CK y playbooks

| Intención | Referencias candidatas | Controles a evaluar |
|---|---|---|
| Reducir exposición de servicios remotos y movimiento lateral | T1021 | Alcance de servicios, firewall, segmentación |
| Proteger credenciales | T1003 | ASR, LSA Protection, Credential Guard compatibles |
| Reducir riesgo de inyección en procesos | T1055 | Mitigaciones compatibles y telemetría |
| Reducir intentos de autenticación abusivos | T1110 | Controles de identidad, exposición, auditoría, límites de intentos cuando correspondan |
| Reducir abuso de cuentas válidas | T1078; DET0560 como referencia de detección histórica | Privilegio mínimo, controles de identidad, telemetría correlacionada |
| Reducir abuso de intérpretes | T1059 | ASR, control de aplicaciones y auditoría |

Cada asociación necesita versión, fuente, plataforma, precondiciones, justificación, limitaciones y evidencia. DET0560 es una estrategia de detección, no técnica. Una regla de red no prueba mitigación de una técnica; un 401 no prueba fuerza bruta. Los playbooks generan propuestas acotadas, explicables y revisadas con Lockout Guard. Separar prevención, detección y respuesta; no ejecutar escenarios ofensivos ni aplicar cambios automáticamente.

## 9. Interfaz y experiencia

Dashboard (estado/capacidades/última lectura), System Inspector (inventario y exportación), Firewall Explorer (tabla y filtros), Policy Editor (diff y aprobación), Conflict Analyzer (evidencia e incertidumbre), Profiles (importar sin aplicar), Hardening (compatibilidad y estado), MITRE/Playbooks (intención y referencias), Telemetry (fuentes y calidad), Memory Triage (observaciones bajo demanda), Audit/Recovery (preimagen, resultado y recuperación) y Settings (preferencias y retención del producto). Mostrar permiso insuficiente, no soportado, política administrada, datos obsoletos y fallos parciales; nunca mostrar éxito anticipado. Evaluar accesibilidad, DPI, navegación por teclado, cancelación y grandes inventarios.

## 10. Tecnología, estructura y compatibilidad

C# y .NET 10 LTS con WPF/MVVM son candidatos principales; WinForms alternativa. Evaluar WinUI 3, Python/PySide/PyQt, Rust y WebView2/Tauri solo si justifican coste, compatibilidad y mantenimiento. SQLite candidato para preferencias y journal protegido; JSON versionado para perfiles; xUnit y GitHub Actions como base de testing. No introducir SQL Server, IIS, un servidor web o un servicio remoto como requisito de escritorio.

Plataforma de referencia: Windows Server 2019 LTSC x64 Desktop Experience, build 17763.x con KB y edición registradas. Windows 11 como candidato secundario. Validar stack en VM limpia sin IDE, instalación, arranque sin elevación, inventario, accesibilidad y desinstalación. Compatibilidad del runtime no demuestra compatibilidad de cada API o librería. Una corrida CI en Server 2022/2025 no acredita Server 2019. Revisar soporte de .NET y Windows antes de comprometer publicación. Evaluar firma de artefactos, actualización verificable, runtime instalado vs self-contained y licencias. No afirmar firma o publicación mientras no existan.

Árbol conceptual futuro (no archivos ya creados):

```text
README.md
GENESIS_ARCHITECTURE_AND_VISION_v0.1.md
docs/
  architecture/  decisions/  history/  laboratory/
src/
  Genesis.Domain/
  Genesis.Application/
  Genesis.Desktop/
  Genesis.Windows/
  Genesis.PrivilegedExecutor/
  Genesis.Persistence/
  Genesis.Knowledge/
tests/
  Genesis.Domain.Tests/
  Genesis.Application.Tests/
  Genesis.Windows.Tests/
  fixtures/
```

No crear todos los proyectos vacíos de inmediato. El primer esqueleto puede reducirse a Domain, Application, Desktop y un adaptador simulado, más tests. El nombre GENESIS del paquete A anterior se sustituye provisionalmente por FOUNDATION para no confundir proyecto con paquete; el resto de nombres son internos y revisables.

## 11. Ciclos y paquetes de trabajo

| Ciclo | Entrega | Puerta de salida propuesta |
|---|---|---|
| R1 — FOUNDATION | Explorador local de lectura, snapshots, procedencia, comparación offline, UI y catálogo mínimo | Pruebas unitarias y de instalación/consulta en 17763; sin cambios de firewall; distinguir no observable y efectivo |
| R2 — ENFORCEMENT | Edición piloto de regla local propia, vista previa, Lockout Guard, UAC, journal, verificación y recuperación | Fallos parciales y drift probados en VM con consola/snapshot; no afectar reglas ajenas; hardening nativo como incremento separado condicionado a proveedor validado |
| R3 — INTELLIGENCE | Playbooks, perfiles avanzados, telemetría, hardening adicional y memory triage | Evidencia por control y plataforma, privacidad, falsos positivos y límites documentados; no prometer cobertura total |

Paquetes comunitarios propuestos: A FOUNDATION (arquitectura, historia, licencia); B LENS (inspección y adaptadores); C LEX (dominio, reglas y análisis); D AEGIS (seguridad de ejecución, Lockout Guard y recuperación); E PRISM (UI); F VIGIL (MITRE, hardening, telemetría y memoria); G CRUCIBLE (tests, laboratorio, empaquetado e integración). No son ramas permanentes ni asignaciones. Primero publicar contratos mínimos; los colaboradores pueden usar fixtures mientras se valida Windows. Roadmap detallado posterior, no duplicar aquí el catálogo de Codex como compromisos.

## 12. Testing y threat model

Activos: estado efectivo de políticas, conectividad, identidad del operador, binarios, IPC, snapshots, journal y datos del host. Amenazas: escalada por interfaz/IPC, inyección de comandos, perfiles maliciosos, corrupción, TOCTOU, modificaciones externas/GPO, bloqueo administrativo, fallos parciales, filtración de datos, manipulación de registros, dependencias y actualizaciones comprometidas.

Pruebas: unitarias puras (reglas, solapamiento, límites y esquema); fixtures versionados; adaptadores falsos (permisos parciales, drift, errores, cancelación y fallos); integraciones de lectura en VMs limpias; escrituras inocuas acotadas solo con autorización, snapshot y consola alternativa; verificación local y efectiva, compensación y recuperación manual; pruebas de instalación, firma, dependencias, UI y accesibilidad. CI ordinario sin privilegios, sin secretos de laboratorio y sin cambios administrativos al host. Separar las suites VM de CI normal. Probar que cancelar o importar no modifica Windows, que el ejecutor rechaza operaciones ajenas y que un resultado no verificable no figura como aplicado. Evidencia: SHA, plataforma, herramienta, alcance, resultado PASS/FAIL/BLOCKED/NV y límites; no usar resultados históricos como medición nueva.

## 13. Estrategia Git: conservar ClínicaLab, comenzar Génesis

Estado auditado, no consulta en vivo. Antes de escribir referencias, comprobar remoto actual (el nombre puede haber cambiado), SHA, estado limpio, divergencias, autorización de titulares y privacidad. No cambiar default branch ni fusionar las ramas académicas en main. No usar orphan, reset destructivo, force push ni borrar ramas.

| Rama a conservar | SHA auditado | Tag anotado propuesto |
|---|---|---|
| feature/api-marco | 913a7f24bc992d0a8d5ac7edba77f325cbbe97e4 | archive/clinicalab-api |
| feature/recovery-pablo | 7b18daa8ecd7816c87759868ef338e925b60b213 | archive/clinicalab-recovery |
| integration/api-sql-recovery | 3a40d99ac7d805e07c5dd20757e2cbccce8c37b2 | archive/clinicalab-integration |
| feature/qa-security-integration | 13cae516058d3db6fd4433c56a5fe8c5c37ef049 | archive/clinicalab-qa |
| feature/humbertos | dbe77457d19d8982be3b0280186b93983fc65df3 | archive/clinicalab-final |

La rama de Humberto reúne la línea integrada; los commits exclusivos de API y recovery requieren referencias propias. La auditoría también propone `archive/clinicalab-academic-2026-11-29` para la revisión final; se propone usar el nombre `archive/clinicalab-final` en esta tabla en lugar de duplicar etiquetas sin necesidad. Nombres pendientes de confirmar al ejecutar. No confundir equivalencia de parche con identidad/alcanzabilidad de commit.

Procedimiento futuro autorizado por separado: fetch sin integración; verificar tips completos y no concurrentes; inventariar commits alcanzables; revisar privacidad antes de ampliar exposición; crear etiquetas anotadas sin sobrescribir; publicar solo las referencias aprobadas; comprobar tags pelados en servidor y desde clon independiente, preservar y comparar el conjunto histórico de commits; proteger etiquetas con ruleset y mantener ramas originales inicialmente. Si alguna referencia cambió, detener y revisar. Documentar rama/SHA y accesibilidad de historia en `docs/history/CLINICALAB.md`; no copiar scripts ni datos académicos al producto. No retirar ramas en esta intervención documental. Un tag no es inmutable sin protección ni sustituye una copia de respaldo.

Después, rama documental desde el main vigente, PR y revisión administrativa; integrar con merge commit sin reescribir historia. Los futuros cambios funcionales comienzan desde main actualizado. Mantener la autorización, licencia, revisión administrativa y reglas de contribución explícitas. El usuario y el equipo decidirán responsables después de que exista una base. No asumir que rulesets de Arxvia se aplican a Génesis.

## 14. Decisiones abiertas y próximos pasos

No bloquean la escritura del documento: framework definitivo (WPF vs WinForms), empaquetado y firma, SQLite u otro journal, esquema exacto, mecanismo de IPC y adaptador Windows. Antes de la primera base: confirmar estructura mínima, contratos, VM de referencia y licencia/procedencia. Antes de escritura real: autoridad de políticas, alcance permitido, condiciones de Lockout Guard, consentimiento, journal, recuperación y pruebas en VM. Antes de distribuir: derechos, soporte y compatibilidad real, privacidad, actualización y licencias de dependencias. Antes de expandir R3: cobertura de proveedores, retención de telemetría, validación de mappings y presupuesto de recursos.

Primera base propuesta: una ventana WPF sencilla con lista de reglas ficticias, Domain independiente, interfaz de consulta, adaptador falso, snapshot tipado y tests de representación. Después lectura NetSecurity real, sin mutaciones. No requiere construir un ejecutor elevado ni implementar hardening desde el primer commit.

## 15. Fuentes y procedencia

- Conversación fundacional de EWG-002: capacidades iniciales, lluvia de ideas del usuario/Gemini, consolidación con ChatGPT y decisión final de nombre y preservación Git (3 de diciembre de 2026, fecha local).
- Codex, `EWG002_GIT_HISTORY_REPORT.md`: refs, divergencias y preservación propuesta.
- Codex, `EWG002_REPOSITORY_AUDIT(1).md`, `EWG002_REUSABILITY_MATRIX(1).md`, `EWG002_WORK_CANDIDATES(1).md`, `EWG002_DESKTOP_FEASIBILITY(1).md`, `EWG002_EXECUTIVE_SUMMARY(1).md`: versiones ampliadas entregadas por el usuario. Los sufijos (1) corresponden a nombres de adjuntos, no necesariamente nombres finales de repo.
- Documentación de referencia enlazada por los informes: [versiones de Windows Server](https://learn.microsoft.com/en-us/windows/release-health/windows-server-release-info), [.NET en Windows](https://learn.microsoft.com/en-us/dotnet/core/install/windows), [NetSecurity](https://learn.microsoft.com/en-us/powershell/module/netsecurity/get-netfirewallrule?view=windowsserver2019-ps), [INetFwPolicy2](https://learn.microsoft.com/en-us/windows/win32/api/netfw/nn-netfw-inetfwpolicy2), [reglas de Windows Firewall](https://learn.microsoft.com/en-us/windows/security/operating-system-security/network-security/windows-firewall/rules), [Windows Event Log](https://learn.microsoft.com/en-us/windows/win32/wes/windows-event-log), [MITRE ATT&CK](https://attack.mitre.org/). La compatibilidad de proveedores adicionales debe consultarse y comprobarse antes de su implementación.

Este documento no modifica Git ni certifica capacidades del sistema operativo. Diagramas, modelos, nombres internos, fases y criterios de salida son propuestas consolidadas. Ninguna funcionalidad de Génesis se ha implementado o probado como parte de esta intervención.
