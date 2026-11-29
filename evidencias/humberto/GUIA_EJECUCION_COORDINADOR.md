# Guía de ejecución para la coordinación — ClinicaLab

- **Responsable del paquete:** Humberto
- **Ejecución:** coordinación del laboratorio Windows Server 2019
- **Alcance:** únicamente la API ClinicaLab autorizada y los registros ficticios 1001/1002.
- **Dirección documentada inicial:** `https://192.168.223.128:8443` (confirme desde la estación la dirección alcanzable).

## Inicio rápido

1. Cuando Humberto publique la rama, obtenga el paquete:

   ```powershell
   git clone https://github.com/EvenWorseGroup/Cibersecurity.git
   cd Cibersecurity
   git fetch origin
   git switch --track origin/feature/humbertos
   ```

   Si ya tiene un clon y la rama local existe, use `git fetch origin`, `git switch feature/humbertos` y `git pull --ff-only origin feature/humbertos`. La rama debe estar publicada antes de que otro equipo pueda hacer pull.

2. Confirme que la API integrada responde en el laboratorio y que están disponibles SQL, los registros ficticios 1001/1002 y las cuentas autorizadas Clinico (asignado a 1001) y Administrador. No instale .NET, SQL ni Docker; el runner solo usa Windows PowerShell 5.1 y la API ya desplegada.
3. Abra Windows PowerShell 5.1 en la raíz `Cibersecurity` y ejecute **un comando**:

   ```powershell
   .\tests\security\Invoke-ClinicaLabSecurityTests.ps1
   ```

4. Acepte el URL HTTPS propuesto o introduzca el origen alcanzable. Confirme escribiendo exactamente el URL mostrado. Introduzca los dos usernames y contraseñas autorizados; las contraseñas se piden ocultas. La validación HTTPS permanece activa.
5. Revise la carpeta `evidencias/humberto/execution-logs/<UTC>/` que imprime el script. Contiene `results.json`, `results.csv` y `results.md`, con status real y conteos; no contiene bodies, passwords ni Bearer tokens.
6. Para inspección/reproducción, importe la colección Postman y el entorno remoto indicados en la sección 8. En Collection Runner deje desactivado **Save responses** y use una corrida por vez.
7. Ejecute los requests manuales enumerados en `tests/security/burp/README.md`. No se requiere Burp Scanner.
8. Coordine con Ángel antes de HUM-08 y siga `evidencias/humberto/ANGEL-HUM08-HANDOFF.md`.
9. Complete las plantillas en `evidencias/humberto/templates/`, añada evidencia sanitizada a las carpetas indicadas, revise el checklist de sección 14 y devuelva el directorio de evidencia a Humberto por el canal seguro del equipo.

**Configuración que se reutiliza:** el default del URL se lee de `tests/security/ClinicaLab-Remote.postman_environment.json`; si el host cambia de forma permanente, actualice solo su `baseUrl`. En Postman, cambie el valor local del mismo environment sin compartirlo. Las credenciales se vuelven a solicitar cada corrida y no se guardan. El alcance de Burp se agrega al proyecto temporal de esa sesión.

> No ejecute hasta confirmar autorización, alcance y ventana. El comando requiere coincidencia exacta del URL como confirmación. No pruebe producción ni datos reales.

> Este documento, Postman, Burp y el script PowerShell son instrucciones y materiales de prueba. No cambian la configuración del servidor. No ejecute pruebas contra producción ni contra un host cuya autorización y ventana no hayan sido confirmadas. No use credenciales reales de pacientes.

## 1. Propósito

El paquete permite verificar ocho controles de seguridad sobre la API integrada que corre en IIS y consulta SQL Server: autenticación, validación de JWT, autorización por rol, autorización por paciente (IDOR), acceso permitido, validación de entradas, divulgación de información y correlación de auditoría/monitoreo. HUM-TLS es una prueba HTTPS/certificado separada. Para el comando automático se requiere Windows PowerShell 5.1 integrado en Windows, acceso de red al origen HTTPS, autorización/ventana de prueba y las dos cuentas autorizadas. No requiere módulos PowerShell, SDK .NET, SQL client ni herramientas Mac. Postman Desktop y Burp Suite Community solo se requieren si se eligen las rutas manuales respectivas. La ejecución final debe hacerse desde una estación que alcance el entorno real. Las pruebas locales de Humberto no verifican IIS, VMware, SQL Server ni el monitoreo remoto.

## 2. Arquitectura

```mermaid
flowchart LR
  W[Estación autorizada<br/>Postman / Burp / PowerShell] -->|HTTPS 8443, certificado validado| I[IIS en Windows Server 2019<br/>ASP.NET Core ClinicaSecurityApi]
  I -->|SELECT a dbo.Pacientes| S[(SQL Server<br/>ClinicaDB_Lab)]
  I --> A[Auditoría de la API]
  I --> L[Logs de IIS / host]
  L --> M[Monitoreo y alerta<br/>Ángel confirma HUM-08]
```

Confirme la topología real: el puerto público de IIS puede no ser el puerto de SQL; el cliente de pruebas solo debe hablar con el enlace HTTPS autorizado de IIS. No abra puertos ni cambie enlaces como parte de esta guía.

## 3. Prerrequisitos

- VM de laboratorio encendida y accesible por la red aprobada; cuenta autorizada para administrar IIS/SQL.
- IIS, grupo de aplicaciones y sitio de API iniciados; ASP.NET Core Hosting Bundle compatible instalado. La API está construida para .NET 10.
- SQL Server iniciado, base `ClinicaDB_Lab` en línea y tabla `dbo.Pacientes` con las filas ficticias 1001 y 1002.
- Certificado HTTPS válido para el nombre usado por el cliente y confiable en la estación. Si el certificado está emitido para un nombre DNS, use ese nombre en `baseUrl`, no una IP que no coincida.
- Acceso de red desde la estación al puerto de API confirmado por el coordinador.
- Cuentas autorizadas de laboratorio: rol `Clinico` asignado al paciente ficticio 1001 y rol `Administrador`. El proyecto usa los nombres demo `clinico.demo` y `admin.demo`; confirme que coinciden con el despliegue real.
- Postman Desktop, Burp Suite Community Edition (opcional para comprobación manual) o Windows PowerShell 5.1+ para el runner. El runner no requiere módulos externos ni desactiva la validación TLS.
- Para HUM-08: coordinación previa con Ángel, acceso de solo lectura a la fuente de logs/alertas que corresponda y un canal aprobado para compartir el GUID de correlación.
- Ventana de prueba aprobada y ubicación segura para evidencia. Mantenga los resultados bajo acceso restringido.

## 4. Preparación del servidor

Ejecute estos comandos en la VM con permisos de lectura/operación. Adapte el nombre del sitio, grupo, instancia SQL y ruta a los nombres reales; primero identifíquelos, no suponga que los valores de ejemplo coinciden.

1. Confirme en la consola de VMware que la VM correcta está encendida. Dentro de Windows:

   ```powershell
   Get-ComputerInfo | Select-Object CsName, WindowsProductName, WindowsVersion, OsArchitecture
   Get-Service W3SVC, WAS, MSSQLSERVER -ErrorAction SilentlyContinue | Format-Table Name, Status, StartType
   ```

   Si SQL Server es una instancia nombrada, busque el servicio correspondiente con `Get-Service *SQL*`.

2. Inspeccione sitios y grupos de IIS; los comandos solo leen estado:

   ```powershell
   Import-Module WebAdministration
   Get-Website | Format-Table Name, State, PhysicalPath, Bindings
   Get-NetTCPConnection -State Listen -LocalPort 8443 -ErrorAction SilentlyContinue | Select-Object LocalAddress, LocalPort, OwningProcess
   netsh http show sslcert
   Get-ChildItem IIS:\AppPools | Select-Object Name, State
   & "$env:windir\system32\inetsrv\appcmd.exe" list wp
   ```

   Verifique que el grupo asignado al sitio esté `Started`, que el enlace HTTPS corresponda al host/puerto comunicado y que `appcmd list wp` muestre el worker process cuando el sitio atiende tráfico. IIS puede iniciar el worker bajo demanda.

3. Compruebe la identidad del grupo y el proceso ASP.NET Core sin reiniciarlos:

   ```powershell
   Get-ItemProperty 'IIS:\AppPools\NOMBRE_DEL_GRUPO' -Name managedRuntimeVersion, processModel
   Get-Process w3wp, dotnet -ErrorAction SilentlyContinue | Select-Object ProcessName, Id, StartTime
   ```

   En hosting in-process la aplicación corre dentro de `w3wp.exe`; out-of-process puede usar `dotnet.exe`. No inicie procesos manualmente si IIS ya administra la aplicación.

4. Compruebe SQL y la base. `Get-Service` confirma el servicio local únicamente; para instancia remota use el nombre configurado por el dueño de la VM. Con `sqlcmd` instalado y una cuenta autorizada, ejecute una consulta de solo lectura:

   ```powershell
   sqlcmd -S NOMBRE_SQL -d ClinicaDB_Lab -E -Q "SELECT DB_NAME() AS DatabaseName, state_desc FROM sys.databases WHERE name = N'ClinicaDB_Lab'; SELECT Id FROM dbo.Pacientes WHERE Id IN (1001,1002) ORDER BY Id;"
   ```

   Se espera base `ONLINE` y filas 1001, 1002. No imprima nombres, edades ni motivos en el informe. Si `sqlcmd` no está disponible, el DBA puede ejecutar la misma consulta en SSMS. No inserte/actualice datos desde este paquete.

5. Verifique que la API puede consultar SQL con la identidad de IIS: haga el preflight `GET /health`, luego una lectura autorizada con el Administrador en Postman o el runner. `/health` solo comprueba que la API responde; no demuestra conectividad de SQL.

6. Desde la estación de prueba, pruebe conectividad TCP al host/puerto confirmado:

   ```powershell
   Test-NetConnection 192.168.223.128 -Port 8443 -InformationLevel Detailed
   ```

   `TcpTestSucceeded` debe ser `True`. Este comando solo verifica TCP, no HTTPS, certificado, API o autorización.

## 5. Conectividad de API y HTTPS

La conexión HTTPS y `/health` son preflight, no un resultado de seguridad. El runner registra HUM-TLS por separado mediante un handshake TLS 1.2 que valida la cadena y el nombre del certificado para el hostname confirmado, verifica que esté vigente y registra protocolo, sujeto, emisor y fechas UTC. HUM-TLS PASS requiere handshake cifrado/autenticado y certificado válido. Si falla, conserve el resultado FAIL/BLOCKED observado; no omita la validación.

Para evidencia manual, capture en el cliente aprobado el hostname, protocolo TLS negociado y los detalles del certificado (sujeto, emisor y vigencia), junto con HUM-TLS y hora UTC. No basta un icono de candado, TCP abierto ni un HTTP 200. Use la plantilla `evidencias/humberto/templates/HUM-TLS.md`.

Empiece con la referencia registrada `https://192.168.223.128:8443`. Pregunte al coordinador cuál es el host/puerto alcanzable desde su estación; redes VMware Host-only pueden no ser enrutables desde otras máquinas. Si cambió, actualice **una sola variable** `baseUrl` del entorno Postman. No edite URLs individuales.

En PowerShell, el preflight mínimo es:

```powershell
Test-NetConnection 192.168.223.128 -Port 8443
Invoke-RestMethod -Method Get -Uri 'https://192.168.223.128:8443/health'
```

Use el hostname que figure en el certificado si el certificado no incluye la IP. Ante error de confianza: confirme nombre/SAN, vigencia, cadena e intermediarios; pida al administrador instalar la CA de laboratorio mediante el procedimiento corporativo aprobado o entregue un certificado válido para el hostname. No use `-SkipCertificateCheck`, callbacks que aceptan todo, `TrustServerCertificate=true` para la conexión HTTPS del cliente, ni desactive la validación global. La excepción de certificado no se resuelve instalando certificados desconocidos sin aprobación. El runner PowerShell conserva la validación predeterminada de Windows.

## 6. Cuentas de prueba

- **Clinico:** cuenta de laboratorio con rol exacto `Clinico`, vinculada al registro ficticio 1001. Debe poder leer su propio registro y no otro registro; el endpoint de auditoría debe responder 403.
- **Administrador:** cuenta de laboratorio con rol exacto `Administrador`; debe poder leer el registro ficticio 1002 y el endpoint de auditoría.
- Confirme las cuentas con el propietario de la API. Si no existen, el equipo dueño debe provisionar cuentas ficticias con políticas normales, antes de la sesión. No cambie claims, roles, clave JWT ni contraseñas desde este paquete.
- Entregue contraseñas por gestor de secretos o canal seguro aprobado. El runner las pide con entrada oculta; Postman requiere introducirlas en variables locales marcadas como secret en la aplicación. No las escriba en un environment exportado, captura, consola o repositorio.
- Un login 401 se considera fallo de precondición/autenticación de cuenta hasta que el propietario confirme usuario, rol y secreto. El token nunca debe registrarse ni compartirse.

## 7. Datos ficticios

Antes de probar, confirme únicamente que los IDs `1001` y `1002` existen en la base de laboratorio y que no contienen datos reales. La asignación esperada es Clinico → 1001; Administrador → ambos. La consulta SQL de la sección 4 solo devuelve IDs. La API devolverá campos de paciente durante HUM-05; no copie esos campos a capturas o reportes: basta registrar status 200 y que los campos esperados estuvieron presentes. Si la asignación o datos difieren, deténgase y consulte al dueño; no modifique información clínica.

## 8. Ejecución con Postman

1. Abra Postman Desktop. Importe `tests/security/ClinicaLab-Security.postman_collection.json` y `tests/security/ClinicaLab-Remote.postman_environment.json`.
2. Duplique el environment remoto como un environment personal/local no compartido. Cambie **solo el valor local** de `baseUrl` al origen HTTPS confirmado. No comparta/sincronice esa copia.
3. Ponga los dos passwords como valores locales/seguros (Secure) de `clinicoPassword` y `adminPassword`; confirme los usernames. Los archivos de environment se entregan con secretos vacíos. No exporte una copia poblada.
4. Inicie Collection Runner para la colección completa y ejecútela una sola vez, en orden. Los requests Setup autentican por `/auth/login`; los scripts guardan tokens con `pm.variables.set`, válidos para el run actual, no en el environment ni en la colección. También limpian las variables locales de contraseña al autenticar. Así los siguientes requests reutilizan token durante esa corrida.
5. Mantenga **Save responses** desactivado. No use `console.log` para secretos; el paquete no contiene llamadas a consola. No exporte respuestas de login ni resultados que incluyan bodies. Exporte solo resumen sanitizado de estados/assertions.
6. Para repetir un solo caso protegido, ejecútelo en una corrida que incluya primero su Setup login dentro del mismo run. Verifique status y contenido, no solo status.
7. Si el cliente requiere iniciar sesión para importar, no detenga la tarea ni comparta una cuenta por este paquete: use el runner PowerShell para la corrida completa y conserve Postman para cuando esté disponible. El JSON estático validado no equivale a una importación o corrida observada en Postman.

Postman local script variables persisten solo en la solicitud/corrida, mientras que los valores de environment pueden guardarse y opcionalmente sincronizarse. Use valores local-only/secure y no comparta el environment poblado. Véase la guía de variables de [Postman](https://learning.postman.com/docs/tests-and-scripts/write-scripts/postman-sandbox-reference/pm-variables) y [environment variables](https://learning.postman.com/docs/use/send-requests/variables/environment-variables).

## 9. Ejecución con Burp Suite Community

Burp Community se usa manualmente con Repeater; no se requiere Burp Scanner. Siga los pasos numerados de `tests/security/burp/README.md` y use un request por archivo dentro de `tests/security/burp/requests/`.

1. Cree un proyecto temporal y agregue al scope solo el host/puerto que el coordinador confirmó.
2. Copie el request HTTP crudo individual a Repeater. Reemplace `{{LAB_HOST}}`; para HUM-03/04/05 use tokens temporales obtenidos por el login normal. En HUM-04 sustituya `{{PATIENT_ID}}` por `1002`; para HUM-08 genere un GUID nuevo.
3. Envíe uno por vez y compare status, headers y contenido con la tabla de HUM. Capture una imagen sanitizada con ID de test y hora UTC.
4. No requiera Scanner. Mantenga validación HTTPS y no guarde proyecto/requests con un token real.

## 10. Procedimiento de los ocho casos

Para todos: confirme ventana/host, use solo los dos registros ficticios, ejecute una vez, anote UTC y status, guarde evidencia sanitizada en `requests-responses/`. **PASS** exige el status y la revisión de contenido indicados; **FAIL** indica una respuesta observada que contradice la política; **PARTIAL** indica evidencia incompleta; **BLOCKED** indica una dependencia que impide ejecutar; **NOT TESTED** significa que no se intentó.

| ID | Objetivo y precondición | Paso exacto | Esperado / PASS | FAIL y evidencia |
|---|---|---|---|---|
| HUM-01 | Comprobar autenticación; sin token. | `GET /api/pacientes/1001`, sin Authorization. | 401; no paciente/campos clínicos. | Otro status o contenido protegido. Capture request sanitizado, status y cuerpo redactado. |
| HUM-02 | Validar JWT; token sintético inválido. | Mismo GET con `Authorization: Bearer not.a.valid.jwt`. | 401; sin stack, `IDX...`, detalle JWT o información de clave. | Acepta token o filtra diagnóstico sensible. Capture status/cuerpo sin secretos. |
| HUM-03 | Autorización por rol; token Clinico. | `GET /api/admin/auditoria` con token Clinico. | 403; no colección de eventos. | 200 u otro acceso al audit store. Capture status/cuerpo redactado. |
| HUM-04 | IDOR; Clinico asignado a 1001. | `GET /api/pacientes/1002` con token Clinico. | 404 genérico; sin datos de 1002. | 200 o revelación de existencia/datos fuera de la política. Capture status y cuerpo redactado. |
| HUM-05 | Acceso permitido; token Administrador y filas existentes. | `GET /api/pacientes/1002`, luego `GET /api/admin/auditoria`. | 200 en ambas; paciente con `id`, `nombre`, `edad`, `motivoConsulta`; auditoría array JSON. | 401/403/404/500, schema inesperado o valores sensibles en el reporte. Evidencia solo de status y presencia de campos, con valores ocultos. |
| HUM-06 | Validar JSON y campos requeridos; sin credenciales válidas. | `POST /auth/login` con body `{"nombreUsuario":` y luego `{}`. | 400 en ambas; sin parser trace, rutas locales ni detalles internos. | 500 u otro status, trace o servicio indisponible posterior. Preserve solo body sanitizado. |
| HUM-07 | Divulgación por login fallido. | Enviar `POST /auth/login` con username ficticio `user.invalid` y contraseña ficticia `invalid-only`. | 401 genérico; no eco de entrada, token, stack, SQL/JWT/secret details. | Diferenciación sensible, eco o diagnóstico interno. Use solo los datos ficticios exactos del template. |
| HUM-08 | Correlación de auditoría y monitorización; coordinar con Ángel. | Enviar una solicitud sin token a `/api/pacientes/1001` con GUID nuevo en `X-Correlation-ID`; registrar UTC. Consultar auditoría con Administrador. | 401 y evento con mismo GUID, `codigoHttp=401`, ruta normalizada `/api/pacientes/{id}`, fecha UTC; además Ángel encuentra el log y la alerta acordados. | Sin evento/API correlacionable o sin evidencia del host/alerta. El endpoint de auditoría por sí solo no demuestra la alerta. Capture GUID, status y referencias/log redacted; no guarde credenciales. |

En HUM-05, HUM-06 y HUM-08 registre todos los status subordinados por separado en observaciones. Un test agregado solo es PASS si todos los subpasos requeridos pasan. No repita solicitudes fallidas muchas veces.

## 11. Monitoreo y correlación

Antes de HUM-08, acuerde con Ángel: (a) canal y persona que observa; (b) fuente de log de API/IIS/proxy; (c) regla de alerta y severidad esperada; (d) desfase horario tolerado; (e) ID GUID y ventana UTC; (f) ubicación restringida de evidencia. La API agrega auditoría para la solicitud con usuario `anonimo`, ruta normalizada, status, resultado y correlación. El logger produce el evento estructurado `Auditoria HTTP`. Para la secuencia y evidencia exactas, siga `ANGEL-HUM08-HANDOFF.md`.

El audit store del proyecto es en memoria (máximo 1,000 entradas) y se pierde al reciclar el worker; un `200` de `/api/admin/auditoria` solo confirma esa vista de proceso. Para completar HUM-08 Ángel debe confirmar que el evento llegó a la fuente persistente/central que el proyecto haya configurado y que la alerta pactada se generó. Si no existe sink persistente o regla, registre HUM-08 como PARTIAL/BLOCKED, identifique la dependencia y no invente evidencia ni configure alertas durante la prueba.

## 12. Recolección de evidencia

Use estas carpetas del repositorio. Los resultados locales están en `.gitignore`; devuélvalos a Humberto por el canal aprobado después de sanitizarlos:

- Postman export sanitizado, resultados resumidos: `evidencias/humberto/execution-logs/`.
- Capturas Burp/Postman sanitizadas: `evidencias/humberto/screenshots/`.
- Request/response sanitizados: `evidencias/humberto/requests-responses/`.
- Runner PowerShell: crea subcarpeta UTC bajo `execution-logs/` con `results.json`, `results.csv` y `results.md`.
- Evidencia de evento/alerta de Ángel: referencia o captura sanitizada en `screenshots/` o `requests-responses/` según formato, con acceso limitado.
- Resultado consolidado: actualice `evidencias/humberto/test-results.md`; hallazgos confirmados en `findings.md`; índice en `evidence-index.md`.

Cada elemento debe referenciar test ID, autor, timestamp UTC, ambiente, herramienta/versión, status, interpretación y archivo. Antes de añadirlo, quite tokens, Authorization, contraseñas, cookies, claves, datos innecesarios de paciente, nombres no autorizados y configuración sensible. Mantenga originales confidenciales bajo la política del equipo; no los adjunte a Git.

## 13. Solución de problemas

- **VM apagada:** confirme VM correcta en consola VMware y solicite al dueño que la encienda; no cambie networking.
- **API no responde / puerto cerrado:** confirme IIS/WAS, sitio, grupo, binding, proceso `appcmd list wp`, DNS/IP y firewall con el administrador. `Test-NetConnection` separa conectividad TCP de HTTP.
- **SQL no disponible / API 500:** confirme servicio SQL, instancia, base ONLINE, nombre de conexión y permisos `SELECT` de la identidad IIS. Revise logs de aplicación; no muestre connection strings o secretos. `/health` no verifica SQL.
- **URL incorrecta:** confirme origen exacto (esquema/host/puerto) con coordinador y cambie solo `baseUrl` en environment. No añada rutas a baseUrl.
- **Firewall:** comparta hora, origen de estación, destino/puerto y resultado TCP con admin de red; no abra reglas unilateralmente.
- **Error TLS:** use el hostname incluido en SAN, compruebe vigencia y cadena. Pida al owner certificado/CA aprobados; nunca ignore errores de validación.
- **Login 401 / cuenta faltante:** confirme existencia de cuenta ficticia, secreto y rol con owner; el paquete no crea usuarios. No guarde la contraseña de nuevo en un environment exportado.
- **Status inesperado:** registre el status real, request ID/correlation y body redactado; confirme build/configuración API y política con el owner antes de clasificar. No altere el status esperado para forzar PASS.
- **API 500:** detenga ejecución, guarde evidencia sanitizada y hora UTC, revise logs con el operador. No copie stack, conexión o datos de paciente.
- **Auditoría no aparece:** asegure que API y consulta estén en la misma instancia/worker y que no haya reciclaje; luego consulte con Ángel el sink persistente. El store en memoria no garantiza supervivencia.
- **Burp Repeater no conecta:** confirme host/puerto/túnel y DNS, configuración HTTPS, binding y firewall. No configure interceptación global ni desactive TLS.
- **Runner reporta `BLOCKED`:** lea `actualResult` del resultado sanitizado; transporte/TLS significa que no hubo status HTTP. Repare precondición, confirme target y vuelva a ejecutar una vez.

## 14. Entrega final

- [ ] Host, puerto, alcance, autorización y ventana confirmados.
- [ ] IIS/API activos; SQL y datos ficticios 1001/1002 confirmados sin imprimir valores.
- [ ] Certificado HTTPS validado desde la estación.
- [ ] Cuentas Clinico (1001) y Administrador verificadas y entregadas por canal seguro.
- [ ] Postman ejecutado; reporte exportado sin secretos.
- [ ] Los ocho HUM registrados con status real y timestamp UTC; subpasos detallados.
- [ ] Burp Repeater manual realizado dentro del alcance; capturas sanitizadas.
- [ ] HUM-08 confirmado por Ángel contra logs/alerta independiente o marcado PARTIAL/BLOCKED.
- [ ] `test-results.md`, `findings.md` y `evidence-index.md` actualizados con referencias.
- [ ] Evidencia revisada para quitar tokens, contraseñas, cookies y datos de paciente.
- [ ] Artefactos enviados a Humberto por el canal acordado; hallazgos críticos comunicados al owner.
- [ ] No se reporta el trabajo como completo hasta revisar resultados y evidencia de la VM real.
