# Assessment Evidence Checklist

Replace each placeholder with a link, screenshot, run ID, checksum, or measured timestamp from the actual lab. Do not put credentials, SSH private keys, tokens, or passwords in evidence.

| Requirement | Evidence to add |
| --- | --- |
| Local v1 baseline | Run link, 6 workshops / 40 seats / release 1.0.0, health/version HTTP checks |
| Terraform | CI validate, reviewed plan, trainer approval, apply run, VM name/IP, repeat-run result |
| Protected CI/CD | PR check pass, reviewed merge, main deployment run, artifact ID, SHA-256 |
| v2 acceptance | Screenshot of Available seats only off/on, W105 excluded, filter combination, visible result count, release/build |
| Live verification | Run ID/URL, commit, version/build, HTTP 200 for `/`, `/health.json`, `/version.json`, CSS and JavaScript assets |
| Monitoring | Grafana baseline and post-v2 screenshots with timestamps, v1/v2 annotations, Azure Monitor VM CPU and Activity Log |
| Controlled CI failure | Isolated branch/run link showing failing test, no deployment, then repaired passing run |
| Service failure and recovery | Approved Nginx stop/start timestamps, probe alert firing/resolution, exact-artifact rollback and v2 redeploy runs |
| Recovery measures | Observed RTO and explanation; do not describe it as an SLA |
| Team contribution | Names/roles and each member's implementation or review contribution |