# Run Sesori on a headless Linux server

This guide prepares a new server. The steps for the Bridge itself, with the systemd service, are on
[docs.sesori.com](https://docs.sesori.com/setup/set-up-the-bridge) under "On a Linux server". For Antigravity, see
also the [Antigravity guide](ANTIGRAVITY.md).

## 1. Create your own user

Debian or Ubuntu works well. Don't run Sesori as root: its agents could then change everything on the machine. As root,
create a normal user that may use `sudo`, then log in as that user for everything below:

```bash
apt update && apt upgrade -y
apt install -y git curl sudo
adduser YOUR_USER
usermod -aG sudo YOUR_USER
```

## 2. Add swap on a small server

With 512 MB of memory, swap prevents crashes:

```bash
sudo fallocate -l 2G /swapfile
sudo chmod 600 /swapfile
sudo mkswap /swapfile
sudo swapon /swapfile
echo '/swapfile none swap sw 0 0' | sudo tee -a /etc/fstab
```

## 3. Install the Bridge and keep it running

As your user and without `sudo`, install the Bridge and sign in once:

```bash
curl -fsSL https://sesori.com/install | bash
sesori-bridge
```

Stop it with `Ctrl+C`, then create the
[systemd service](https://docs.sesori.com/setup/set-up-the-bridge). Its `User=` line names your user, and `ExecStart=`
the path in your home folder. Only creating and starting the service needs `sudo`. You don't need a service for
OpenCode: the Bridge starts it.

## Update

The Bridge installs an update when it starts. The service keeps the running version until you choose **Restart to
update** in the app or restart it yourself:

```bash
sudo systemctl restart sesori-bridge
```

## Look at the logs

```bash
systemctl status sesori-bridge --no-pager
journalctl -u sesori-bridge -n 100
```

Technical details are in `~/.local/share/sesori/logs/bridge.log`. If the system ends processes because memory runs out,
`sudo dmesg -T | grep -i oom` shows it.

## If your service runs as root

An earlier version of this guide used `User=root`. Such a service keeps working. Its sign-ins, files and AI sessions
belong to root, so to go on with one of its sessions in a terminal, use the root account there too. Under another
account the list of sessions looks empty, but nothing is lost.
