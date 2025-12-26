# Comprehensive Git Guide
## Agentic mStock Trading Platform - Complete Git Reference Manual

<!-- ============================================================================
PURPOSE:
  This document provides a comprehensive reference guide for Git commands
  and workflows used in the Agentic mStock Trading Platform project.
  It covers everything from basic operations to advanced Git techniques.

WHO IS THIS FOR:
  - Developers new to Git who need a complete reference
  - Experienced developers who want a quick command reference
  - Team members who need to understand Git workflows for this project

WHAT IT COVERS:
  1. Git Basics: Installation, configuration, repository initialization
  2. Git Status: Checking repository state and changes
  3. Staging Files: Adding files to the staging area
  4. Committing Changes: Creating commits with proper messages
  5. Branching: Creating, switching, and managing branches
  6. Checking Out: Switching between branches and commits
  7. Viewing Changes: Inspecting diffs and commit history
  8. Merging: Combining branches and resolving conflicts
  9. Remote Operations: Working with remote repositories
  10. Advanced Topics: Rebasing, stashing, tagging, and more

HOW TO USE:
  - Use as a reference when you need to look up a specific Git command
  - Follow along with examples to learn Git workflows
  - Share with team members who need Git guidance

BEST PRACTICES:
  - Always check status before committing
  - Write clear, descriptive commit messages
  - Use branches for feature development
  - Regularly sync with remote repository
============================================================================ -->

---

## Table of Contents

1. [Quick Daily Workflow Checklist](#0-quick-daily-workflow-checklist) ⭐ **START HERE**
2. [Git Basics](#1-git-basics)
3. [Git Status](#2-git-status)
4. [Staging Files (git add)](#3-staging-files-git-add)
5. [Committing Changes](#4-committing-changes)
6. [Branching](#5-branching)
7. [Checking Out](#6-checking-out)
8. [Viewing Changes](#7-viewing-changes)
9. [Remote Repositories](#8-remote-repositories)
10. [Pushing Changes](#9-pushing-changes)
11. [Pulling Changes](#10-pulling-changes)
12. [Merging](#11-merging)
13. [Resetting Changes](#12-resetting-changes)
14. [Reverting Changes](#13-reverting-changes)
15. [Stashing Changes](#14-stashing-changes)
16. [Tagging](#15-tagging)
17. [File Operations Workflow](#16-file-operations-workflow)
18. [Undoing Changes](#17-undoing-changes)
19. [Workflows](#18-workflows)
20. [Quick Reference](#19-quick-reference)

---

## 0. Quick Daily Workflow Checklist ⭐

**Use this checklist for your daily Git operations. Follow these steps in order.**

### Step 1: Check Git Version & Status

```bash
# Check Git version (verify Git is installed)
git --version

# Check current repository status
git status
```

**What to look for:**
- Are there modified files?
- Are there untracked files?
- What branch are you on?

---

### Step 2: Check Branches & Current Branch

```bash
# List all branches (local and remote)
git branch -a

# Show only local branches
git branch

# Show only remote branches
git branch -r

# Check current branch (shows with asterisk *)
git branch

# Or use this to see current branch name
git rev-parse --abbrev-ref HEAD
```

**What to look for:**
- Which branch are you currently on? (marked with `*`)
- Are there other branches you should be aware of?

---

### Step 3: Change Branch if Needed

```bash
# Switch to a different branch
git switch <branch-name>

# Or (older syntax)
git checkout <branch-name>

# Create and switch to new branch
git switch -c <new-branch-name>

# Or
git checkout -b <new-branch-name>
```

**Example:**
```bash
git switch main
git switch develop
git switch -c feature/new-feature
```

---

### Step 4: Check Last Commit

```bash
# View last commit details
git log -1

# View last commit (one line)
git log -1 --oneline

# View last commit with file changes
git log -1 --stat

# View last commit message only
git log -1 --pretty=format:"%s"
```

**What to look for:**
- What was the last change?
- Is the commit message clear?
- Are you building on the right commit?

---

### Step 5: Stage Changes (git add) ⚠️ IMPORTANT

#### ✅ **RECOMMENDED: `git add -A --renormalize` (Best Practice)**

**This command does both: stages all changes AND normalizes line endings in one step!**

```bash
# Stage ALL changes + normalize line endings (RECOMMENDED)
git add -A --renormalize

# Same command, long form (identical to -A)
git add --all --renormalize
```

**Note:** `-A` and `--all` are **identical** - `-A` is just the short form of `--all`. Use whichever you prefer.

**Why this is recommended:**
- Captures **all changes** in the entire repository
- Includes new files, modified files, and deleted files
- **Automatically normalizes line endings** (prevents CRLF/LF warnings)
- Works from any directory in the repo
- Ensures **everything is in sync** with consistent line endings

**When to use `--renormalize`:**
- After configuring `core.autocrlf` for the first time
- When you see "CRLF will be replaced by LF" warnings
- When working with files from different operating systems
- **Recommended to use always** to prevent line ending issues

#### Alternative: `git add -A` (Without Normalization)

```bash
# Stage ALL changes without normalizing line endings
git add -A

# Same command, long form (identical to -A)
git add --all
```

**Difference between `-A` and `--all`:**
- **No difference!** They are identical commands
- `-A` is the short form (shorthand)
- `--all` is the long form (explicit)
- Use whichever you prefer - both do exactly the same thing

**Use this when:**
- You're sure line endings are already consistent
- You don't want to trigger renormalization
- Working on a project with strict line ending requirements

#### ⚠️ Alternative: `git add .` (Current Directory Only)

```bash
# Stage changes in current directory and subdirectories
git add .
```

**When to use:**
- Only when you want to stage changes in current directory
- **Warning:** May miss changes in other directories if you're not at repo root

#### ❌ Not Recommended: `git add *`

```bash
# This may miss hidden files and files starting with dot
git add *
```

**Why avoid:**
- Doesn't include hidden files (like `.env`, `.gitignore`)
- May miss files starting with `.`

#### 📋 Summary Table

| Command | Scope | Includes Deleted | Includes Hidden Files | Recommendation |
|---------|-------|------------------|----------------------|----------------|
| `git add -A` | Entire repo | ✅ Yes | ✅ Yes | ⭐ **BEST** |
| `git add --all` | Entire repo | ✅ Yes | ✅ Yes | ⭐ **BEST** (same as -A) |
| `git add .` | Current dir | ✅ Yes | ✅ Yes | ⚠️ Use with caution |
| `git add *` | Current dir | ❌ No | ❌ No | ❌ Avoid |

**Note:** `git add -A` and `git add --all` are **identical** - `-A` is just shorthand for `--all`.

**✅ Final Recommendation: Always use `git add -A --renormalize` (or `git add --all --renormalize`) from project root to ensure everything is in sync with normalized line endings.**

---

#### Remove Files from Staging (Unstage)

**If you accidentally staged files you don't want to commit:**

```bash
# Unstage a specific file (remove from staging, keep changes in working directory)
git restore --staged <file-name>

# Or (older syntax, still works)
git reset HEAD <file-name>
```

**Examples:**
```bash
# Unstage a single file
git restore --staged docs/git_guide.md

# Unstage multiple files
git restore --staged file1.txt file2.txt

# Unstage all files (remove everything from staging)
git restore --staged .

# Or
git reset HEAD .
```

**What happens:**
- File is **removed from staging area** (won't be committed)
- **Changes are kept** in your working directory (not lost)
- File returns to "modified" or "untracked" status
- You can review with `git status` before committing

**Verify unstaging worked:**
```bash
# Check status - file should show as "modified" or "untracked" (not staged)
git status

# See what's still staged
git diff --staged
```

**Common scenarios:**
- Accidentally staged sensitive files (`.env`, passwords)
- Staged files that aren't ready yet
- Want to commit files separately
- Need to review changes before committing

**Example workflow:**
```bash
# 1. Stage everything
git add -A --renormalize

# 2. Check what's staged
git status

# 3. Oops! Don't want to commit .env file
git restore --staged .env

# 4. Verify .env is no longer staged
git status

# 5. Now commit only the files you want
git commit -m "Update documentation"
```

---

### Step 6: Verify Staged Changes

```bash
# Check what's staged (will be committed)
git status

# See detailed diff of staged changes
git diff --staged

# Or shorter (same command)
git diff --cached
```

**How to exit the diff view:**
- Press **`q`** (quit) - This exits the pager and returns to command prompt
- Press **`Q`** (also works)
- **Note:** `git diff` uses a pager (like `less`) that shows output page by page
- Use arrow keys or spacebar to scroll, then press `q` to exit

**Alternative: View diff without pager (all at once):**
```bash
# View diff and exit immediately (no pager)
git --no-pager diff --staged

# Or disable pager for this session
git config --global core.pager ""
```

**What to verify:**
- Are all intended files staged?
- Are there any files you don't want to commit?
- Review the changes before committing

---

### Step 7: Commit with Proper Message

```bash
# Commit with message (RECOMMENDED)
git commit -m "Your commit message here"

# Commit with multi-line message
git commit -m "Short summary" -m "Detailed description of changes"
```

**Commit Message Best Practices:**
- Use present tense: "Add feature" not "Added feature"
- Be descriptive but concise
- First line should be summary (50-72 chars)
- Add details in body if needed

**Good Examples:**
```bash
git commit -m "Add ML model training script with GPU support"

git commit -m "Fix cleanup script to exclude pipx environments" -m "Updated both list_all_envs.ps1 and cleanup_venvs.ps1 to skip pipx directories to prevent accidental deletion of system tool environments."

git commit -m "Update documentation with quick reference guide"
```

**Bad Examples:**
```bash
git commit -m "fix"                    # Too vague
git commit -m "changes"                # Not descriptive
git commit -m "Fixed bug"              # Past tense, no details
```

---

### Step 8: Push to Remote Repository

```bash
# Push current branch to remote (first time)
git push -u origin <branch-name>

# Push current branch (after first push)
git push

# Push all branches
git push --all

# Push with verbose output (see what's happening)
git push -v
```

**Example:**
```bash
# First push of new branch
git push -u origin feature/new-feature

# Subsequent pushes
git push
```

#### Understanding "Compare and Pull Request" Message on GitHub

**After pushing, you may see a message on GitHub like:**
```
"Compare & pull request" button or link
```

**What this means:**
- You pushed to a branch that's **not the default branch** (usually `main` or `master`)
- GitHub detected a new branch and suggests creating a Pull Request (PR)
- This is **normal behavior** - GitHub is helping you create a PR to merge your changes

**What to do:**

**Option 1: Create a Pull Request (Recommended for feature branches)**
1. Click the "Compare & pull request" button on GitHub
2. Fill in PR title and description
3. Review changes
4. Click "Create pull request"
5. After review/approval, merge the PR

**Option 2: Merge directly to main (if you have permissions)**
```bash
# Switch to main branch
git checkout main

# Pull latest changes
git pull origin main

# Merge your feature branch
git merge <your-branch-name>

# Push to main
git push origin main
```

**Check if branches are aligned after merge:**

**Option 2: Compare commit counts (Quick check)**
```bash
# See how many commits ahead/behind
git rev-list --left-right --count main...Env_Elevation_Schema_01
```
- Output: `X Y` where X = commits in main not in your branch, Y = commits in your branch not in main
- If both numbers are 0, branches are perfectly aligned

**Option 4: Quick status check**
```bash
# See branch status with tracking info
git branch -vv
```
- Shows all branches with their tracking info and if they're ahead/behind
- Helps identify which branches need syncing

**Option 3: Ignore it (if you don't want to create PR)**
- The message is just a suggestion
- Your code is already pushed and available
- You can create a PR later if needed

**When you see this message:**
- ✅ **Normal** - You pushed to a feature/development branch
- ✅ **Expected** - GitHub is suggesting best practice (use PRs)
- ⚠️ **If you wanted to push to main directly:**
  ```bash
  # Check which branch you're on
  git branch

  # If you're on a feature branch but want to push to main:
  git checkout main
  git merge <your-branch>
  git push origin main
  ```

---

### Step 9: Verification - Check Everything is Pushed

```bash
# Check if local and remote are in sync
git status

# Compare local and remote branches
git log origin/<branch-name>..HEAD

# If empty, you're in sync!

# View remote branches
git branch -r

# Check last commit on remote
git log origin/<branch-name> -1
```

**What to verify:**
- `git status` should show "Your branch is up to date with 'origin/<branch>'"
- No commits ahead of remote
- Your changes appear on GitHub/GitLab

**Quick Verification:**
```bash
# One-liner to check if you're ahead/behind
git status -sb
```

#### Check CI/CD Build Status

**After pushing, verify CI/CD pipeline is running:**

```bash
# Check current branch (CI may only run on specific branches)
git branch

# Check which branch you pushed to
git status
```

**Common CI/CD Issues:**

1. **CI only runs on specific branches:**
   - Check `.github/workflows/ci.yml` (or `.gitlab-ci.yml`) for branch triggers
   - CI may be configured to run only on `main`, `dev`, or `master` branches
   - If you pushed to a feature branch, CI might not trigger

2. **Check GitHub Actions (if using GitHub):**
   - Go to: `https://github.com/agarwal1986-dot/<repo>/actions`
   - Look for your latest push in the Actions tab
   - Check if workflow is running or failed

3. **Check GitLab CI (if using GitLab):**
   - Go to: `https://gitlab.com/agarwal1986-dot/<repo>/-/pipelines`
   - View pipeline status for your branch

4. **Verify workflow file exists:**
   ```bash
   # Check if CI workflow file exists
   ls .github/workflows/

   # Or for GitLab
   ls .gitlab-ci.yml
   ```

5. **Manual trigger (if workflow_dispatch is enabled):**
   - On GitHub: Go to Actions tab → Select workflow → "Run workflow"
   - On GitLab: Go to CI/CD → Pipelines → "Run pipeline"

**Troubleshooting:**
- If CI didn't run, check which branch you pushed to
- Ensure workflow file is in the correct location (`.github/workflows/` for GitHub)
- Check workflow syntax is correct (YAML format)
- Verify you have permissions to run CI/CD pipelines

#### Should CI Run on Every Push? (Best Practices)

**Current Configuration:**
- ✅ **CI runs on all branches** (configured in `.github/workflows/ci.yml`)
- This means CI will run on every push, including feature branches

**Is it needed on side branches?**

**✅ YES - Recommended:**
- **Catches issues early** - Find bugs before merging to main
- **Prevents broken code** - Ensures feature branches are always working
- **Saves time** - Fix issues during development, not during PR review
- **Better code quality** - Continuous feedback on your changes

**⚠️ Considerations:**
- **CI minutes usage** - Each run uses GitHub Actions minutes (free tier: 2000 min/month)
- **Build time** - CI can take 5-10 minutes per run
- **Cost** - If you exceed free tier, you may be charged

**Best Practice Recommendation:**
- ✅ **Run CI on all branches** (current setup) - Recommended for most projects
- ✅ **Run CI on PRs** - Essential for code review
- ⚠️ **Skip CI on draft PRs** - Can save minutes if you have many drafts

**How to verify CI is running:**
```bash
# After pushing, check GitHub Actions
# Go to: https://github.com/agarwal1986-dot/Agentic_MSTOCK_QT6/actions

# Or check via command line (if you have GitHub CLI)
gh run list
```

**If CI is not running:**
1. Check `.github/workflows/ci.yml` exists and has correct syntax
2. Verify branch name matches workflow triggers
3. Check GitHub Actions tab for any errors
4. Ensure workflow file is committed and pushed

---

### Step 10: Push to Another Repository (Additional Remote)

If you want to push to a second repository:

#### Add Additional Remote

```bash
# Add a second remote (e.g., backup or mirror)
git remote add <remote-name> <repository-url>

# Example: Add backup remote
git remote add backup https://github.com/agarwal1986-dot/backup-repo.git

# List all remotes
git remote -v
```

#### Push to Additional Remote

```bash
# Push to specific remote
git push <remote-name> <branch-name>

# Example: Push to backup remote
git push backup main

# Push to all remotes (custom script needed, or push individually)
git push origin main
git push backup main
```

#### Verify Push to Additional Remote

```bash
# Check remotes
git remote -v

# Fetch from additional remote to verify
git fetch <remote-name>

# Compare branches
git log <remote-name>/<branch-name> -1
```

**Example Workflow:**
```bash
# 1. Add second remote
git remote add backup https://github.com/agarwal1986-dot/backup-repo.git

# 2. Push to both remotes
git push origin main
git push backup main

# 3. Verify both
git fetch origin
git fetch backup
git log origin/main -1
git log backup/main -1
```

---

### Complete Daily Workflow Example

```bash
# 1. Check version and status
git --version
git status

# 2. Check branches
git branch
git branch -a

# 3. Switch branch if needed
git switch main

# 4. Check last commit
git log -1 --oneline

# 5. Stage all changes (RECOMMENDED)
git add -A

# 6. Verify staged changes
git status
git diff --staged

# 7. Commit with message
git commit -m "Add quick reference guide for daily Git workflow"

# 8. Push to remote
git push

# 9. Verify push
git status
git log origin/main -1

# 10. If pushing to additional remote
git push backup main
git fetch backup
git log backup/main -1
```

---

### Quick Verification Checklist ✅

After completing your workflow, verify:

- [ ] `git status` shows "working tree clean" or only intended changes
- [ ] `git status` shows "Your branch is up to date with 'origin/<branch>'"
- [ ] `git log -1` shows your commit
- [ ] `git log origin/<branch> -1` matches your local commit
- [ ] Changes appear on GitHub/GitLab web interface
- [ ] If using multiple remotes, verify all are updated

---

### Troubleshooting

**If `git status` shows "Your branch is ahead of 'origin/<branch>'":**
```bash
# You haven't pushed yet - push now
git push
```

**If `git status` shows "Your branch is behind 'origin/<branch>'":**
```bash
# Pull latest changes first
git pull
# Then push your changes
git push
```

**If you see merge conflicts:**
```bash
# Resolve conflicts, then:
git add -A
git commit -m "Resolve merge conflicts"
git push
```

---

## 1. Git Basics

### 1.1. Installation & Configuration

Check Git version:
```bash
    git --version
```

Configure user name (global):
```bash
    git config --global user.name "Your Name"
```

Configure user email (global):
```bash
    git config --global user.email "your.email@example.com"
```

#### Configure Line Endings (Important for Windows) ⚠️

**Problem:** You may see warnings like:
```
warning: in the working copy of 'file.txt', CRLF will be replaced by LF the next time Git touches it
```

**Solution:** Configure Git to handle line endings automatically:

```bash
# For Windows (RECOMMENDED)
git config --global core.autocrlf true

# For Linux/macOS
git config --global core.autocrlf input

# For cross-platform projects (Windows + Linux/macOS)
git config --global core.autocrlf true
```

**What this does:**
- `true` (Windows): Converts LF to CRLF on checkout, CRLF to LF on commit
- `input` (Linux/macOS): Converts CRLF to LF on commit, no conversion on checkout
- Prevents line ending warnings and ensures consistent line endings in repository

**Verify configuration:**
```bash
git config --global core.autocrlf
```

**If you still see warnings after configuring:**
```bash
# Normalize all line endings in repository (one-time fix)
git add --renormalize .

# Or reset and re-add
git rm --cached -r .
git reset --hard
git add -A
```

**Best Practice:** Set this once after Git installation to avoid line ending issues.

Configure user name (repository-specific):
```bash
    git config user.name "Prateek Agarwal"
```

Configure user email (repository-specific):
```bash
    git config user.email "agarwal1986@gmail.com"
```

View all configuration:
```bash
    git config --list
```

View specific configuration:
```bash
    git config user.name
    git config user.email
```

### 1.2. Repository Initialization

Initialize new repository:
```bash
    git init
```

Initialize with default branch name (main):
```bash
    git init -b main
```

### 1.3. Checking Git Status

Check repository status:
```bash
    git status
```

Check status (short format):
```bash
    git status -s
    git status --short
```

---

## 2. Git Status

### 2.1. Basic Status Check

Show working tree status:
```bash
    git status
```

Show status with more details:
```bash
    git status --long
```

### 2.2. Short Status Format

Short format (one line per file):
```bash
    git status -s
    git status --short
```

**Status codes:**
- `??` - Untracked file
- `A` - Added (staged)
- `M` - Modified
- `D` - Deleted
- `R` - Renamed
- `C` - Copied

### 2.3. Branch Information

Show current branch:
```bash
    git branch --show-current
```

Show all branches:
```bash
    git branch
```

Show remote branches:
```bash
    git branch -r
```

Show all branches (local and remote):
```bash
    git branch -a
```

---

## 3. Staging Files (git add)

### 3.1. Add Specific Files

Add single file:
```bash
    git add filename.txt
```

Add multiple files:
```bash
    git add file1.txt file2.txt file3.txt
```

Add files matching pattern:
```bash
    git add *.txt
    git add src/*.py
```

### 3.2. Add All Changes (git add -A) ⭐ RECOMMENDED

Add ALL changes (new, modified, deleted):
```bash
    git add -A
    git add --all
```

This is the MOST COMPREHENSIVE option:
- ✅ Adds new files
- ✅ Stages modified files
- ✅ Stages deleted files
- ✅ Works from any directory in the repository
- ✅ Handles file moves/renames

**Comparison:**
- `git add .` - Only adds files in current directory and subdirectories
- `git add -u` - Only stages modified/deleted files (not new files)
- `git add -A` - Stages EVERYTHING (new, modified, deleted) from entire repo

### 3.3. Add Current Directory

Add all files in current directory:
```bash
    git add .
```

Add all files in specific directory:
```bash
    git add src/
```

### 3.4. Add Modified Files Only

Stage only modified and deleted files (not new files):
```bash
    git add -u
    git add --update
```

### 3.5. Interactive Staging

Interactive staging (choose what to stage):
```bash
    git add -i
    git add --interactive
```

Patch mode (stage parts of files):
```bash
    git add -p
    git add --patch
```

---

## 4. Committing Changes

### 4.1. Basic Commit

Commit staged changes:
```bash
    git commit
```

This opens your default editor to write commit message.

### 4.2. Commit with Message

Commit with inline message:
```bash
    git commit -m "Your commit message"
```

Commit with multi-line message:
```bash
    git commit -m "First line" -m "Second line" -m "Third line"
```

### 4.3. Commit All Changes (Skip Staging)

Commit all tracked files (skip staging area):
```bash
    git commit -a
    git commit --all
```

Commit all with message:
```bash
    git commit -am "Commit message"
```

**Note:** This only commits modified/deleted files, NOT new untracked files.

### 4.4. Amend Last Commit

Amend last commit (change message or add files):
```bash
    git commit --amend
```

Amend with new message:
```bash
    git commit --amend -m "New message"
```

Amend and add more files:
```bash
    git add forgotten_file.txt
    git commit --amend --no-edit
```

### 4.5. Commit Best Practices

**Good commit messages:**
```bash
    git commit -m "Add user authentication feature"
    git commit -m "Fix bug in order processing"
    git commit -m "Update API documentation"
```

**Bad commit messages (avoid):**
```bash
    git commit -m "fix"
    git commit -m "update"
    git commit -m "changes"
```

---

## 5. Branching

### 5.1. List Branches

List local branches:
```bash
    git branch
```

List all branches (local and remote):
```bash
    git branch -a
```

List remote branches:
```bash
    git branch -r
```

Show current branch:
```bash
    git branch --show-current
```

### 5.2. Create Branch

Create new branch (doesn't switch):
```bash
    git branch branch-name
```

Create branch from specific commit:
```bash
    git branch branch-name commit-hash
```

Create branch from tag:
```bash
    git branch branch-name tag-name
```

### 5.3. Switch Branches

Switch to existing branch:
```bash
    git checkout branch-name
    git switch branch-name
```

### 5.4. Create and Switch

Create and switch in one command:
```bash
    git checkout -b new-branch
    git switch -c new-branch
```

Create branch from another branch:
```bash
    git checkout -b new-branch existing-branch
    git switch -c new-branch existing-branch
```

### 5.5. Delete Branches

Delete local branch (must be on different branch):
```bash
    git branch -d branch-name
```

Force delete local branch:
```bash
    git branch -D branch-name
```

Delete remote branch:
```bash
    git push origin --delete branch-name
    git push origin :branch-name
```

### 5.6. Rename Branch

Rename current branch:
```bash
    git branch -m new-name
```

Rename other branch:
```bash
    git branch -m old-name new-name
```

---

## 6. Checking Out

### 6.1. Switch Branches (git checkout)

Switch to branch:
```bash
    git checkout branch-name
```

Create and switch:
```bash
    git checkout -b new-branch
```

### 6.2. Switch Branches (git switch) - Modern

Switch to branch (recommended):
```bash
    git switch branch-name
```

Create and switch:
```bash
    git switch -c new-branch
```

Create from existing branch:
```bash
    git switch -c new-branch existing-branch
```

### 6.3. Create and Switch

Using checkout:
```bash
    git checkout -b feature-branch
```

Using switch (modern):
```bash
    git switch -c feature-branch
```

### 6.4. Checkout Files

Restore file from last commit:
```bash
    git checkout -- filename.txt
    git restore filename.txt
```

Restore file from specific commit:
```bash
    git checkout commit-hash -- filename.txt
```

Restore all files:
```bash
    git checkout -- .
```

### 6.5. Detached HEAD

Checkout specific commit (detached HEAD):
```bash
    git checkout commit-hash
```

Create branch from detached HEAD:
```bash
    git checkout -b new-branch
```

Return to branch:
```bash
    git checkout main
```

---

## 7. Viewing Changes

### 7.1. View Unstaged Changes

View changes in working directory:
```bash
    git diff
```

View changes for specific file:
```bash
    git diff filename.txt
```

View changes in specific directory:
```bash
    git diff src/
```

### 7.2. View Staged Changes

View staged changes:
```bash
    git diff --staged
    git diff --cached
```

View staged changes for specific file:
```bash
    git diff --staged filename.txt
```

### 7.3. View Commit History

View commit history:
```bash
    git log
```

One line per commit:
```bash
    git log --oneline
```

Graph view:
```bash
    git log --graph --oneline --all
```

Last N commits:
```bash
    git log -n 5
```

View with file changes:
```bash
    git log --stat
```

View with full diff:
```bash
    git log -p
```

### 7.4. View File History

View history of specific file:
```bash
    git log filename.txt
```

View history with changes:
```bash
    git log -p filename.txt
```

### 7.5. Compare Branches

Compare two branches:
```bash
    git diff branch1..branch2
```

Compare with current branch:
```bash
    git diff main
```

Show commits in branch1 not in branch2:
```bash
    git log branch1..branch2
```

---

## 8. Remote Repositories

### 8.1. View Remotes

List all remotes:
```bash
    git remote
```

List remotes with URLs:
```bash
    git remote -v
```

Show remote details:
```bash
    git remote show origin
```

### 8.2. Add Remote

Add remote repository:
```bash
    git remote add origin https://github.com/agarwal1986-dot/repo.git
```

Add remote with custom name:
```bash
    git remote add upstream https://github.com/original/repo.git
```

### 8.3. Remove Remote

Remove remote:
```bash
    git remote remove origin
    git remote rm origin
```

### 8.4. Change Remote URL

Change remote URL:
```bash
    git remote set-url origin https://github.com/agarwal1986-dot/new-repo.git
```

Update remote URL:
```bash
    git remote set-url origin git@github.com:agarwal1986-dot/repo.git
```

### 8.5. Fetch from Remote

Fetch from remote (doesn't merge):
```bash
    git fetch origin
```

Fetch all remotes:
```bash
    git fetch --all
```

Fetch specific branch:
```bash
    git fetch origin branch-name
```

---

## 9. Pushing Changes

### 9.1. Push to Remote

Push current branch:
```bash
    git push
```

Push to specific remote:
```bash
    git push origin
```

Push specific branch:
```bash
    git push origin branch-name
```

Set upstream and push:
```bash
    git push -u origin branch-name
    git push --set-upstream origin branch-name
```

### 9.2. Push New Branch

Push new branch to remote:
```bash
    git push -u origin new-branch
```

### 9.3. Push All Branches

Push all branches:
```bash
    git push --all origin
```

Push all tags:
```bash
    git push --tags
```

### 9.4. Force Push (Use with Caution)

Force push (overwrites remote):
```bash
    git push --force
    git push -f
```

Force push with lease (safer):
```bash
    git push --force-with-lease
```

---

## 10. Pulling Changes

### 10.1. Pull from Remote

Pull from remote (fetch + merge):
```bash
    git pull
```

Pull from specific remote:
```bash
    git pull origin
```

Pull specific branch:
```bash
    git pull origin branch-name
```

### 10.2. Fetch and Merge Separately

Fetch first:
```bash
    git fetch origin
```

Then merge:
```bash
    git merge origin/branch-name
```

### 10.3. Pull with Rebase

Pull with rebase (cleaner history):
```bash
    git pull --rebase
```

Configure pull to always rebase:
```bash
    git config pull.rebase true
```

---

## 11. Merging

### 11.1. Merge Branch

Merge branch into current branch:
```bash
    git merge branch-name
```

Merge with no-fast-forward (creates merge commit):
```bash
    git merge --no-ff branch-name
```

Merge with fast-forward only:
```bash
    git merge --ff-only branch-name
```

### 11.2. Merge Strategies

Squash merge (combines all commits into one):
```bash
    git merge --squash branch-name
```

### 11.3. Resolve Merge Conflicts

View conflicted files:
```bash
    git status
```

After resolving conflicts, stage files:
```bash
    git add resolved-file.txt
```

Complete merge:
```bash
    git commit
```

Abort merge:
```bash
    git merge --abort
```

---

## 12. Resetting Changes

### 12.1. Soft Reset

Reset to commit (keeps changes staged):
```bash
    git reset --soft commit-hash
```

Reset last commit (keeps changes staged):
```bash
    git reset --soft HEAD~1
```

### 12.2. Mixed Reset (Default)

Reset to commit (keeps changes unstaged):
```bash
    git reset commit-hash
    git reset --mixed commit-hash
```

Reset last commit:
```bash
    git reset HEAD~1
```

Unstage all files:
```bash
    git reset
    git reset HEAD
```

### 12.3. Hard Reset (Dangerous)

Reset to commit (discards all changes):
```bash
    git reset --hard commit-hash
```

Reset to last commit:
```bash
    git reset --hard HEAD
```

Reset to remote branch:
```bash
    git reset --hard origin/main
```

⚠️ **WARNING:** Hard reset permanently deletes uncommitted changes!

### 12.4. Reset Specific File

Unstage specific file:
```bash
    git reset HEAD filename.txt
    git restore --staged filename.txt
```

---

## 13. Reverting Changes

### 13.1. Revert Commit

Revert commit (creates new commit):
```bash
    git revert commit-hash
```

Revert last commit:
```bash
    git revert HEAD
```

Revert without committing:
```bash
    git revert --no-commit commit-hash
```

### 13.2. Revert Merge Commit

Revert merge commit:
```bash
    git revert -m 1 merge-commit-hash
```

---

## 14. Stashing Changes

### 14.1. Stash Changes

Stash current changes:
```bash
    git stash
```

Stash with message:
```bash
    git stash save "Work in progress"
```

Stash including untracked files:
```bash
    git stash -u
    git stash --include-untracked
```

Stash including ignored files:
```bash
    git stash -a
    git stash --all
```

### 14.2. List Stashes

List all stashes:
```bash
    git stash list
```

Show stash contents:
```bash
    git stash show
```

Show stash diff:
```bash
    git stash show -p
```

### 14.3. Apply Stash

Apply most recent stash (keeps stash):
```bash
    git stash apply
```

Apply specific stash:
```bash
    git stash apply stash@{0}
```

Apply and remove stash:
```bash
    git stash pop
```

### 14.4. Delete Stash

Delete most recent stash:
```bash
    git stash drop
```

Delete specific stash:
```bash
    git stash drop stash@{0}
```

Delete all stashes:
```bash
    git stash clear
```

---

## 15. Tagging

### 15.1. Create Tag

Create lightweight tag:
```bash
    git tag v1.0.0
```

Create annotated tag:
```bash
    git tag -a v1.0.0 -m "Release version 1.0.0"
```

Tag specific commit:
```bash
    git tag -a v1.0.0 commit-hash -m "Message"
```

### 15.2. List Tags

List all tags:
```bash
    git tag
```

List tags matching pattern:
```bash
    git tag -l "v1.*"
```

### 15.3. Push Tags

Push specific tag:
```bash
    git push origin v1.0.0
```

Push all tags:
```bash
    git push --tags
```

### 15.4. Delete Tag

Delete local tag:
```bash
    git tag -d v1.0.0
```

Delete remote tag:
```bash
    git push origin --delete v1.0.0
    git push origin :refs/tags/v1.0.0
```

---

## 16. File Operations Workflow

### 16.1. Adding New Files

Create new file and add:
```bash
    echo "content" > newfile.txt
    git add newfile.txt
    git commit -m "Add newfile.txt"
```

Or use git add -A (recommended):
```bash
    echo "content" > newfile.txt
    git add -A
    git commit -m "Add newfile.txt"
```

### 16.2. Modifying Files

Edit file, then:
```bash
    git add -A
    git commit -m "Update file"
```

### 16.3. Deleting Files

Delete file:
```bash
    rm filename.txt
    git add -A
    git commit -m "Delete filename.txt"
```

Or use git rm:
```bash
    git rm filename.txt
    git commit -m "Delete filename.txt"
```

### 16.4. Moving/Renaming Files

Rename file:
```bash
    git mv oldname.txt newname.txt
    git commit -m "Rename file"
```

Or manually:
```bash
    mv oldname.txt newname.txt
    git add -A
    git commit -m "Rename file"
```

---

## 17. Undoing Changes

### 17.1. Undo Unstaged Changes

Discard changes in working directory:
```bash
    git checkout -- filename.txt
    git restore filename.txt
```

Discard all changes:
```bash
    git checkout -- .
    git restore .
```

### 17.2. Unstage Files

Unstage file (keep changes):
```bash
    git reset HEAD filename.txt
    git restore --staged filename.txt
```

Unstage all files:
```bash
    git reset HEAD
    git restore --staged .
```

### 17.3. Undo Last Commit (Keep Changes)

Undo commit, keep changes staged:
```bash
    git reset --soft HEAD~1
```

Undo commit, keep changes unstaged:
```bash
    git reset HEAD~1
```

### 17.4. Undo Last Commit (Discard Changes)

⚠️ **WARNING:** This permanently deletes changes!
```bash
    git reset --hard HEAD~1
```

---

## 18. Workflows

### 18.1. Daily Workflow

Typical daily workflow:
```bash
    git status                    # Check what changed
    git add -A                    # Stage all changes
    git commit -m "Description"   # Commit changes
git push origin main          # Push to remote
```

**Summary of commands:**
```bash
        git status - Check current state
        git checkout -b Env_Elevation_Schema_01 - Create and switch to new branch
        git branch - Verify you're on the new branch
        git push -u origin Env_Elevation_Schema_01 - Push to remote (optional)
```

### 18.2. Feature Branch Workflow

Create feature branch:
```bash
    git checkout -b feature/new-feature
    # or
    git switch -c feature/new-feature
```

Work on feature:
```bash
    git add -A
    git commit -m "Add feature"
```

Push feature branch:
```bash
    git push -u origin feature/new-feature
```

Merge to main:
```bash
    git checkout main
    git pull
    git merge feature/new-feature
    git push
```

### 18.3. Hotfix Workflow

Create hotfix branch:
```bash
    git checkout -b hotfix/critical-fix
```

Fix issue:
```bash
    git add -A
    git commit -m "Fix critical bug"
```

Merge to main and develop:
```bash
    git checkout main
    git merge hotfix/critical-fix
    git checkout develop
    git merge hotfix/critical-fix
```

### 18.4. Rollback Workflow

View commit history:
```bash
    git log --oneline
```

Revert specific commit:
```bash
    git revert commit-hash
```

Or reset (if not pushed):
```bash
    git reset --hard commit-hash
```

---

## 19. Quick Reference

### 19.1. Most Common Commands

Check status:
```bash
    git status
```

Stage all changes (RECOMMENDED):
```bash
    git add -A
```

Commit:
```bash
    git commit -m "Message"
```

Push:
```bash
    git push
```

Pull:
```bash
    git pull
```

Create branch:
```bash
    git checkout -b branch-name
    # or
    git switch -c branch-name
```

### 19.2. Command Cheat Sheet

**INITIALIZATION:**
```bash
git init                    # Initialize repository
git clone <url>             # Clone repository
```

**BASIC OPERATIONS:**
```bash
git add -A                  # Stage all changes ⭐
git commit -m "msg"         # Commit changes
git push                    # Push to remote
git pull                    # Pull from remote
```

**BRANCHING:**
```bash
git branch                  # List branches
git checkout -b <name>      # Create and switch branch
git switch -c <name>        # Create and switch (modern)
git merge <branch>          # Merge branch
```

**VIEWING:**
```bash
git status                  # Show status
git log                     # Show history
git diff                    # Show changes
```

**UNDOING:**
```bash
git reset HEAD~1           # Undo last commit (keep changes)
git restore <file>          # Discard file changes
git revert <commit>         # Revert commit
```

**REMOTE:**
```bash
git remote -v               # List remotes
git remote add <name> <url> # Add remote
git fetch                   # Fetch from remote
```

---

**End of Guide**

For more information, visit: https://git-scm.com/doc
