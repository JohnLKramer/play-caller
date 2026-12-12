# Example playbook status

QB: 11111111-aaaa-4000-8000-000000000001 ("Example QB")

## D1 Cards

| Item | Status | Hard deps | Needs you | Session | PR |
|---|---|---|---|---|---|
| C-01 | done | none | none | 22222222-bbbb-4000-8000-000000000002 | #12 (merged) |

| C-02 | running | C-01 | none | 33333333-cccc-4000-8000-000000000003 | none |
| C-03 | ready | C-01 | pick a look (images) | none | none |

## D2 Lobby

QB: 44444444-dddd-4000-8000-000000000004 ("D2 Lobby QB")

| Item | Status | Hard deps | Needs you | Session | PR |
|---|---|---|---|---|---|
| L-01 | paused | none | none | 55555555-eeee-4000-8000-000000000005 | none |
| L-02 | blocked | L-01 | none | none | none |
