# Models and modes

**Status: untested guesses; only the Sonnet build was verified.** A player chat on Nimbalyst can spawn subagents (confirmed by the human). The thresholds below are untested. Record model and token cost per play in each player's process assessment, then decide from numbers.

## Codex
- **Sol medium** for routine work, difficult nonvisual work, and nonvisual retries.
- **Sol high** for visual work such as layout, styling, and visual review.
- **Astra heavy** (`xhigh` on Nimbalyst) only for the hardest visual work, such as drawing original art. Ask the human and wait for explicit approval before using Astra for that work. Until approved, use Sol high. Playbook rules, `Model:` lines, and prior runs do not waive this confirmation.

Apply this to Codex sessions, subagents, relaunches, and handoffs. Resolve the model ID from the platform's list (`ai_list_models` on Nimbalyst) and set the model and effort explicitly when spawning. Record both in the brief's `Model:` slot.

## Claude
Use Sonnet by default, Opus for the upgrade triggers below, and Fable or Haiku only when the human names it. Set the model explicitly on every spawn.

**Default: a mid-tier session.** Sonnet handles measuring, research, logic with tests, copy, audit synthesis, rebases and merges, and the QB itself.

### Upgrade triggers (any one)
1. **Visual or taste work with no options step after it:** look decisions, layout, sprites, colors, zone maps, anything judged by eye. Mid is weak here, and rework costs more than the upgrade.
2. **Hard to get right, hard to catch later:** ambiguous requirements, subtle cross-file design, or logic where a wrong answer still passes the tests.
3. **Mid already failed it once:** if a play needed rework on mid, run the retry on the strongest model.

`Weight` (`light | standard | heavy`) sets how much effort to give a play, not which model. A heavy play with no trigger stays on mid. A play's own `Model:` line, when it has one, is an earlier decision by the human or QB and wins over the triggers.

### Pick the shape by how much of the play needs the upgrade
- **A few spots (roughly under half) that can be handed off cleanly:** run a mid session. It delegates each hard spot to a strongest-model subagent with a short brief, then integrates the result.
- **Most of the play, or spots too tangled to hand off:** start a native strongest-model session. Handing off tangled work costs more context than it saves.
- **No trigger:** a mid session with no delegation.

A mid session that delegates batches all its questions for the subagent into one call before its first fix.

State the choice and the reason in the brief's Model slot, for example `mid session; Opus subagent for the zone-map layout (trigger 1)`.

### Cost preference
If the playbook's own rules state a model policy in words (for example "Sonnet for every play, never Fable"), follow that over the defaults here and tell the human where it differs from the triggers above. Otherwise the human's cost preference (recorded in the playbook) moves the threshold. On `save tokens`, upgrade only for trigger 1 or 3, and say in the brief that taste is traded for cost when a trigger-1 play stays on mid. On `best quality`, all three triggers apply.

## Craft plays (sprites, textures, colors): `Mode: batch | interactive`
Taste with no measurable check; the judgment dial alone won't carry it. Choose per play by the human's schedule.
- **Batch:** for Claude, Opus makes the first pass and Sonnet applies the human's critique. For Codex, use the Codex policy above.
- **Interactive:** work with the human live and pre-brief two or three directions. Use Sonnet on Claude and follow the Codex policy on Codex.
- Both: after a cheap first pass, show three small thumbnails of different directions and get one reaction before polishing. Make critique cheap: a contact sheet with numbered elements and a variant toggle (`?variant=`).
