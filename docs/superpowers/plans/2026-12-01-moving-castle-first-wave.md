# First scene improvement · 2026-12-01

Authorized source: user supplied Drive improvement brief and comparison images. Codex implementation authorized directly by user; preserve existing dirty baseline.

## Design and expectation
Enlarge only camera framing and castle artwork, keep collision/speed/HP/cost/RNG. Attach real HP and occupied/empty slot readouts. Record real attacker position on melee/projectile damage; show direction only on accepted damage. Pulse the actual automatic attack origin, and draw facility-level pips/size from facility_level. No forced first growth roll: existing RNG may offer heroes only, so show real facility change whenever one is chosen; disclose this limit.

Human controlled judgments: aesthetic acceptance and novice readability, ordinary play strategy, three participant test. Evidence that changes decision: art obscures enemies, visual/gameplay state differs, rule/balance drift.

Adopt: supplied actual project scene and game examples in existing GDD. Avoid: copying commercial concept art and decorative fake combatants. Differentiate: retain this project purchased art and actual game loop.

## Implementation
1. Capture source HEAD/dirty baseline; inspect existing models and scene nodes.
2. Add a failing headless scene regression checking real state → display and boundary conditions.
3. Change only scene presentation and extraction presentation contract, preserve NPC/audio.
4. Run engine parse/scene checks + regression + normal-menu flow in isolated profile.
5. Update paired GDD/planning records and inventory provenance; use installed engine and atomic standard package.

## Acceptance
Headless tests certify state bindings and resource loads only. GPU/human readability and three novice participants remain unverified until performed. No saved screenshots, foreground input, Drive writes, commit, push, installation.
