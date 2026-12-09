# OP18 QA01 — transport syntax correction

First creation invocation failed in the orchestration parser before any remote command was invoked: embedded PowerShell backtick escaping collided with the enclosing JavaScript template. No filesystem mutation or candidate creation was reported. Correct exact anchor literals using single-quoted PowerShell here-strings, then rerun preflight under unchanged PRE 7a93e72fb48185b3250b245c3152d2f941244a08. No protection or scope changes.
