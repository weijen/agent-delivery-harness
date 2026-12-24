#!/usr/bin/env bash
# setup.sh — prepare a new container for one session. Runs inside the container.
# Usage: setup.sh <owner/repo> <git name> <git email>
# Standard input: the repository key on the first line, then the optional
# .github/harness-identity.env of the host checkout.
set -euo pipefail

repo="$1" name="$2" email="$3"
IFS= read -r key
printf '%s\n' "$key" | gh auth login --hostname github.com --git-protocol https --with-token
unset key
gh auth setup-git

# The host's signing key never enters a container; each container makes its own.
mkdir -p ~/.ssh
ssh-keygen -q -t ed25519 -N '' -f ~/.ssh/signing
printf '%s %s\n' "$email" "$(cat ~/.ssh/signing.pub)" >~/.ssh/allowed_signers
git config --global user.name "$name"
git config --global user.email "$email"
git config --global gpg.format ssh
git config --global user.signingkey ~/.ssh/signing.pub
git config --global gpg.ssh.allowedSignersFile ~/.ssh/allowed_signers
git config --global commit.gpgsign true

git clone -q "https://github.com/${repo}.git" ~/repo
identity="$(cat)"
if [ -n "$identity" ]; then printf '%s\n' "$identity" >~/repo/.github/harness-identity.env; fi

# Last: this directory shows that the setup is complete.
mkdir ~/fleet
