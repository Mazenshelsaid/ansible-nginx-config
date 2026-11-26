# ansible-nginx-config

Ansible role that installs nginx, manages its configuration and a static page,
and keeps the service enabled and running. The playbook is idempotent, and the
demo shows it restoring a host after a manual change.

The targets are two disposable containers (`web1`, `web2`) that run systemd and
sshd, so Ansible manages them over SSH like normal servers. The controller is
the machine you run the scripts on.

## Run

    bash setup.sh

Needs Docker, python3 with the venv module, ssh, and curl. The script installs
Ansible into `.venv`, starts the two hosts, and runs `scripts/demo.sh`, which:

1. runs the playbook (first run, changes expected)
2. runs it again and fails if anything changed
3. serves a page from each host
4. changes web1 by hand (config, page, service stopped)
5. detects the drift with `--check --diff`
6. runs the playbook to restore web1
7. runs it once more to confirm a clean state

Output of every run is saved in `docs/`, with the home directory replaced by `~`.
`docs/summary.txt` has the recap line of each run.

Remove the lab hosts when you are done:

    bash scripts/lab-down.sh

## Layout

    ansible.cfg                       inventory path, ssh options
    inventory/hosts.yml               web1 and web2
    inventory/host_vars/web2.yml      the one host-specific variable
    site.yml                          playbook, applies the webserver role
    roles/webserver/                  tasks, handlers, templates, defaults
    lab/Dockerfile                    target image (systemd and sshd)
    scripts/                          lab-up, lab-down, drift, demo
    docs/                             run output and the idempotency notes

## Variables

Defaults are in `roles/webserver/defaults/main.yml`: `nginx_listen_port`,
`site_root`, `site_title`, `site_message`. Only `site_message` is overridden
per host, in `inventory/host_vars/web2.yml`.

## Credentials

Nothing secret is in the repo. `scripts/lab-up.sh` generates an SSH key pair in
`.lab/`, which is git-ignored, and installs the public key on the lab hosts.
Password login is disabled on them. The inventory only refers to the key path.
For real secrets, use `ansible-vault` or an external secret store, and keep the
vault password out of Git.

## Notes

The lab containers run with `--privileged` so systemd works inside them. Use
this only on a disposable machine. The idempotency and drift explanation is in
`docs/idempotency.md`.
