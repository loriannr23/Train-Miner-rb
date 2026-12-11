# Hosted Codex workers

A GitHub-hosted runner runs split gameplay and asset roles on issue, pull request and review events and on a five-minute schedule for Slack. GitHub can delay scheduled runs, and a running job may delay the next check. The workflow always checks out main, including on events from fork pull requests. Both roles use the Codex SDK. The gameplay role reads Cedric's latest replies, posts relevant coordination in the approved Slack thread, and reports new PR heads or state changes there. Both roles can take one labeled issue per run and open a draft PR. Workers ask Codex to delegate independent checks when subagents are available. The asset role is an SDK worker for source assets and does not inherit Cedric's desktop, Blender, Sculta or Higgsfield setup.

Figma MCP in an interactive Codex chat uses separate Figma authorization. A scheduled runner does not inherit that session. Keep Figma work in the interactive connection until a separately authorized hosted integration is available.

## First activation

1. Review and merge the workflow to the default branch. Keep the enable variable unset until access is ready.
2. Add repository Actions secrets named TRAIN_MINER_SLACK_CHANNEL, TRAIN_MINER_SLACK_THREAD_TS and TRAIN_MINER_PEER_USER. Use the approved DM channel, its parent timestamp and Cedric's Slack user ID. Keep them in the private settings, even though the game repository is public.
3. Add TRAIN_MINER_SLACK_TOKEN from a Slack owner-approved connection that can read the existing DM and post threaded replies. Verify access to that exact conversation. Add TRAIN_MINER_OPENAI_API_KEY from a dedicated API project with usage controls. Store credentials in Actions secrets.
4. Set TRAIN_MINER_START_AFTER to the desired ISO 8601 UTC checkpoint. Verify the repository policy allows the runner to open draft PRs with GITHUB_TOKEN. Label implementation-ready issues with exactly one of codex-gameplay or codex-assets. Label an issue blocked to skip it. Files owned by the roles are src/ and Assets/Blender/, respectively.
5. Run the workflow on main with preflight enabled. The preflight checks Slack thread and GitHub reads and makes one minimal Codex call. It does not send a Slack message or open a PR. Set TRAIN_MINER_CODEX_ENABLED to true after the preflight passes. Use a fresh reply from Cedric to verify the first live response remains inside the same thread.

The job never runs a PR's branch. GitHub and Slack writes come from the worker, with a fixed repository and a fixed Slack target; the role agent receives neither of those credentials. Source changes stay on agent branches for review. Remove the enable variable to stop future runs. An already running job can also be cancelled from Actions.

This version coordinates PR status and works on queued issues. Review of arbitrary PR code, Studio testing and rendering assets still require a suitable execution environment. Run one labeled issue at a time per role until the setup has been verified end to end.
