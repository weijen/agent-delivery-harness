# Default image for ./scripts/fleet.sh. A project that needs other tools builds
# its own image from this one and names it in FLEET_IMAGE.
FROM node:24-trixie-slim
ARG NPM_CONFIG_REGISTRY=https://registry.npmjs.org/
RUN apt-get update -qq \
  && apt-get install -y -qq --no-install-recommends ca-certificates curl git jq openssh-client perl procps python3 ripgrep shellcheck \
  && curl -fsSL https://cli.github.com/packages/githubcli-archive-keyring.gpg -o /usr/share/keyrings/githubcli.gpg \
  && echo "deb [signed-by=/usr/share/keyrings/githubcli.gpg] https://cli.github.com/packages stable main" >/etc/apt/sources.list.d/github-cli.list \
  && apt-get update -qq && apt-get install -y -qq gh \
  && rm -rf /var/lib/apt/lists/* \
  && npm install -g --no-fund --no-audit @github/copilot
USER node
WORKDIR /home/node
