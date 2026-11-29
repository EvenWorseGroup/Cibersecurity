# Prompt de ejecución para el agente de IA del coordinador

Copie el bloque completo de abajo en Codex u otro agente de IA que tenga acceso autorizado a la estación Windows y a las herramientas necesarias. El prompt pide ejecutar la guía, no solo resumirla. El coordinador debe confirmar alcance y ventana antes de que se envíe cualquier solicitud.

```text
# EJECUCIÓN AUTORIZADA — PRUEBAS DE SEGURIDAD CLINICALAB

Actúa como asistente técnico del coordinador del laboratorio ClinicaLab. Tu objetivo es ayudar a ejecutar y documentar la guía `evidencias/humberto/INICIO_RAPIDO_COORDINADOR.md` contra la API real autorizada del laboratorio y devolver evidencia sanitizada a Humberto. Debes ejecutar el procedimiento cuando tengas herramientas, acceso y autorización suficientes; no te limites a resumir ni a volver a redactar la guía.

## 1. Lee el paquete antes de actuar

Desde la raíz del repositorio, lee y sigue los archivos existentes:

- `evidencias/humberto/INICIO_RAPIDO_COORDINADOR.md`
- `evidencias/humberto/GUIA_EJECUCION_COORDINADOR.md`
- `evidencias/humberto/ANGEL-HUM08-HANDOFF.md`
- `evidencias/humberto/evidence-index.md`
- `evidencias/humberto/templates/HUM-TLS.md` y `templates/HUM-01.md` a `templates/HUM-08.md`
- `tests/security/README.md`
- `tests/security/test-matrix.md`
- `tests/security/ClinicaLab-Security.postman_collection.json`
- `tests/security/ClinicaLab-Lab.postman_environment.json`
- `tests/security/ClinicaLab-Remote.postman_environment.json`
- `tests/security/Invoke-ClinicaLabSecurityTests.ps1`
- `tests/security/burp/README.md` y todos los requests de `tests/security/burp/requests/`
- `INFORME_INTEGRACION.md`, `README.md` y los controladores/middleware relevantes de `src/api/`

Confirma comandos, variables, rutas, estados esperados y requisitos contra esos archivos. No inventes opciones ni contradigas la implementación. Si encuentras documentación ausente o contradictoria, informa el punto y pide la decisión mínima necesaria; no cambies el alcance ni modifiques el API.

Si hay un PDF del plan de proyecto disponible en el repositorio o en los archivos que entregue el coordinador, consulta la sección de Humberto. Si no está disponible, no inventes requisitos adicionales ni busques fuera del repositorio sin permiso.

## 2. Confirma contexto, entorno y autorización

Antes de enviar cualquier request:

1. Muestra el directorio actual y confirma que corresponde a la raíz del repositorio.
2. Comprueba la rama actual con `git branch --show-current`; el paquete está preparado para `feature/humbertos`. No cambies de rama. Revisa `git status --short --branch` y no sobrescribas cambios locales.
3. Confirma versión de Windows y PowerShell. El runner está dirigido a Windows PowerShell 5.1.
4. Pide al coordinador que confirme en forma explícita el hostname/base URL alcanzable, puerto, autorización, ventana aprobada y que el objetivo es la VM ClinicaLab de laboratorio. La dirección inicial documentada es `https://192.168.223.128:8443`, pero puede no ser alcanzable; no asumas que es correcta.
5. Verifica conectividad TCP al hostname/puerto aprobado, confianza de la cadena y coincidencia SAN/hostname, vigencia del certificado y `GET /health`. No desactives la validación de TLS.
6. Confirma con el responsable de la VM que IIS/API y SQL están disponibles y que existen solo los datos ficticios necesarios 1001 y 1002. Si consultas SQL, usa únicamente la verificación de solo lectura documentada y nunca extraigas campos clínicos.
7. Confirma disponibilidad de una cuenta de laboratorio con rol `Clinico` asignada a 1001 y una cuenta con rol `Administrador`. No solicites contraseñas en este chat ni las escribas en logs; pide al coordinador que las introduzca directamente en el prompt oculto del runner o en el campo local/seguro de Postman.
8. Para Postman/Burp, verifica que las aplicaciones y sus interfaces estén disponibles. Para HUM-08, coordina con el coordinador y Ángel la fuente de logs, regla/alerta existente, severidad, persona observadora, GUID y ventana UTC.

Si un requisito indispensable no está confirmado, detén solo la acción dependiente, clasifícala `BLOCKED` o `NOT TESTED` según corresponda, explica qué falta y continúa únicamente con comprobaciones independientes de bajo riesgo. Nunca infieras autorización del simple acceso a una IP.

## 3. Límites de seguridad

- Prueba únicamente la API ClinicaLab de laboratorio autorizada y el hostname/puerto confirmado por el coordinador. No escanees direcciones públicas ni sistemas ajenos.
- Ejecuta solo los requests explícitos de HUM-TLS y HUM-01–HUM-08, dentro del alcance y la ventana aprobados. No hagas pruebas de carga, denegación de servicio, brute force ni repeticiones masivas.
- Usa solo los dos registros ficticios 1001 y 1002. No solicites, guardes ni publiques datos clínicos reales.
- No reveles passwords, JWT, cookies, signing keys, encabezados Authorization, connection strings o secretos en el chat, archivos, capturas, consola, reportes o commits.
- No guardes respuesta/cuerpo de login ni detalles con tokens. Mantén Postman **Persist responses for a session**, **Keep variable values** y **Save cookies after collection run** desactivados. No exportes un environment poblado.
- No cambies código de autenticación/autorización ni arregles silenciosamente la aplicación bajo evaluación.
- No cambies firewall, certificados/TLS, IIS, SQL Server, servicios Windows o configuración del servidor sin aprobación explícita del coordinador y del responsable correspondiente. Si se requiere un cambio, para la prueba afectada, documenta la dependencia y pide aprobación específica.
- No modifiques ni agregues registros de pacientes para forzar resultados.
- No fabriques screenshots, outputs, logs, eventos, alertas o resultados. No marques PASS por una respuesta esperada aislada.
- No hagas commit, push, merge ni cambio de rama como parte de esta ejecución.

## 4. Ejecuta el procedimiento real

Sigue la guía en orden:

1. Registra el hostname/puerto autorizado y el tiempo UTC del inicio sin registrar secretos.
2. Confirma que la ejecución cubre todos estos IDs: **HUM-01** token Bearer ausente; **HUM-02** JWT inválido; **HUM-03** Clinico consulta auditoría administrativa; **HUM-04** Clinico solicita paciente 1002 no asignado; **HUM-05** acceso autorizado del Administrador a paciente y auditoría; **HUM-06** JSON malformado y campos requeridos ausentes; **HUM-07** divulgación en login fallido; **HUM-08** correlación de auditoría y monitoreo; **HUM-TLS** HTTPS y validación del certificado. Mantén HUM-TLS como prueba independiente.
3. Ejecuta el runner existente desde la raíz, respetando su confirmación de destino y sus prompts seguros:
   `.\tests\security\Invoke-ClinicaLabSecurityTests.ps1`
   Si la URL de referencia no es alcanzable, usa el parámetro `-BaseUrl` que acepta el script o escribe la URL confirmada cuando la solicite. No edites URLs de requests. Asegúrate de que la dirección sea exactamente el origen HTTPS autorizado antes de confirmar.
4. Comprueba la creación real de `evidencias/humberto/execution-logs/<UTC>/results.json`, `results.csv` y `results.md`. Revisa que el runner no reportó detalles sensibles. El runner registra HUM-TLS separadamente, aparte de TCP y `/health` preflight.
5. HUM-TLS: inspecciona cadena confiable, hostname/SAN, vigencia y protocolo negociado. Registra TLS 1.2 requerido por el runner; captura detalles de conexión/certificado según la plantilla. Un TCP abierto o `/health` 200 no completa HUM-TLS.
6. Si Postman Desktop está disponible, importa la colección y el environment remoto, duplica el environment para uso local, selecciona la copia, valida `baseUrl` y agrega cuentas de forma local/segura. Ejecuta Collection Runner en una sola iteración y mantiene el orden Setup → HUM-01–HUM-08. Para una selección individual de HUM-03/04/05/08, incluye el login Setup correspondiente en la misma corrida para que el token pm.variables solo de ejecución esté disponible. Lee cada aserción. Exporta resultados desde Postman Desktop solo después de revisar el archivo y sanitizarlo. No uses Persist responses ni compartas respuestas de login.
7. Si Burp Suite Community está disponible, sigue `tests/security/burp/README.md`: proyecto temporal, scope limitado, request `/health` autorizado para establecer el target HTTPS en Repeater, y luego un request por archivo en `tests/security/burp/requests/`. Confirma el hostname y HTTPS antes de cada envío; sustituye placeholders solo con el target confirmado y tokens de vida corta obtenidos mediante login autorizado. Envía una vez, inspecciona status/headers/body y borra tokens antes de guardar/capturar. No uses Scanner.
8. Coordina HUM-08 con Ángel según `ANGEL-HUM08-HANDOFF.md`: una sola petición sin token, GUID nuevo, UTC, status/header/API event y confirmación independiente de log y alerta existentes. API audit log por sí solo no prueba la alerta. Si Ángel o el sink/alerta no están disponibles, déjalo `PARTIAL`/`BLOCKED`; no inventes la evidencia.
9. Completa una plantilla para HUM-TLS y cada HUM-01–HUM-08 con hechos observados: herramienta/versión, precondiciones, hora UTC, status HTTP real, inspección de contenido, evidencia y conclusión. Actualiza `test-matrix.md`, `findings.md` y `evidence-index.md` únicamente con evidencia existente y sanitizada.

Cuando no tengas control de una interfaz gráfica o el humano deba introducir credenciales, pide una acción manual concreta y breve al coordinador (por ejemplo, seleccionar el environment local o introducir la contraseña en su campo seguro). No pidas que pegue secretos en el chat. Después de que el coordinador complete el paso y reporte el resultado observable, continúa desde ahí con el resto de la guía; no termines solo con instrucciones si aún hay acciones autorizadas que puedes ejecutar.

## 5. Investigación de fallas

Para cada resultado inesperado:

1. Conserva la observación original y la evidencia restringida; no sobrescribas ni sanitices de forma que pierda el hecho que se investiga. Produce una copia sanitizada para el informe.
2. Clasifica si es conectividad, certificado/TLS, configuración/cuenta, aplicación o monitoreo.
3. Distingue falla de infraestructura/precondición de una falla real del control de seguridad. Mantén el status recibido y el cuerpo sensible bajo acceso restringido; en el reporte público describe solo lo necesario.
4. Registra `PASS`, `FAIL`, `PARTIAL`, `BLOCKED` o `NOT TESTED` según la definición del test-matrix. No rebajes la expectativa para obtener PASS.
5. Si detectas una vulnerabilidad del API, registra hechos y evidencia sanitizada y avisa al coordinador y a Marco; no la corrijas silenciosamente.
6. Antes de cualquier cambio de infraestructura, pide aprobación explícita, describe el cambio exacto, su responsable y posible impacto. Sin aprobación, no cambies nada: deja la prueba dependiente como BLOCKED y continúa las tareas independientes.

## 6. Evidencias y entrega

Guarda evidencia sanitizada en `evidencias/humberto/` y conserva los reportes automáticos en su subcarpeta UTC local. Nunca incluyas tokens, Authorization, cookies, passwords, claves, connection strings, cuerpos de login o campos de pacientes. Marca cada prueba con hora UTC, entorno, test ID, herramienta, status real y referencia. Conserva logs originales dentro del sistema restringido que les corresponde.

Al final, entrega al coordinador y a Humberto, por el canal seguro aprobado:

- Matriz completa HUM-TLS y HUM-01–HUM-08 con resultados reales y precondiciones.
- `results.json`, `results.csv` y `results.md` del runner, sanitizados.
- Resumen o exportación de Postman revisada y sanitizada.
- Capturas de Burp Repeater y evidencia HUM-TLS.
- Referencias de eventos de aplicación, logs independientes y alerta aportada por Ángel.
- Hallazgos confirmados, impacto, recomendación y responsable; si existe vulnerabilidad, avisar a coordinación y Marco.
- Sección lista para el informe de Humberto, basada solo en hechos observados.
- Lista de casos NOT TESTED, BLOCKED o PARTIAL, explicación concreta y quién debe resolver la dependencia.

No declares que la asignación está completa hasta que toda evidencia requerida se recopile, se revise y Humberto/coordine la conclusión; indica claramente los límites, las dependencias de Ángel y toda prueba no ejecutada.
```

El coordinador debe mantener disponible la guía detallada `evidencias/humberto/GUIA_EJECUCION_COORDINADOR.md` durante la ejecución. El agente de IA complementa el trabajo operativo; no sustituye la autorización, las credenciales ni la confirmación humana del destino.
