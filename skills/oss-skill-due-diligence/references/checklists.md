# Checklists

Tick each item or write why it does not apply. An item you could not check is
"not checked", never "ok".

## Adoption (any library, tool or service)

- [ ] Canonical repository and maintainer identified; not a fork, mirror or look-alike.
- [ ] Version or tag and commit SHA recorded.
- [ ] LICENSE read at that revision; obligations and doubts noted.
- [ ] Licenses of bundled models, fonts, media and subfolders checked, if used.
- [ ] Not archived; recent releases or a stated stable status.
- [ ] Advisories checked (maintainer, GitHub Security Advisories, OSV) for that version.
- [ ] Install steps read: scripts, hooks, extra downloads, persistent changes.
- [ ] Network, telemetry, file access and credentials it needs, and whether each is necessary.
- [ ] Binary, if any: official source, platform, signature, checksum or provenance.
- [ ] Overlap with what the project or agent already has.
- [ ] Verdict: fit / caveats / not fit / insufficient evidence, with the gaps listed.

## Sensitive context (personal, customer or production data, credentials, infra)

- [ ] Where the data goes: local only, vendor service, third parties.
- [ ] Data retention and training use stated by the vendor, if hosted.
- [ ] Least privilege possible: scopes, read-only modes, separate credentials.
- [ ] Can it run without network or with a restricted network?
- [ ] Dynamic analysis, if any, isolated: no secrets, no host mounts, no Docker socket.
- [ ] Nothing private uploaded to public analysis services.
- [ ] The user approved the residual risk explicitly.

## Third-party agent skill

- [ ] Inventory of every file in the package; files read are listed.
- [ ] SKILL.md and every instruction file it can load were read in full.
- [ ] Scripts read: commands, destinations, downloads at run time, obfuscation.
- [ ] Hooks and their triggers identified; runtime needed (Node, Python...).
- [ ] No attempt to change instruction priority, fake system messages, ask for secrets, disable protections, hide actions, or install unrelated skills.
- [ ] Remote or transitive content listed; unreviewed parts stay pending.
- [ ] Rules from another agent or project, author-only paths and missing tools noted.
- [ ] Compatible with the target agents (format, tools, permission model).
- [ ] License and attribution kept in any adapted copy; changes recorded.
- [ ] Version or SHA pinned; re-review planned for updates.
- [ ] Evaluation recorded separately from the decision to install.
