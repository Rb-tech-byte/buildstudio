# CI/CD Setup (GitHub Actions — Zero Server Build)

Every push to `main` builds the Vite + React frontend **on GitHub Actions** and deploys only the compiled frontend + runtime PHP backend to `/home/studiobuilder.ak23studiokits.com/public_html`.

No `node_modules`, `.git`, `src/`, docs, or SQL files are ever placed on the server.

## Required GitHub Repository Secrets

Go to **GitHub Repo → Settings → Secrets and variables → Actions → New repository secret** and add:

| Secret Name | Value |
|---|---|
| `SERVER_HOST` | `37.60.224.71` |
| `SERVER_USER` | `root` |
| `SERVER_PATH` | `/home/studiobuilder.ak23studiokits.com/public_html` |
| `SERVER_SSH_KEY` | Contents of your private deploy key (`~/.ssh/id_ed25519_ak23`) |
| `SERVER_PORT` | `22` (optional; defaults to `22`) |

## What Is Preserved on the Server

- `backend/config.local.php` (production database credentials — never overwritten)
- `backend/uploads/` (user-uploaded logos & media — never deleted or overwritten)
- `.well-known/` (SSL verification)

## Manual Deploy from Local Machine

If you want to deploy directly from Windows without pushing to GitHub:

```powershell
.\scripts\deploy.ps1
```

Or from Git Bash / macOS / Linux:

```bash
./scripts/deploy.sh
```

