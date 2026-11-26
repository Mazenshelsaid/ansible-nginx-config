# Idempotency and configuration drift

## Idempotency

A playbook is idempotent when running it again leaves the host in the same
state and changes nothing. Ansible modules describe a desired state instead of
running a command: `apt` with `state: present` installs nginx only if it is
missing, `template` rewrites a file only if the rendered content differs, and
`service` with `state: started` starts nginx only if it is stopped. Each task
checks the current state first, and reports `ok` if it already matches or
`changed` if it had to act.

The second run of this playbook (`docs/run-2-idempotent.txt`) reports
`changed=0` for both hosts. That is the proof. The nginx reload handler also
stays quiet, because it only fires when the configuration file changes.

This only holds if tasks are written with modules. A `command` or `shell` task
would report `changed` every time, which is why none are used here.

## Configuration drift

Drift is when a host's real state moves away from what the code declares, for
example someone edits a config file by hand, or a service gets stopped.
Ansible does not watch hosts continuously. It notices drift the next time the
playbook runs, and corrects it because it compares the actual state with the
declared one.

The demo changes web1 by hand: it edits `worker_connections` in
`nginx.conf`, overwrites the index page, and stops nginx (`scripts/drift.sh`).

- `docs/run-3-check-mode.txt` runs with `--check --diff`. It shows what would be
  changed without touching the host, which is a safe way to detect drift.
- `docs/run-4-drift-fixed.txt` runs normally. web1 shows `changed` for the
  config, the page and the service, while web2 shows `changed=0`, since it never
  drifted.
- `docs/run-5-clean.txt` shows both hosts back to `changed=0`.

`docs/drift-demo.txt` has the host state before the manual change, after it, and
after the playbook restored it.

## Host-specific variable

Both hosts use the same role. `inventory/host_vars/web2.yml` sets
`site_message` for web2 only. web1 uses the default from the role. The two pages
in `docs/pages.txt` show the difference.
