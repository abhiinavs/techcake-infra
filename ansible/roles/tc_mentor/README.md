# tc_mentor

Creates the `tc-mentor` user (the mentor's user) on the Jenkins server and
adds the mentor's SSH key to it.

The user has **no sudo** — the Task 5 spec does not give it.

## Defaults

- `mentor_user`: `tc-mentor`
- `mentor_user_ssh_key`: the mentor's SSH public key (`techcake-mentor`)
