# Agent Worktrees Tracker

| Step | Status | PR | Notes |
| --- | --- | --- | --- |
| 1/5 Raise the plan | Done | #3244 | |
| 2/5 Create and list agent worktrees | Done | #3247 | Gone folder: drop the row only, never a repo-wide prune; a project-less orchestrator passes `folder` (plan updated). |
| 3/5 Remove merged agent worktrees | Done | #3249 | Removal skips `WorktreeRepository.removeWorktree` (it prunes repo-wide) for a new prune-free `removeAgentWorktree`. |
| 4/5 Regression docs | Done | #3250 | |
| 5/5 Verify and retire | In review | #3251 | L3 passed after one fix: an agent's own list counted its own turn as working. |
