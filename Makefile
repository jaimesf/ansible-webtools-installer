.PHONY: collections lint syntax test check

PLAYBOOKS := install_all install_cloud install_devtools update backup

collections:
	ansible-galaxy collection install -r requirements.yml

lint:
	yamllint .
	ansible-lint

syntax:
	@for p in $(PLAYBOOKS); do ansible-playbook -i hosts.cfg --syntax-check $$p.yml || exit 1; done

# Renders every role in a Debian container (needs Docker) and verifies the files
test:
	molecule test

check: lint syntax test
