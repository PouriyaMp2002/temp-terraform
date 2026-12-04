#!/usr/bin/env python3
"""One-time administrator operation. Run inside the target VPC, never in release CD."""
import argparse
import base64
import hashlib
import hmac
import json
import os
from pathlib import Path
import re
import secrets
import shutil
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[2]
parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument('environment', choices=['dev', 'prod'])
parser.add_argument('image_tag')
parser.add_argument('--resume', action='store_true', help='Explicitly allow retry after a partial initial workload apply; may overwrite live image settings.')
args = parser.parse_args()
if not re.fullmatch(r'sha-[a-f0-9]{40}-[0-9]+-[0-9]+', args.image_tag):
    parser.error('Invalid release tag')
ENV = args.environment
REGION = 'us-east-1'
CLUSTER = f'platform-{ENV}-eks'


def run(cmd, *, data=None, capture=False, sensitive=False, check=True):
    result = subprocess.run(cmd, input=data, text=True, cwd=ROOT,
                            stdout=subprocess.PIPE if capture or sensitive else None,
                            stderr=subprocess.PIPE if capture or sensitive else None)
    if check and result.returncode:
        if sensitive:
            raise SystemExit('A credential/database operation failed; inspect permissions and DB connectivity (secret output suppressed).')
        if result.stderr:
            print(result.stderr, end='')
        raise SystemExit(f'Command failed: {cmd[0]} {cmd[1]}')
    return result


def aws(*cmd, **kwargs):
    return run(['aws', '--region', REGION, '--no-cli-pager', *cmd], **kwargs)


def output(layer, key):
    return run(['terraform', f'-chdir=environments/{ENV}/{layer}', 'output', '-raw', key], capture=True).stdout.strip()


def kube(*cmd, **kwargs):
    return run(['kubectl', '--context', CLUSTER, *cmd], **kwargs)


def apply(path):
    kube('apply', '-f', str(path))


def apply_json(obj):
    kube('apply', '-f', '-', data=json.dumps(obj))


def configmap(name, files):
    cmd = ['create', 'configmap', name, '-n', 'application', '--dry-run=client', '-o', 'json']
    cmd += [f'--from-file={f.name}={f}' for f in files]
    result = kube(*cmd, capture=True)
    apply_json(json.loads(result.stdout))


def psql(credentials, sql):
    # Credentials pass through stdin, not command-line arguments, logs or files.
    encoded = base64.b64encode(credentials['password'].encode()).decode()
    wrapper = ('IFS= read -r pw; export PGPASSWORD="$(printf %s "$pw" | base64 -d)"; '
               'unset pw; exec psql -X -q -v ON_ERROR_STOP=1 -h "$1" -p "$2" -U "$3" -d "$4"')
    kube('-n', 'application', 'exec', '-i', 'db-migration', '--', 'sh', '-c', wrapper, 'sh',
         credentials['host'], str(credentials['port']), credentials['username'], credentials['dbname'],
         data=encoded + '\n' + sql + '\n', sensitive=True)


def secret_value(secret_id, missing_ok=False):
    result = aws('secretsmanager', 'get-secret-value', '--secret-id', secret_id,
                 '--query', 'SecretString', '--output', 'text', sensitive=True, check=False)
    if result.returncode:
        if missing_ok and 'ResourceNotFoundException' in (result.stderr or ''):
            # A secret container must exist, but may have no AWSCURRENT version.
            aws('secretsmanager', 'describe-secret', '--secret-id', secret_id, capture=True)
            return None
        raise SystemExit('Cannot read secret: verify IAM/KMS permissions and secret state.')
    return json.loads(result.stdout)


def setup_database():
    host = output('data', 'db_address')
    port = int(output('data', 'db_port'))
    db = output('data', 'db_name')
    secret_id = output('data', 'backend_database_secret_name')
    if db != 'ecommerce' or secret_id != f'platform/{ENV}/backend/database':
        raise SystemExit('Unexpected database or secret identity.')
    master = secret_value(output('data', 'master_secret_arn'))
    if master['username'] != 'dbadmin':
        raise SystemExit('Existing SQL requires dbadmin; review database configuration.')
    master = dict(master, host=host, port=port, dbname=db)
    existing = secret_value(secret_id, missing_ok=True)
    if existing is not None:
        if (existing.get('host'), int(existing.get('port', 0)), existing.get('dbname'), existing.get('username')) != (host, port, db, 'ecommerce_app'):
            raise SystemExit('Existing application secret does not match target DB; no changes made.')
        app = existing
        psql(app, 'SELECT 1;')  # Do not rotate or overwrite an existing secret.
    else:
        app = dict(host=host, port=port, dbname=db, username='ecommerce_app', password=secrets.token_hex(32))
    original = (ROOT / 'database/bootstrap/01-application-role.sql').read_text()
    # Keep the existing grants and schema; make just the role creation retry-safe.
    original, count = re.subn(r'CREATE ROLE ecommerce_app\s+NOLOGIN.*?NOBYPASSRLS;',
        "DO $$ BEGIN IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'ecommerce_app') THEN "
        "CREATE ROLE ecommerce_app NOLOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE NOREPLICATION NOBYPASSRLS; "
        "END IF; END $$;", original, count=1, flags=re.S)
    if count != 1:
        raise SystemExit('Unexpected bootstrap SQL; review manually.')
    psql(master, original)
    psql(master, (ROOT / 'database/migrations/001-products.sql').read_text())
    if existing is None:
        # Generate the PostgreSQL SCRAM verifier locally, rather than send a cleartext password in SQL.
        salt = secrets.token_bytes(16)
        salted = hashlib.pbkdf2_hmac('sha256', app['password'].encode(), salt, 4096)
        stored = hashlib.sha256(hmac.new(salted, b'Client Key', 'sha256').digest()).digest()
        server = hmac.new(salted, b'Server Key', 'sha256').digest()
        b64 = lambda b: base64.b64encode(b).decode()
        verifier = f'SCRAM-SHA-256$4096:{b64(salt)}${b64(stored)}:{b64(server)}'
        psql(master, "ALTER ROLE ecommerce_app LOGIN PASSWORD '" + verifier + "';")
    psql(app, 'SELECT * FROM app.products LIMIT 1;')
    if existing is None:
        aws('secretsmanager', 'put-secret-value', '--cli-input-json', 'file:///dev/stdin',
            data=json.dumps({'SecretId': secret_id, 'SecretString': json.dumps(app)}), sensitive=True)
    print('Database bootstrap and application login verified; no credential printed.')


def render_and_deploy(temp):
    account = aws('sts', 'get-caller-identity', '--query', 'Account', '--output', 'text', capture=True).stdout.strip()
    registry = f'{account}.dkr.ecr.{REGION}.amazonaws.com'
    # Preserve the prod HPA/PDB patches from the existing overlay; update only inputs.
    shutil.copytree(ROOT / 'kubernetes/workloads', temp / 'workloads')
    overlay = temp / 'overlays' / ENV
    overlay.mkdir(parents=True)
    original = (ROOT / 'kubernetes/overlays' / ENV / 'kustomization.yaml').read_text()
    images = []
    for service in ('frontend', 'backend'):
        repo = f'platform/{ENV}/{service}'
        digest = aws('ecr', 'describe-images', '--repository-name', repo, '--image-ids', f'imageTag={args.image_tag}',
                     '--query', 'imageDetails[0].imageDigest', '--output', 'text', capture=True).stdout.strip()
        if not re.fullmatch(r'sha256:[a-f0-9]{64}', digest):
            raise SystemExit(f'Invalid image digest for {service}')
        images.append(f'  - name: platform-{service}\n    newName: {registry}/{repo}\n    digest: {digest}')
    original, count = re.subn(r'(?ms)^images:\n.*?(?=^configMapGenerator:)', 'images:\n' + '\n\n'.join(images) + '\n\n', original, count=1)
    if count != 1:
        raise SystemExit('Unexpected overlay structure.')
    original = re.sub(r'(?m)^\s*- DB_SECRET_ID=.*$', '      - DB_SECRET_ID=' + output('data', 'backend_database_secret_name'), original)
    original = re.sub(r'(?m)^\s*- ASSETS_BUCKET=.*$', '      - ASSETS_BUCKET=' + output('data', 'assets_bucket_name'), original)
    (overlay / 'kustomization.yaml').write_text(original)
    kube('apply', '-k', str(overlay))
    for service in ('backend', 'frontend'):
        kube('-n', 'application', 'rollout', 'status', f'deployment/{service}', '--timeout=600s')
    run(['bash', 'scripts/ci/smoke-release.sh', CLUSTER])
    # Use the Terraform-generated ingress, not the existing hardcoded dev YAML.
    ingress = output('ingress', 'ingress_manifest')
    kube('apply', '-f', '-', data=ingress)
    kube('-n', 'application', 'get', 'deployments,services,ingress,hpa,pdb')


def main():
    with tempfile.TemporaryDirectory(prefix='platform-bootstrap-') as name:
        temp = Path(name)
        os.environ['KUBECONFIG'] = str(temp / 'kubeconfig')
        if output('platform', 'cluster_name') != CLUSTER:
            raise SystemExit('Unexpected cluster identity.')
        aws('eks', 'update-kubeconfig', '--name', CLUSTER, '--alias', CLUSTER)
        kube('get', 'nodes')
        kube('wait', '--for=condition=Ready', 'nodes', '--all', '--timeout=180s')
        # Fail before mutations if the controller or images are missing.
        kube('-n', 'kube-system', 'rollout', 'status', 'deployment/aws-load-balancer-controller', '--timeout=180s')
        for service in ('frontend', 'backend'):
            aws('ecr', 'describe-images', '--repository-name', f'platform/{ENV}/{service}', '--image-ids', f'imageTag={args.image_tag}', capture=True)
        run(['bash', 'scripts/ci/scan-images.sh', ENV, args.image_tag])
        sg = output('security', 'backend_security_group_id')
        if not re.fullmatch(r'sg-[a-f0-9]+', sg):
            raise SystemExit('Unexpected backend security group.')
        # Refuse to overwrite existing release unless the operator explicitly requests resume.
        ns = kube('get', 'namespace', 'application', '--ignore-not-found', '-o', 'name', capture=True).stdout.strip()
        if ns:
            existing = kube('-n', 'application', 'get', 'deployment', 'frontend', 'backend', '--ignore-not-found', '-o', 'name', capture=True).stdout.strip()
            if existing and not args.resume:
                raise SystemExit('Existing workload detected. Use ordinary release CD, or --resume only after reviewing a failed initial bootstrap.')
        for filename in ('namespace.yaml', 'service-account.yaml', 'deployment-rbac.yaml'):
            apply(ROOT / 'kubernetes/application' / filename)
        configmap('rds-ca', [ROOT / 'kubernetes/certs/global-bundle.pem'])
        # JSON avoids the placeholder in the existing SecurityGroupPolicy manifest.
        apply_json({'apiVersion':'vpcresources.k8s.aws/v1beta1','kind':'SecurityGroupPolicy',
                    'metadata':{'name':'backend-database-access','namespace':'application'},
                    'spec':{'podSelector':{'matchLabels':{'network-access':'database'}},'securityGroups':{'groupIds':[sg]}}})
        configmap('app-migrations', [ROOT / 'database/bootstrap/01-application-role.sql', ROOT / 'database/migrations/001-products.sql'])
        # This temporary admin pod is removed even if database setup fails.
        existing_pod = kube('-n', 'application', 'get', 'pod', 'db-migration', '--ignore-not-found', '-o', 'name', capture=True).stdout.strip()
        if existing_pod:
            raise SystemExit('A db-migration pod already exists; investigate/delete it before continuing.')
        try:
            apply(ROOT / 'kubernetes/tests/db-migration.yaml')
            kube('-n', 'application', 'wait', '--for=condition=Ready', 'pod/db-migration', '--timeout=300s')
            setup_database()
        finally:
            kube('-n', 'application', 'delete', 'pod', 'db-migration', '--ignore-not-found', '--wait=true', check=False)
            kube('-n', 'application', 'delete', 'configmap', 'app-migrations', '--ignore-not-found', check=False)
        render_and_deploy(temp)
    print(f'Initial {ENV} bootstrap complete. Verify ALB externally before enabling normal releases.')


if __name__ == '__main__':
    main()
