# Phase 0 — Project Setup

## 🎯 Foundation

### What

Initialize the repository structure, create all phase directories, and establish the project skeleton that every subsequent phase will build upon.

### Why

Every production project starts with a well-organized foundation. A clear folder structure prevents confusion, enforces separation of concerns, and makes the project maintainable as it grows to 25+ phases.

---

# Prerequisites

* Git installed and configured
* Basic understanding of directory structures
* A GitHub account (for later phases)

---

# Concept Overview

Think of this phase as laying the foundation of a house. Before you build walls, you need a blueprint and a clean construction site.

In software, this means:

* A root `README.md` that explains the project
* A folder for each phase so work is isolated
* Empty directories preserved with `.gitkeep` so Git tracks them
* A `Makefile` for common commands
* A `.gitignore` to prevent accidental commits of secrets or build artifacts

## Project Structure

```text
phases/
├── phase-00-project-setup/      ← We are here
├── phase-01-app-understanding/  ← Next: understand the application
├── phase-02-dockerfiles/        ← Then: build containers
└── ...                          ← Each phase builds on the previous one
```

---

# Basic Commands

## Create directories

```bash
mkdir -p path/to/directory
```

## Create an empty file

```bash
touch filename
```

## Initialize a Git repository

```bash
git init
```

## Stage all files

```bash
git add .
```

## Create the first commit

```bash
git commit -m "feat: initialize project structure"
```

## Add GitHub remote

```bash
git remote add origin https://github.com/aayushrai/Production-Platform-Engineering.git
```

## Push to GitHub

```bash
git push -u origin main
```

---

# Implementation Approach

1. Run the `create-structure.sh` script to generate the complete project directory structure.
2. Verify the generated structure using `tree -L 4`.
3. Initialize the Git repository.
4. Create the root-level files:

   * `README.md`
   * `PHASES.md`
   * `.gitignore`
   * `Makefile`
5. Commit the initial project skeleton.
6. Push the repository to GitHub.

---

# Tools Used

| Tool    | Purpose                       |
| ------- | ----------------------------- |
| `mkdir` | Create directories            |
| `touch` | Create empty files            |
| `git`   | Version control               |
| `tree`  | Visualize directory structure |

---

# Verification

## Verify project structure

```bash
tree -L 4
```

## Check Git status

```bash
git status
```

## Verify `.gitkeep` files

```bash
find phases -name ".gitkeep" | wc -l
```

**Expected Output**

```text
20+
```

---

# Common Errors & Fixes

| Error                       | Cause                                      | Solution                                                                     |
| --------------------------- | ------------------------------------------ | ---------------------------------------------------------------------------- |
| `tree: command not found`   | `tree` package is not installed            | Install using `brew install tree` (macOS) or `sudo apt install tree` (Linux) |
| `git: not a git repository` | Repository not initialized                 | Run `git init` in the project root                                           |
| `.gitkeep` files missing    | Structure script failed or wasn't executed | Re-run `create-structure.sh`                                                 |

---

# Interview Questions

## Q1. Why use `.gitkeep` instead of simply committing empty directories?

Git does not track empty directories. A `.gitkeep` file (the filename itself is only a convention) provides Git with a file to track, ensuring that the directory structure is preserved when other developers clone the repository.

---

## Q2. Why organize the project by phases instead of by resource type?

Phase-based organization transforms the project into a structured learning journey.

Each phase contains:

* Its own README
* Source code
* Configuration
* Documentation
* Deliverables

This makes it easy for new contributors to progress sequentially from Phase 0 onward.

Resource-type organization (for example, placing all Dockerfiles together) is typically more suitable for mature production repositories where the architecture is already well established.

---

## Q3. What should be included in `.gitignore` on day one?

At a minimum:

* Operating system files

  * `.DS_Store`
  * `Thumbs.db`
* Editor configuration

  * `.vscode/`
  * `.idea/`
* Secrets

  * `.env`
  * `*.pem`
  * `*.key`
* Build artifacts

  * `node_modules/`
  * `target/`
  * `dist/`
* Kubernetes configuration

  * `kubeconfig`

> **Best Practice:** Never commit credentials, secrets, certificates, or environment-specific configuration files to version control.
