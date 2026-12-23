"""Add trust for exactly this image repository, leaving existing entries intact."""
import json
from pathlib import Path
import tempfile, os
path = Path("/etc/containers/policy.json")
policy = json.loads(path.read_text())
repo = "ghcr.io/giesse/bluefin-dx-minimal"
expected = [{"type":"sigstoreSigned","keyPath":"/usr/lib/pki/containers/giesse-bluefin-dx-minimal.pub","signedIdentity":{"type":"matchRepository"}}]
docker = policy["transports"]["docker"]
if repo in docker and docker[repo] != expected:
    raise SystemExit("Existing policy conflicts with expected trust; stop.")
docker[repo] = expected
mode = path.stat().st_mode & 0o777
fd, tmp = tempfile.mkstemp(dir=path.parent, prefix=".bluefin-minimal-policy.")
with os.fdopen(fd, "w") as f:
    json.dump(policy, f, indent=4)
    f.write("\n")
os.chmod(tmp, mode)
os.replace(tmp, path)
