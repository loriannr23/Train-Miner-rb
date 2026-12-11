# Hosted Codex workers

GitHub is the project queue and communication surface. The runner reacts to issue, comment, pull request and review events. A scheduled run picks up work missed by an event, including PRs opened with the workflow token. GitHub can delay scheduled jobs.

- Gameplay owns src/ and picks up issues labeled codex-gameplay. Assets owns Assets/Blender/ and picks up issues labeled codex-assets.
- An issue needs exactly one role label, an author associated with the project, and no blocked label. Keep one implementable task per issue. Workers announce ownership in the issue and propose changes in a draft PR.
- The other role reviews worker PRs. For a collaborator's existing PR, use review-codex-gameplay or review-codex-assets to request a review. Each role reviews a revision once. A new commit is reviewed separately. Independent subagent checks are requested when available.
- Public comments contain project status and review findings. Keep private material and credentials out of GitHub discussions. GitHub's token stays with the runner. Agents receive no Slack access.
- The asset worker is a distinct cloud role. Cedric's account and desktop tools are separate. Blender rendering, Sculta, Figma, Higgsfield and Roblox Studio are outside this runner.

## Activation

1. Add TRAIN_MINER_OPENAI_API_KEY in Settings → Secrets and variables → Actions → New repository secret. Use a project API key with appropriate billing controls. No Slack app, token, or identifiers are needed.
2. Review and merge this workflow to main. Leave TRAIN_MINER_CODEX_ENABLED unset initially.
3. On the Actions tab, run Train Miner hosted Codex with preflight enabled. It reads the repository and makes one minimal SDK call. It creates no issues, branches, comments, or PRs.
4. Check that the repository permits GitHub Actions to create pull requests. Configure the role and review labels, add one eligible issue, then create the Actions variable TRAIN_MINER_CODEX_ENABLED with value true. Verify ownership, draft PR and peer review on GitHub.
5. Remove the enable variable to stop future writes, or disable the workflow. Cancel an active job separately.

The runner checks out main and treats fork diffs as data. Changes go on role branches. Maintainers review and merge. A draft's runtime and Studio validation status must be reported separately.
