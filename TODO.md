# TODO

Steps in progress only; completed work lives in the git history and
in the action log. Purge when done.

- [ ] Make the test job green: three findings on the CI runners (identical on ubuntu-24.04 and the pinned ubuntu-26.04),
      filed as bug issues: grep environment 537 tokens > 400 guard
      (section cap), bare ls 261 tokens > 150 bare target,
      CLI==MCP doc mismatch for sudo troubleshooting
      (test-helper JSON unescape or product divergence). Evidence in
      the PR #1 comments. Product fixes, not CI fixes.
- [ ] Owner: add the MISTRAL_API_KEY repository secret (Settings,
      Secrets and variables, Actions). The ai-analysis workflow stops
      with an explicit error until then.
- [ ] Push the GitLab mirror after the GitHub merge, with the
      baselines; build the tools image once (the tools-image job runs
      on the Dockerfile change or manually from the Run pipeline
      page); watch the first pipeline.
- [ ] Purge this file once every line above is closed.
