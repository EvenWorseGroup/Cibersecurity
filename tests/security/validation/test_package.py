import json
import pathlib
import re
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[3]
SECURITY = ROOT / 'tests' / 'security'
EVIDENCE = ROOT / 'evidencias' / 'humberto'
EXPECTED = {
    'HUM-01': '401', 'HUM-02': '401', 'HUM-03': '403', 'HUM-04': '404',
    'HUM-05': '200', 'HUM-06': '400', 'HUM-07': '401', 'HUM-08': '401',
}
BURP_FILES = {
    'HUM-01': 'HUM-01-no-bearer.http', 'HUM-02': 'HUM-02-invalid-jwt.http',
    'HUM-03': 'HUM-03-clinico-audit.http', 'HUM-04': 'HUM-04-clinico-patient-idor.http',
    'HUM-05': 'HUM-05a-admin-patient.http', 'HUM-06': 'HUM-06a-malformed-json.http',
    'HUM-07': 'HUM-07-failed-login-disclosure.http', 'HUM-08': 'HUM-08-correlation.http',
}


def flatten(items):
    for item in items:
        yield item
        yield from flatten(item.get('item', []))


class PackageValidation(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.collection = json.loads((SECURITY / 'ClinicaLab-Security.postman_collection.json').read_text(encoding='utf-8'))
        cls.environments = [json.loads(p.read_text(encoding='utf-8')) for p in SECURITY.glob('*postman_environment.json')]
        cls.requests = list(flatten(cls.collection['item']))

    def test_collection_has_all_eight_hum_groups_and_status_assertions(self):
        groups = {item['name'].split(' — ', 1)[0]: item for item in self.collection['item'] if item['name'].startswith('HUM-')}
        self.assertEqual(set(groups), set(EXPECTED))
        for test_id, status in EXPECTED.items():
            scripts = '\n'.join('\n'.join(event['script']['exec']) for req in flatten([groups[test_id]]) for event in req.get('event', []))
            self.assertRegex(scripts, rf'to\.have\.status\({status}\)')

    def test_every_postman_request_url_uses_baseurl(self):
        for item in self.requests:
            if 'request' in item:
                self.assertIn('{{baseUrl}}', item['request']['url'], item['name'])

    def test_environment_templates_have_blank_secrets_and_remote_default(self):
        for environment in self.environments:
            values = {entry['key']: entry['value'] for entry in environment['values']}
            for key in ('clinicoPassword', 'adminPassword'):
                self.assertEqual(values[key], '', f'{environment["name"]}: {key}')
        remote = next(env for env in self.environments if 'Remote' in env['name'])
        remote_url = next(v['value'] for v in remote['values'] if v['key'] == 'baseUrl')
        self.assertTrue(remote_url.startswith('https://'))
        self.assertTrue(remote_url.endswith(':8443'))

    def test_postman_tokens_are_run_local_not_saved_to_environment(self):
        serialized = json.dumps(self.collection)
        self.assertIn('pm.variables.set(\'clinicoToken\'', serialized)
        self.assertIn('pm.variables.set(\'adminToken\'', serialized)
        self.assertNotIn("pm.environment.set('clinicoToken'", serialized)
        self.assertNotIn("pm.environment.set('adminToken'", serialized)
        self.assertNotIn("pm.environment.set('correlationId'", serialized)
        self.assertNotIn('console.log', serialized)
        self.assertIn("pm.environment.unset('clinicoPassword')", serialized)
        self.assertIn("pm.environment.unset('adminPassword')", serialized)

    def test_remote_address_is_not_embedded_in_requests_or_runner(self):
        serialized = json.dumps(self.collection)
        script = (SECURITY / 'Invoke-ClinicaLabSecurityTests.ps1').read_text(encoding='utf-8')
        burp = '\n'.join(p.read_text(encoding='utf-8', errors='replace') for p in (SECURITY / 'burp' / 'requests').glob('*.http'))
        default_url = next(v['value'] for env in self.environments if 'Remote' in env['name'] for v in env['values'] if v['key'] == 'baseUrl')
        default_origin = re.sub(r'^https://', '', default_url).rstrip('/')
        self.assertNotIn(default_origin, serialized)
        self.assertNotIn(default_origin, script)
        self.assertNotIn(default_origin, burp)

    def test_powershell_runner_targets_ps51_without_tls_bypass_and_creates_reports(self):
        script = (SECURITY / 'Invoke-ClinicaLabSecurityTests.ps1').read_text(encoding='utf-8')
        for marker in ('PSVersionTable', 'Get-DefaultBaseUrl', 'Invoke-TcpPreflight', 'Invoke-TlsCheck', 'HUM-TLS', 'exact target URL', 'AsSecureString', 'results.json', 'results.csv', 'results.md'):
            self.assertIn(marker, script)
        self.assertIn('tests = $script:Results.ToArray()', script)
        self.assertNotIn('tests = @($script:Results)', script)
        self.assertNotRegex(script, r'(?i)ServerCertificateCustomValidationCallback|ServerCertificateValidationCallback|SkipCertificateCheck|TrustServerCertificate\s*=\s*true')
        self.assertNotIn('dotnet ', script.lower())
        self.assertIn('Invoke-LabRequest', script)
        for test_id in EXPECTED:
            self.assertIn(test_id, script)

    def test_burp_raw_requests_are_one_case_each_and_content_lengths_match(self):
        folder = SECURITY / 'burp' / 'requests'
        files = sorted(folder.glob('*.http'))
        self.assertEqual(len(files), 10)
        for test_id, filename in BURP_FILES.items():
            self.assertTrue((folder / filename).is_file(), test_id)
        for path in files:
            payload = path.read_bytes()
            request = payload.decode('utf-8')
            self.assertIn('Host: {{LAB_HOST}}', request, path.name)
            self.assertTrue(request.startswith(('GET ', 'POST ')), path.name)
            request_without_expected_bad_token = request.replace('Bearer not.a.valid.jwt', '')
            self.assertNotRegex(request_without_expected_bad_token, r'(?i)Bearer\s+(?!\{\{)([A-Za-z0-9_-]+\.){2}')
            head, sep, body = payload.partition(b'\r\n\r\n')
            if b'Content-Length:' in head:
                declared = int(re.search(rb'(?im)^Content-Length:\s*(\d+)', head).group(1))
                self.assertEqual(declared, len(body), path.name)
        self.assertTrue((SECURITY / 'burp' / 'README.md').is_file())

    def test_evidence_return_package_and_eight_templates_exist(self):
        for folder in ('screenshots', 'requests-responses', 'execution-logs', 'templates'):
            self.assertTrue((EVIDENCE / folder).is_dir())
        for test_id in EXPECTED:
            self.assertTrue((EVIDENCE / 'templates' / f'{test_id}.md').is_file())
        self.assertTrue((EVIDENCE / 'templates' / 'HUM-TLS.md').is_file())
        for file in ('GUIA_EJECUCION_COORDINADOR.md', 'ANGEL-HUM08-HANDOFF.md', 'test-results.md', 'findings.md', 'report-section.md', 'evidence-index.md', '.gitignore'):
            self.assertTrue((EVIDENCE / file).is_file())

    def test_guide_and_scripts_have_no_personal_mac_paths(self):
        for path in [SECURITY / 'Invoke-ClinicaLabSecurityTests.ps1', SECURITY / 'README.md', EVIDENCE / 'GUIA_EJECUCION_COORDINADOR.md']:
            content = path.read_text(encoding='utf-8')
            self.assertNotRegex(content, r'/Users/[^/]+|/opt/homebrew|/private/tmp')
        guide = (EVIDENCE / 'GUIA_EJECUCION_COORDINADOR.md').read_text(encoding='utf-8')
        self.assertIn('.\\tests\\security\\Invoke-ClinicaLabSecurityTests.ps1', guide)
        self.assertIn('git switch --track origin/feature/humbertos', guide)

    def test_windows_powershell_validation_workflow_is_documented_not_api_execution(self):
        validator = SECURITY / 'validation' / 'Validate-PowerShell.ps1'
        workflow = ROOT / '.github' / 'workflows' / 'security-package-validation.yml'
        self.assertTrue(validator.is_file())
        self.assertTrue(workflow.is_file())
        workflow_text = workflow.read_text(encoding='utf-8')
        self.assertIn('ParseFile', validator.read_text(encoding='utf-8'))
        self.assertIn('Test-ExpectedGuardResult', validator.read_text(encoding='utf-8'))
        self.assertIn('Normalize-ProcessText', validator.read_text(encoding='utf-8'))
        self.assertIn('VALIDATOR_CONFIRMATION_PROMPT_REACHED', validator.read_text(encoding='utf-8'))
        self.assertIn('CLINICALAB_VALIDATION_CONFIRMATION', validator.read_text(encoding='utf-8'))
        self.assertIn('$runnerExitCode = `$LASTEXITCODE', validator.read_text(encoding='utf-8'))
        self.assertIn('exit `$runnerExitCode', validator.read_text(encoding='utf-8'))
        self.assertIn('[Console]::Error.WriteLine', validator.read_text(encoding='utf-8'))
        self.assertIn('Get-CombinedChildDiagnostic', validator.read_text(encoding='utf-8'))
        self.assertIn('$ProcessResult.StdOut', validator.read_text(encoding='utf-8'))
        self.assertIn('$ProcessResult.StdErr', validator.read_text(encoding='utf-8'))
        self.assertNotIn('StandardInputEncoding', validator.read_text(encoding='utf-8'))
        self.assertIn('Correct confirmation contract OK', validator.read_text(encoding='utf-8'))
        self.assertIn('closed-loopback TCP preflight recorded BLOCKED', validator.read_text(encoding='utf-8'))
        self.assertIn('Target confirmation did not match', validator.read_text(encoding='utf-8'))
        self.assertNotIn("[''']https", validator.read_text(encoding='utf-8'))
        self.assertIn('loopback', validator.read_text(encoding='utf-8'))
        self.assertIn('Embedded Postman JavaScript syntax OK', validator.read_text(encoding='utf-8'))
        self.assertIn('windows-2022', workflow.read_text(encoding='utf-8'))
        self.assertIn('shell: powershell', workflow.read_text(encoding='utf-8'))
        self.assertIn('unittest discover', workflow.read_text(encoding='utf-8'))
        self.assertIn('System.Management.Automation.Language.Parser', workflow_text)
        self.assertLess(workflow_text.index('Parse every security PowerShell file first'), workflow_text.index('.\\tests\\security\\validation\\Validate-PowerShell.ps1'))
        self.assertIn('StartLineNumber', workflow_text)
        self.assertIn('StartColumnNumber', workflow_text)
        self.assertIn('git diff --check HEAD^ HEAD', workflow_text)

    def test_ignore_rules_protect_generated_results_and_secrets(self):
        security_ignore = (SECURITY / '.gitignore').read_text(encoding='utf-8')
        evidence_ignore = (EVIDENCE / '.gitignore').read_text(encoding='utf-8')
        self.assertIn('.env', security_ignore)
        for marker in ('/execution-logs/*', '/screenshots/*', '/requests-responses/*'):
            self.assertIn(marker, evidence_ignore)


if __name__ == '__main__':
    unittest.main()
