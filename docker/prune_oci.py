"""Remove OCI SDK service packages that oracle-snatch never imports.

Used by the Dockerfile build stage; keeps the services named in $OCI_KEEP
plus the SDK's own infrastructure modules."""
import ast, os, shutil
root = "/install/lib/python3.12/site-packages/oci"
keep = set(os.environ["OCI_KEEP"].split())
tree = ast.parse(open(f"{root}/__init__.py").read())
services = set()
for node in ast.walk(tree):
    if isinstance(node, ast.ImportFrom) and node.level == 1 and node.module is None:
        services.update(a.name for a in node.names)
infra = {"auth", "config", "constants", "decorators", "exceptions", "regions",
         "pagination", "retry", "fips", "circuit_breaker",
         "developer_tool_configuration"}
removed = 0
for name in sorted(services - keep - infra):
    path = os.path.join(root, name)
    if os.path.isdir(path):
        shutil.rmtree(path)
        removed += 1
print(f"removed {removed} unused OCI service packages")
