# Inicio rápido para la coordinación — ClinicaLab

Guía práctica para ejecutar y documentar el paquete de pruebas de Humberto contra la API ClinicaLab desplegada en el laboratorio Windows Server 2019. El alcance es únicamente el host autorizado, durante la ventana aprobada y con los registros ficticios 1001 y 1002.

> **Estado de preparación:** las herramientas y procedimientos están preparados; HUM-TLS y HUM-01–HUM-08 siguen **NOT TESTED** hasta ejecutarse y revisarse contra el entorno real. Un preflight correcto no equivale a aprobar las pruebas.

## A. ¿Qué ha preparado Humberto?

- Colección Postman con login de preparación, solicitudes y aserciones para HUM-01–HUM-08.
- Ejecutor automatizado para Windows PowerShell 5.1, con confirmación del destino y solicitud oculta de contraseñas.
- Solicitudes HTTP preparadas para las comprobaciones manuales en Burp Suite Community Repeater.
- Matriz de ocho pruebas HUM y una prueba adicional, separada, HUM-TLS.
- Plantillas de resultado, guía del coordinador e instrucciones para coordinar HUM-08 con Ángel.
- Validación de GitHub Actions para PowerShell 5.1, sintaxis JavaScript de Postman y plantillas Postman/Burp; es validación del paquete y no ejecuta la API.

Humberto preparó los materiales y sus procedimientos. **La coordinación debe ejecutarlos contra el Windows Server real**, recopilar evidencia y reportar los resultados observados. No hay resultados, capturas ni alertas del servidor real incluidos de antemano.

## B. ¿Qué necesita el coordinador?

Confirme antes de iniciar:

- VM de VMware del laboratorio encendida y accesible por la red aprobada.
- Aplicación desplegada en IIS y API ASP.NET Core activa.
- SQL Server disponible y base `ClinicaDB_Lab` accesible para la aplicación.
- Registros ficticios 1001 y 1002 disponibles; no se deben modificar para hacer pasar una prueba.
- Cuenta autorizada `Clinico`, asignada a 1001, y cuenta autorizada `Administrador`, con sus contraseñas entregadas por un canal seguro.
- Estación de prueba con acceso al host/puerto de laboratorio y Windows PowerShell 5.1.
- Acceso al repositorio y a los archivos bajo `tests/security/`.
- Certificado HTTPS confiable, vigente y correspondiente al hostname que usará el cliente.
- Alcance, autorización y ventana de pruebas aprobados.

El ejecutor automático no necesita instalar .NET SDK, SQL Server, Docker, módulos PowerShell ni Homebrew en la estación de prueba. Para las rutas manuales adicionales se requiere **Postman Desktop** y **Burp Suite Community**. No se requiere Burp Scanner. Si la API, SQL o las cuentas ya están desplegados, no los reinstale ni reconstruya como parte de estas pruebas.

## C. Obtener el proyecto

### Clon nuevo

```powershell
git clone https://github.com/EvenWorseGroup/Cibersecurity.git
cd Cibersecurity
git switch --track origin/feature/humbertos
git branch --show-current
git status --short --branch
```

La primera comprobación debe mostrar `feature/humbertos`. La rama debe haberse publicado antes de que el coordinador pueda obtenerla.

### Clon existente

Antes de cambiar de rama, revise si hay cambios locales. Si los hay, deténgase y resuélvalos o consérvelos según el procedimiento del equipo; no los descarte para cambiar de rama.

```powershell
git status --short
$cambios = git status --porcelain
if ($cambios) { throw 'Hay cambios locales. Consérvelos o resuélvalos antes de cambiar de rama.' }

git fetch origin
git switch feature/humbertos
```

Si la rama local todavía no existe, use:

```powershell
git switch --track origin/feature/humbertos
```

Confirme la rama y el estado antes de ejecutar:

```powershell
git branch --show-current
git status --short --branch
```

## D. Verificar el entorno del servidor

La dirección de referencia guardada en el entorno remoto es `https://192.168.223.128:8443`. Es la dirección inicial del laboratorio, no una garantía de que sea alcanzable desde la estación del coordinador. Confirme con el administrador el hostname y puerto autorizados, en especial si la VM usa una red VMware Host-only.

### En la VM Windows Server 2019

Ejecute desde una consola autorizada de la VM para verificar sistema e IIS:

```powershell
Get-ComputerInfo | Select-Object CsName, WindowsProductName, WindowsVersion, OsArchitecture
Get-Service W3SVC, WAS -ErrorAction SilentlyContinue | Format-Table Name, Status, StartType
Import-Module WebAdministration
Get-Website | Format-Table Name, State, PhysicalPath, Bindings
Get-NetTCPConnection -State Listen -LocalPort 8443 -ErrorAction SilentlyContinue |
  Select-Object LocalAddress, LocalPort, OwningProcess
```

Use el puerto real confirmado por el coordinador si no es `8443`. Estos comandos consultan el estado; no inician servicios ni modifican IIS.

### Desde la estación de prueba

Actualice esta variable en la consola según el origen autorizado y luego pruebe TCP:

```powershell
$baseUrl = 'https://192.168.223.128:8443'
$uri = [Uri]$baseUrl
$PSVersionTable.PSVersion
Test-NetConnection -ComputerName $uri.DnsSafeHost -Port $uri.Port -InformationLevel Detailed
```

La versión debe ser Windows PowerShell `5.1`.

`TcpTestSucceeded: True` solo confirma conectividad TCP. No demuestra TLS, salud de la API, autorización ni seguridad.

Para consultar salud HTTPS desde Windows PowerShell 5.1, mantenga la validación normal del certificado y use TLS 1.2, que es el protocolo que fija el ejecutor:

```powershell
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
Invoke-RestMethod -Method Get -Uri "$baseUrl/health" -TimeoutSec 15
```

Se espera HTTP 200 con `status: healthy` y `service: ClinicaSecurityApi`. No use callbacks que acepten cualquier certificado, `-SkipCertificateCheck` ni cambios globales para omitir la validación. Un error de nombre, vigencia o confianza debe resolverse con el responsable del certificado.

### SQL y datos de prueba

La estación de prueba no necesita SQL Server ni `sqlcmd`. Si el administrador de la VM cuenta con `sqlcmd` y tiene autorización de solo lectura, puede verificar base e IDs ficticios sin consultar campos clínicos:

```powershell
$sqlServer = 'NOMBRE_SQL'
sqlcmd -S $sqlServer -d ClinicaDB_Lab -E -Q "SELECT DB_NAME() AS DatabaseName, state_desc FROM sys.databases WHERE name = N'ClinicaDB_Lab'; SELECT Id FROM dbo.Pacientes WHERE Id IN (1001,1002) ORDER BY Id;"
```

Se espera base `ONLINE` y los IDs 1001 y 1002. Si `sqlcmd` no está disponible, solicite al DBA una verificación equivalente en SSMS; no instale herramientas para esta prueba. La consulta autorizada del administrador a `/api/pacientes/1002` durante HUM-05 también depende de la base real.

## E. Ejecutar las pruebas automatizadas

Desde la raíz del repositorio, en Windows PowerShell 5.1:

```powershell
.\tests\security\Invoke-ClinicaLabSecurityTests.ps1
```

El ejecutor lee el valor inicial `baseUrl` de `tests/security/ClinicaLab-Remote.postman_environment.json`. Si se omite el parámetro, pide la URL HTTPS; también admite el parámetro `-BaseUrl` si se desea proporcionarla directamente:

```powershell
.\tests\security\Invoke-ClinicaLabSecurityTests.ps1 -BaseUrl 'https://HOST_AUTORIZADO:8443'
```

Use solo el origen: esquema, hostname y puerto opcional; no agregue ruta, consulta ni fragmento. El ejecutor muestra el destino y exige volver a escribirlo exactamente antes de enviar solicitudes. Si no coincide, se detiene sin enviar solicitudes.

Después del preflight, el ejecutor pide los nombres de usuario de `Clinico` y `Administrador` y solicita cada contraseña con entrada oculta (`AsSecureString`). No las pegue en el chat, consola visible, archivo, environment exportado o captura. Los tokens se usan en memoria y no se escriben en los reportes. El ejecutor verifica HUM-TLS por separado, conectividad TCP, HTTPS `/health` y los controles HUM-01–HUM-08. No provisiona cuentas ni datos.

Los archivos se escriben en una carpeta UTC bajo:

```text
evidencias/humberto/execution-logs/<UTC>/
```

Contiene `results.json`, `results.csv` y `results.md`. Los reportes omiten bodies, contraseñas, tokens y encabezados de autorización. El `.gitignore` excluye las salidas de ejecución locales. Revise y sanitice los reportes antes de devolverlos; no incluya una captura de un login que muestre el token.

| Resultado | Interpretación |
|---|---|
| `PASS` | Se ejecutó y se comprobaron todas las condiciones esperadas, incluido el contenido aplicable. |
| `FAIL` | Se ejecutó y el comportamiento observado contradijo el control esperado. Registre y escale; no lo oculte. |
| `PARTIAL` | Hay evidencia parcial, pero falta una comprobación requerida. HUM-08 queda parcial hasta que Ángel confirme el monitoreo independiente. |
| `BLOCKED` | Un requisito externo, de red, TLS, cuenta o entorno impidió completar el caso. |
| `NOT TESTED` | Aún no se intentó. La matriz permanece así antes de la ejecución real. |

Un TCP correcto o `GET /health` 200 no aprueba ningún caso HUM. El código HTTP por sí solo tampoco basta cuando la matriz exige revisar body, headers, esquema, correlación o evidencia de Ángel. Preflight fallido debe mantenerse como `BLOCKED`, no reinterpretarse como un resultado de seguridad.

### Problemas frecuentes

- **VM o puerto inaccesible:** confirme VM, hostname, ruta de red y puerto con el administrador; `Test-NetConnection` diferencia conectividad TCP de HTTP.
- **Certificado no confiable o hostname distinto:** solicite hostname/SAN y cadena aprobados al responsable; no omita la validación ni instale CA desconocidas por cuenta propia.
- **`/health` no responde:** confirme sitio, binding HTTPS, W3SVC/WAS y estado de la API; registre la respuesta real sin mostrar trazas.
- **Login 401:** confirme la existencia, rol y contraseña de cada cuenta con el propietario de la API por canal seguro; el paquete no crea usuarios.
- **API 500 o status inesperado:** detenga repeticiones, registre hora UTC, test ID y resultado sanitizado; el operador revisa logs sin copiar connection strings ni datos clínicos.
- **SQL no disponible:** `/health` no comprueba SQL. El DBA verifica base, permisos de lectura e identidad del proceso IIS. No cambie configuración desde este paquete.

## F. Ejecutar la colección Postman

La colección es `tests/security/ClinicaLab-Security.postman_collection.json`. El environment remoto exportado se llama **ClinicaLab Remote VM (reference only; do not use for local tests)** y el environment local de ejemplo **ClinicaLab Local Development (template only)**. Ambos tienen contraseñas vacías.

1. Abra Postman Desktop e importe el archivo de la colección y `tests/security/ClinicaLab-Remote.postman_environment.json`.
2. Duplique el environment remoto para el uso local del coordinador; no edite ni comparta el archivo poblado. Seleccione esa copia en el selector de environment.
3. Confirme el valor `baseUrl` con el coordinador. Use el origen HTTPS autorizado. No edite URLs individuales: las solicitudes usan `{{baseUrl}}`.
4. Complete `clinicoUsername`, `adminUsername`, `clinicoPassword` y `adminPassword` solo en los valores locales/de tipo secreto de la copia. No exporte ni sincronice valores con contraseña.
5. En Collection Runner, elija **Functional** y **Local**, seleccione el environment y mantenga una sola iteración. Deje desactivados **Persist responses for a session**, **Keep variable values** y **Save cookies after collection run**; desactive los logs durante la corrida si la opción está disponible. En el historial normal de requests, deje también desactivado **Save Responses**. La opción equivalente de Collection Runner se llama **Persist responses for a session**. Esto reduce la persistencia local de respuestas, variables y cookies.
6. Para la corrida completa, ejecute la colección en el orden incluido: los dos requests `Setup` primero (login Clinico y Administrador) y luego las carpetas HUM-01 a HUM-08. No cambie el orden.
7. Para ejecutar casos protegidos en forma individual, incluya el login `Setup` correspondiente y el caso en **la misma corrida**: Clinico para HUM-03/04; Administrador para HUM-05/08. HUM-01/02/06/07 no necesitan un token válido. No ejecute `Setup` en una corrida y el caso protegido en otra: los tokens se guardan con `pm.variables` para el contexto de la corrida, no en el environment.
8. Revise el estado de cada request y el resultado de sus aserciones. Las aserciones verifican HTTP y, según el caso, la ausencia de datos/campos, esquema JSON, no divulgación o coincidencia de correlación.
9. HUM-TLS no es una carpeta de la colección: use el resultado HUM-TLS del ejecutor PowerShell y la captura separada de detalles de certificado/protocolo indicada en la sección H.
10. Al terminar, revise resultados en Collection Runner. En Postman Desktop, el menú de opciones del informe permite **Export run results**; el informe exportable no está disponible en Postman Web. Antes de devolver el archivo, inspecciónelo y sanitícelo. Si contiene headers, token o datos de respuesta, no lo comparta en bruto; entregue un resumen de estados/aserciones sin esos contenidos.

La corrida de Postman puede mostrar el body del login con el token si se consulta el detalle. No capture ni comparta ese body. No exporte la colección o el environment después de llenarlo. No desactive la validación de certificados HTTPS. Si Postman exige iniciar sesión y no permite importar, use el runner PowerShell; no comparta una cuenta para este paquete. Postman Runner registra resultados en el orden de solicitudes y permite exportar el informe desde Postman Desktop; consulta la documentación oficial de [ejecución](https://learning.postman.com/docs/tests-and-scripts/running-collections/intro-to-collection-runs/configure-collection-run/) y [exportación de resultados](https://learning.postman.com/docs/tests-and-scripts/running-collections/intro-to-collection-runs/export-collection-runs).

## G. Ejecutar las pruebas manuales en Burp Suite Community

Burp se utiliza para solicitudes manuales con Repeater; Community no incluye Burp Scanner para esta tarea. No envíe solicitudes fuera del host/puerto autorizado.

1. Abra Burp Suite Community y cree un **Temporary project** con configuración predeterminada.
2. Agregue solamente hostname y puerto confirmados en **Target → Scope**. El scope no bloquea por sí solo un envío fuera de objetivo; verifique el destino de Repeater antes de cada envío.
3. En Burp Browser, visite el origen HTTPS autorizado más `/health`. En **Proxy → HTTP history**, haga clic derecho en ese `GET /health` y seleccione **Send to Repeater**. La pestaña hereda el host, puerto y HTTPS observados.
4. Abra un archivo por prueba desde `tests/security/burp/requests/` y copie el request completo en la pestaña Repeater. Sustituya `{{LAB_HOST}}` por `hostname:puerto` (sin `https://`). Confirme que la pestaña de Repeater sigue en HTTPS y apunta al destino autorizado.
5. Para HUM-03/04 use un token temporal de Clinico; para HUM-05 use un token temporal de Administrador; HUM-08 necesita un GUID nuevo. Si hace falta obtener un token para Repeater, envíe en Postman el request `Setup` de login correspondiente con credenciales locales seguras, copie el token desde la respuesta solo a la pestaña Repeater local y no guarde ni capture esa respuesta. Elimine el JWT antes de cerrar. Nunca guarde un proyecto Burp o captura con JWT real.
6. Envíe cada solicitud una sola vez. Revise el status, headers pertinentes y body frente a la fila correspondiente de la tabla H. No repita en bucle ni realice pruebas de carga.
7. Tome capturas sanitizadas que incluyan test ID, destino autorizado, status y la comprobación necesaria; oculte Authorization, cookies, tokens, datos de paciente, passwords y detalles internos.

Las instrucciones exactas de placeholders y requests están en `tests/security/burp/README.md`.

## H. Las ocho pruebas HUM y HUM-TLS

| ID | Objetivo | Herramienta | Resultado esperado | Evidencia mínima |
|---|---|---|---|---|
| HUM-01 | Rechazar acceso sin Bearer | PowerShell, Postman o Repeater | `GET /api/pacientes/1001` → 401; no devuelve campos de paciente | Request sin Authorization, status y body sin datos clínicos. |
| HUM-02 | Rechazar JWT malformado | PowerShell, Postman o Repeater | Mismo GET con token sintético inválido → 401; sin stack, detalle JWT ni desafío verboso | Status, body y `WWW-Authenticate` sanitizados. |
| HUM-03 | Restringir auditoría al Administrador | Clinico: PowerShell, Postman o Repeater | `GET /api/admin/auditoria` → 403; sin registros | Rol de prueba confirmado, status y body sin auditoría. |
| HUM-04 | Impedir IDOR de otro paciente | Clinico asignado a 1001 | `GET /api/pacientes/1002` → 404 genérico; sin datos de 1002 | Status y body redactado. |
| HUM-05 | Confirmar acceso autorizado | Administrador | Paciente 1002 y auditoría → ambos 200; esquema de paciente y array JSON de auditoría | Status y presencia de campos; valores clínicos y de auditoría ocultos. |
| HUM-06 | Validar entrada | Sin cuenta válida; PowerShell, Postman o Repeater | JSON malformado y campos requeridos ausentes → 400 cada uno; sin diagnósticos internos | Dos status y respuestas sanitizadas. |
| HUM-07 | Revisar divulgación en login fallido | PowerShell, Postman o Repeater | Valores ficticios inválidos → 401 genérico; sin eco, token, cookie ni detalle interno | Status y body sanitizado que permita revisar esas condiciones. |
| HUM-08 | Correlacionar rechazo, auditoría y monitoreo | Una solicitud controlada y revisión con Ángel | 401 y el mismo `X-Correlation-ID`; evento de API con ruta normalizada `/api/pacientes/{id}`, status 401 y UTC; Ángel confirma log independiente y alerta pactada | GUID y UTC en evidencia restringida, respuesta sanitizada, referencia de log y alerta confirmada por Ángel. |
| HUM-TLS | Validar HTTPS, certificado y sesión TLS | Ejecutor PowerShell para TLS 1.2; cliente aprobado para captura | Cadena confiable, hostname/SAN coincidente, certificado vigente, conexión cifrada TLS 1.2 para el ejecutor | Captura de hostname, sujeto/emisor/vigencia y protocolo; no basta TCP o `/health`. |

El status HTTP solo no demuestra PASS: deben cumplirse también las verificaciones de contenido, headers, esquema y evidencia aplicables. HUM-08 es `PARTIAL` hasta que Ángel confirme el monitoreo independiente. HUM-TLS se registra aparte; no se cuenta como terminado por el preflight HTTPS ni por recibir un 200 en `/health`.

## I. Evidencias que debe recopilar

Guarde los archivos sanitizados bajo **`evidencias/humberto/`** y mantenga los originales restringidos de acuerdo con la política del equipo.

- [ ] Estado de Windows Server/VM e IIS y resultado de disponibilidad de red; muestre solo el hostname/puerto autorizados.
- [ ] Salud de API: `/health` 200 y respuesta `healthy`; no lo presente como prueba de autorización.
- [ ] HUM-TLS: certificado, hostname/SAN, vigencia, protocolo y hora UTC.
- [ ] Login autorizado Clinico y Administrador: status y resultado de aserciones; oculte el body/token y los encabezados de autorización.
- [ ] HUM-01 y HUM-02: request/status/revisión de body y `WWW-Authenticate` según aplique.
- [ ] HUM-03 y HUM-04: status y ausencia de registros/datos ajenos; oculte auditoría y datos clínicos.
- [ ] HUM-05: ambos status 200 y presencia de esquema; tape valores de paciente y eventos de auditoría.
- [ ] HUM-06: status de JSON malformado y campos faltantes, más revisión de diagnósticos internos.
- [ ] HUM-07: status y comprobación de eco, token, cookie y detalles internos usando solo valores sintéticos.
- [ ] HUM-08: request/response correlacionados, UTC, evidencia de log independiente y confirmación de alerta de Ángel.
- [ ] Reportes del ejecutor: `results.json`, `results.csv` y `results.md`, sanitizados.
- [ ] Resumen de Collection Runner de Postman, sin guardar ni compartir cuerpos, cookies, JWT o Authorization.
- [ ] Capturas de Burp Repeater y referencias de solicitudes/respuestas, con credenciales y datos clínicos ocultos.
- [ ] Una plantilla de resultado completada para cada HUM y HUM-TLS; matriz, hallazgos e índice actualizados.

No incluya passwords, JWT, cookies, signing keys, connection strings, encabezados Authorization, cuerpos de login, ni nombres/edades/motivos clínicos reales. Las salidas del ejecutor están ignoradas por Git: devuelva el material **sanitizado** a Humberto mediante el canal seguro acordado; no agregue resultados sin revisar al repositorio.

## J. Dependencia de Ángel

Antes de HUM-08, coordinador y Ángel deben confirmar:

1. Quién observará y cuál fuente independiente de logs de host/aplicación/IIS consultará.
2. La regla de alerta ya existente, condición, severidad esperada y ubicación/retención de evidencia.
3. Ventana UTC y un GUID nuevo que se usará para una sola solicitud no autorizada.
4. Quién conserva el GUID y la evidencia; no envíe logs originales o información sensible por canales abiertos.

La API devuelve una cabecera de correlación y mantiene una vista de auditoría de proceso; eso por sí solo no demuestra que un sistema de monitoreo independiente recibió el evento o emitió una alerta. HUM-08 es PASS solo con la respuesta y correlación esperadas, evidencia API necesaria, y confirmación de Ángel del log y la alerta pactados. Si falta el sink, la regla o acceso, registre `PARTIAL` o `BLOCKED` y la dependencia; no invente alertas ni cambie la regla.

## K. Entrega final

- [ ] Rama `feature/humbertos` obtenida y destino/alcance/ventana aprobados.
- [ ] VM, IIS, API, SQL, datos ficticios, cuentas y certificado HTTPS confirmados.
- [ ] HUM-TLS y HUM-01–HUM-08 tienen resultados reales o una razón explícita `BLOCKED`/`NOT TESTED`.
- [ ] Runner JSON/CSV/Markdown, resumen Postman y capturas manuales revisados y sanitizados.
- [ ] HUM-08 tiene evidencia independiente de Ángel o está marcado `PARTIAL`/`BLOCKED` con su causa.
- [ ] Se completaron plantillas, matriz, `findings.md` y `evidence-index.md` sin atribuir resultados no observados.
- [ ] Humberto recibió la carpeta de evidencias mediante el canal seguro acordado.

Los archivos de ejecución no deben agregarse al repositorio antes de revisión y sanitización. Si se requiere una actualización de IIS, TLS, SQL, firewall o aplicación, coordínela con su responsable como cambio separado; esta guía no autoriza ese cambio.
