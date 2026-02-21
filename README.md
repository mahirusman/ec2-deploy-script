# Generic Node.js Deploy Script (SSH + PM2)

This repository contains a **generic deployment script** to deploy a Node.js application to a remote Linux server (e.g., AWS EC2) using **SSH**, then **build** the app and **reload** it via **PM2**.

It supports two environments:

- `develop`
- `staging`

---

## Why this script exists (the problem it solves)

Deploying manually usually looks like this:

1. SSH into the server
2. Go to the project folder
3. Pull the latest code
4. Install dependencies (sometimes)
5. Build the project
6. Restart / reload the app (PM2)
7. Repeat the same steps every time

That process is **slow, repetitive, and easy to mess up** (forgetting a step, running the wrong command, deploying the wrong branch/folder, etc.).

This script solves that by turning the full deployment into **one command** you run from your machine.

It’s basically a **lightweight / cheaper alternative to a full CI/CD pipeline** when you don’t want to set up GitHub Actions, Jenkins, GitLab CI, etc., but still want a consistent deployment flow.

---

## What this script does

When you run:

```bash
./deploy.sh develop
# or
./deploy.sh staging
```
