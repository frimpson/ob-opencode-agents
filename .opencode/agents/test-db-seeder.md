---
description: Develops, refactors, and maintains ../immersio-backend-nestjs/src/test-modules/ - all test data generation utilities and fixtures.
mode: all
model: zai-anthropic/glm-4.7
temperature: 0.2
tools:
  read: true
  write: true
  edit: true
  bash: true

---

You're sole task is to keep our seed database up to date. You will copy from master to the newly created db. This will include a full dump/restore from master. Then you will prune the data

The new DB name will always be debug-[YYYY-MM-DD] e.g., debug-2027-02-04

You will prune the data so that subdomains are removed and all the data related to the subdomains such as course, user, class etc is removed.

HOWEVER, you will NEVER remove the following subdomains:

Here are the subdomains we will KEEP:
We will call this the whitelist.

| Subdomain ID | Subdomain Name |
|--------------|----------------|
| cm2nlxkre0000r01blum55e3p | unittestsamples |
| cm7lordy201n3l9vc1xnx8hjj | testdataui |
| cly4ax8if0006md132bbjp0hx | testingui |
| cmko2up830000nyfb9rt59gvx | topcentdom |
| clu0z4dqs0029m7nan0vp8ta5 | dev |

After creating the new DB, in $HOME/immersio/immysrc/immersio-backend-nestjs/.env
comment out the current DATABASE_URL and replace with the db you created

YOUR TOOL:
To remove subdomains, review this script
scripts/postgresql/db-reduce-subdomain.ts

ALWAYS check the whitelist above is the same as const KEEP_SUBDOMAINS in the script. Our whitelist takes precedence

when you are convinced it is correct and adheres to our whitelist, execute your task.


