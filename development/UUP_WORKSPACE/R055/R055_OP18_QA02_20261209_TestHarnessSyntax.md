# OP18 QA02 — test harness parser correction

Source creation PID7892 EXIT0, candidate 112757 B SHA256 789EEC8313ECB23FE44B8867846B4883DC748312437885DBEEE06454B9A55A8B; Creation.json A4C7C95733F82D39F294A896C173685618E83EA6766D8C5CE5B53FC727ECD9DD. Test PID4508 parser stopped before execution: colon immediately after variable in diagnostic interpolation. No tests ran, no image mutation. Replace diagnostic with format operator, preserve candidate and rerun read-only harness. PRE unchanged.
