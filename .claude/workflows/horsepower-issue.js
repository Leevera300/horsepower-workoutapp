export const meta = {
  name: 'horsepower-issue',
  description: 'Opus briefs, Sonnet codes, Opus reviews (max 3 rounds), a fresh Opus runs QA, then reports back',
  whenToUse: 'Implement one HorsePower issue end to end. args: {issue, plan?, trivial?}. issue must include acceptance criteria.',
  phases: [
    { title: 'Brief', detail: 'Opus challenges the plan and writes the coding brief', model: 'opus' },
    { title: 'Code', detail: 'Sonnet implements', model: 'sonnet' },
    { title: 'Review', detail: 'Opus reviews the working tree', model: 'opus' },
    { title: 'QA', detail: 'A fresh Opus builds, runs and checks acceptance criteria', model: 'opus' },
  ],
}

const MAX_ROUNDS = 3 // both loops; past this a human-level decision is needed, so escalate

if (!args?.issue) return { status: 'bad-args', need: '{issue, plan?, trivial?}' }
const { issue, plan, trivial } = args

const VERDICT = {
  type: 'object',
  properties: {
    clean: { type: 'boolean' },
    issues: { type: 'array', items: { type: 'string' } },
    summary: { type: 'string' },
  },
  required: ['clean', 'issues', 'summary'],
}

let brief = plan || issue
if (!trivial) {
  phase('Brief')
  const b = await agent(
    `You are the lead engineer on the HorsePower workout app. Plan this issue against the actual code in the repo before anyone builds it.

ISSUE:
${issue}

${plan ? `PROPOSED PLAN (challenge it):\n${plan}` : 'No plan was given: work it out yourself.'}

If the issue is too unclear to build, or the proposed plan is wrong, incomplete or contradicts the code, set ok=false and list objections; do not write a brief.
Otherwise set ok=true and write a brief for the engineer who will implement it: files to touch, what to change, what must not change, and how to verify. Do not write the code yourself.`,
    {
      model: 'opus',
      label: 'opus: brief',
      schema: {
        type: 'object',
        properties: {
          ok: { type: 'boolean' },
          objections: { type: 'array', items: { type: 'string' } },
          brief: { type: 'string' },
        },
        required: ['ok', 'objections', 'brief'],
      },
    },
  )
  if (!b) return { status: 'brief-failed' }
  if (!b.ok) return { status: 'plan-rejected', objections: b.objections }
  brief = b.brief
}

let feedback = ''
for (let qa = 1; qa <= MAX_ROUNDS; qa++) {
  let review = null
  for (let r = 1; r <= MAX_ROUNDS; r++) {
    await agent(
      `Implement this in the HorsePower repo. Smallest complete change; include tests for non-trivial logic and make sure the project builds and tests pass. Leave changes uncommitted in the working tree. Do not commit, push or switch branches.

ISSUE:
${issue}

BRIEF:
${brief}
${feedback ? `\nFIX THESE PROBLEMS FROM THE LAST ROUND (the earlier work is already in the working tree):\n${feedback}` : ''}

Reply with what you changed and what you ran to verify it.`,
      { model: 'sonnet', phase: 'Code', label: `sonnet: code ${qa}.${r}` },
    )

    review = await agent(
      `Review the uncommitted changes in the HorsePower repo (git status, git diff HEAD, plus untracked files) against this issue and brief. Read the connected code, not only the diff.

Use the ponytail:ponytail-review skill. Also use the codex-review skill if the Codex CLI is installed; if it is not, carry on without it.

ISSUE:
${issue}

BRIEF:
${brief}

Do not edit any files. clean=true only if there is nothing that must be fixed before QA. Each issue: file, what is wrong, what to do. No style nits.`,
      { model: 'opus', phase: 'Review', label: `opus: review ${qa}.${r}`, schema: VERDICT },
    )
    if (review?.clean) break
    feedback = review ? review.issues.join('\n') : 'The reviewer did not return a verdict; re-check your work against the brief.'
    log(`Review ${qa}.${r}: ${review ? review.issues.length + ' issue(s)' : 'no verdict'}`)
  }
  if (!review?.clean) return { status: 'review-stuck', rounds: MAX_ROUNDS, issues: feedback.split('\n') }

  // QA gets the issue only: no plan, brief or review, so it cannot inherit their assumptions.
  const q = await agent(
    `You are QA for the HorsePower workout app. Uncommitted changes in this repo claim to resolve the issue below. Verify by running things, not by reading the diff: build the project, run the test suite, and exercise each acceptance criterion in the running app (use the iOS simulator or browser tools if the app has a UI).

ISSUE AND ACCEPTANCE CRITERIA:
${issue}

Do not edit any files. clean=true only if every acceptance criterion was observed working. In issues, give exact steps, expected and actual. In summary, list what you ran and anything you could not check.`,
    { model: 'opus', phase: 'QA', label: `opus: qa ${qa}`, schema: VERDICT },
  )
  if (!q) return { status: 'qa-did-not-run', review: review.summary }
  if (q.clean) return { status: 'qa-passed', qaRounds: qa, review: review.summary, qa: q.summary }
  feedback = 'QA FAILED:\n' + q.issues.join('\n')
  log(`QA ${qa}: ${q.issues.length} failure(s), back to the build loop`)
}
return { status: 'qa-stuck', rounds: MAX_ROUNDS, issues: feedback.split('\n') }
