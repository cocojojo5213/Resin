# Host Deployment: Trusted Subscription Passthrough

This fork keeps Resin's proxy gateway behavior while adding a per-subscription
automatic probe policy for the local Shadow/LDC deployment.

## Ownership

- `origin` is `cocojojo5213/Resin`.
- `upstream` is `Resinat/Resin` and is review-only input.
- Branch `host/trusted-passthrough` starts from upstream `v1.2.0`
  (`42dff8c0e4e96b465b5bd94f75a484c34e3cd658`).
- Host images are built from a reviewed commit and referenced by a commit-based
  local tag. They never track `latest`.

## Local extension

Subscriptions expose `active_probe_enabled` through the API and WebUI. It
defaults to `true`, preserving upstream behavior for existing and newly created
subscriptions.

When it is `false`:

- subscription download, parsing, refresh, persistence, and manual probe actions
  continue normally;
- automatic egress and latency scans skip a node unless another enabled,
  non-evicted subscription holding the same node has automatic probing enabled;
- queued automatic work rechecks the policy before execution;
- Resin health, circuit, latency, and routing state is not fabricated or reset.

The setting is persisted in `subscription_probe_policies`. Its migrations use
an independent `host_schema_migrations` table so upstream state migrations keep
their own version namespace. An official Resin binary ignores both host tables.

LDC is the publication consumer. It requires circuit-closed state for measured
subscriptions and publishes every parsed, non-evicted binding from passthrough
subscriptions. It always replaces upstream tags with the standardized
`<REGION> <Chinese country> linux.do摇摆熊 [hash]` label.

## Validation

```bash
go test ./internal/subscription ./internal/topology ./internal/probe \
  ./internal/state ./internal/service ./internal/api
npm ci --prefix webui
npm run build --prefix webui
```

Build an ARM64 host image from the reviewed commit:

```bash
docker build \
  --build-arg VERSION=host-v1.2.0 \
  --build-arg GIT_COMMIT="$(git rev-parse HEAD)" \
  --build-arg BUILD_TIME="$(date -u +%Y-%m-%dT%H:%M:%SZ)" \
  -t "resin-host:$(git rev-parse --short=12 HEAD)" .
```

Before first deployment, take one mode-600 SQLite online backup of `state.db`,
record the official image digest, and keep the existing Compose diff as the
source/config rollback. After startup, verify the host migration is clean, all
subscription policies, automatic probe eligibility, Tailnet-only listener,
health endpoint, dashboard, real proxy egress, and an LDC refresh without
printing subscription bodies or tokens.

## Current deployment

Verified on 2026-08-10:

- Commit `bbcd5d8d6e0d5cabcb6318c2333c6421c901dfe8` is deployed as
  `resin-host:bbcd5d8d6e0d` at local manifest digest
  `sha256:ba892884b39eec15dcb69d53de87b2ae14b1a367d51a41830623460a15251944`.
- The container is healthy on exact Tailnet `100.88.75.16:2260`; upstream state
  migration version 8 and host migration version 1 are both clean. A real proxy
  request to gstatic returned HTTP 204.
- `Shadow` is the sole subscription with automatic probes enabled. `doing`,
  `88订阅`, `100ldc@amd64`, `99@_Bay`, and `hello` have automatic probes
  disabled. The live automatic-probe eligible set is 228 unique nodes.
- The first trusted-passthrough LDC snapshot published 1,734 unique nodes from
  226 measured and 2,151 passthrough bindings. Every primary node uses the
  standardized摇摆熊 name; 259 regions were inferred and 19 explicitly unknown
  nodes remain honestly unknown. Local and public protected sing-box reads
  returned identical 1,734-node bytes.
- The current state rollback is the mode-600 online backup at
  `/home/ubuntu/services/shadow/runtime/backups/resin-last-pre-fork/state.db`;
  runtime rollback uses official Resin `v1.2.0` at its previously pinned digest.

## Rollback

1. Point Compose back to the recorded official Resin image digest.
2. Recreate only the Resin container and verify `/healthz`, the Tailnet bind,
   subscription refresh, dashboard, and proxy egress.
3. The official binary safely ignores `subscription_probe_policies` and
   `host_schema_migrations`. Restore the pre-change `state.db` online backup only
   when a full state rollback is required.
4. Revert the LDC loader change and publish one verified health-filtered
   generation if passthrough publication must also be retired.

## Upstream policy

Fetch upstream for review only. Prefer protocol parser, security, dependency,
and state-integrity fixes. Never merge a release or migration directly into the
running branch: inspect release notes and SQL migrations, run affected tests,
build a new commit-tagged image, and deploy with a fresh single-file state
rollback point.
