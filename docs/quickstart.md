# Quick start

```bash
sudo git clone https://github.com/servercrate/restic-toolkit /opt/restic-toolkit
cd /opt/restic-toolkit
sudo cp templates/env.example .env
sudo chmod 600 .env
sudo "${EDITOR:-nano}" .env
```

Save the file, then continue:

```bash
# Create a 256-bit passphrase
openssl rand -base64 48 | sudo tee /etc/restic.pw > /dev/null
sudo chmod 600 /etc/restic.pw

# Initialize the repo (one-time)
sudo ./scripts/sc-init.sh

# First backup
sudo ./scripts/sc-backup.sh

# Install the systemd timer so it runs nightly
sudo cp systemd/restic-backup@.service /etc/systemd/system/
sudo cp systemd/restic-backup@.timer   /etc/systemd/system/
sudo systemctl daemon-reload
sudo systemctl enable --now restic-backup@nightly.timer
```
