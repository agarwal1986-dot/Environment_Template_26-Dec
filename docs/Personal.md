# Personal Setup Notes
## Agentic mStock Trading Platform - Personal Installation Checklist

> **Note:** This is a personal reference document with setup notes and commands. Converted from `Perosnal.txt` to markdown format.

---

## 1. Install Git

**Configuration options:**
- a. Choose add to path
- b. Use bundled OpenSSH
- c. Checkout as-is, commit unix style
- d. Enable Credential manager

**Verify:**
```bash
git --version
```

---

## 2. Install GitHub Desktop

Install GitHub Desktop and create a repo.

---

## 3. Install Python 3.11

**Configuration:**
- Add Python to path
- Install for all users

**Verify and setup:**
```bash
python --version
python -m pip install --upgrade pip
python -m pip install pipx
python -m pipx --version
python -m pipx ensurepath
python -m pipx install poetry
```

**Optional tools:**
```bash
python -m pipx install pip-tools
python -m pipx install tox
python -m pipx install black
python -m pipx install flake8
python -m pipx install mypy
python -m pipx install httpie
python -m pipx install cookiecutter
```

---

## 4. Install VS Code

**Install extensions:**
- Python
- C/C++
- CMake Tools
- GitHub Copilot
- Docker
- YAML

**Login with GitHub Copilot**

---

## 5. Install Docker Desktop (AMD version)

**During Install:**
- Enable WSL 2 backend
- Allow required Hyper-V Components (on Windows you can skip)
- Install Windows wrapper for Linux which will install Ubuntu
- Restart PC

**Post-install setup:**
```bash
wsl --set-default-version 2
wsl --list --verbose  # You should see your Linux distro with Version = 2
docker info
docker compose version
```

---

## 6. Download and Install Qt for Open Source

**Source:** https://www.qt.io/download-open-source

**Using Qt6 under LGPL v3** - allowed for desktop

**Check the exact path and version and update below if needed:**

**PowerShell commands:**
```powershell
$env:QTDIR = "C:\Qt\6.10.1\mingw_64"
echo $env:QTDIR
$env:Path += ";C:\Qt\6.10.1\mingw_64"
echo $env:Path
$env:Path += ";C:\Qt\6.10.1\mingw_64\bin"
qmake --version
```

---

## 7. Install CMake

Install latest CMake from its official site.

---

## 8. Install Ninja

```bash
python -m pip install ninja
```

**Verify (in PowerShell):**
```powershell
cmake --version
ninja --version
```

**Add to environment variables:**
```
C:\Users\agarw\AppData\Local\Programs\Python\Python311\Scripts
```

---

## 9. Initialize Git Repository

Go to VS Code and:
```bash
git init
```

---

## 10. Create Virtual Environment

```bash
python -m venv .venv
```

---

## 11. Rebuild Docker

```powershell
.\scripts\export_requirements_for_docker.ps1
docker compose down
docker version
docker compose -f docker/docker-compose.yml --env-file .env build
docker compose -f docker/docker-compose.yml --env-file .env up -d
```

---

**End of Personal Setup Notes**

