# Echo reliability scenarios

On restore and a fresh menu pick, exercise eligible, missing, non-chat and remote model fixtures and a selection change during validation. Only the current eligible model may receive a preload. For scenario 4 include a Windows native call holding the GIL during load and synthesis. Use isolated process handles, require bounded termination and reacquire the same private endpoint.

1. Open a viewer with a saved eligible Ollama fixture. Observe only metadata and empty preloading. Simulate an idle model and a load exceeding the generation budget, then a quick acknowledgment. Expect Echo before the agent. Change model or cancel during loading and verify no stale line. Fail readiness and verify the queue releases. Verify a non-native endpoint gets no native routes.
2. Send Codex and Claude requests through the headless viewer with Chinese replies containing 已经 or 正在 and different greeting separators. Verify spoken acknowledgments, rejected false progress and preserved privacy.
3. With two voice clients and a fake model, hold the first line. Verify queued status on the second and a simulated wait beyond 12 seconds in the viewer. Release the first, verify synthesis followed by audio, then cancel or reconnect one viewer without affecting the other. Verify legacy framing.
4. Block a fake model during loading and during generation in isolated processes. Verify bounded exit, then restart at the same endpoint and read another line. Verify idle shutdown after disconnect. Exercise shared code here and report native platform limits.

5. Submit fast same-chat requests in one scan and across scans for each reader. Slow the first acknowledgment, interleave an agent update, repeat a headline and send another request. Withhold speech completion. The current item must remain on screen and each eligible entry must be spoken once in order when speech resumes. Check failed slots, explicit stop, and cancellation of a pending preload. Validate a disappeared model between menu discovery and selection.

Preserve reader order inside a scan. Merge user items with summary requests by the chat's message index before reserving display slots. For both agents assert user A, agent A, user B appear in that order with Echo and On. Cover a repeated line and a rejected middle slot. Raw agent messages retain reader dispatch order.
