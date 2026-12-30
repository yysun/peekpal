# Request readback
Run isolated Godot fixtures through reader, model transport and host/view tests. Use synthetic requests and controlled replies.
1. Append a fresh request from each reader after startup. Check the public preview remains clipped, the private input includes a late restriction and hidden or unsafe input is excluded.
2. Use a local stub model. Inspect the separate payload and return a valid receipt, a malformed one and a delayed one overtaken by progress. Check only the timely receipt is delivered and story state stays intact.
3. In desktop view fixtures deliver a receipt, observe headline styling and local speech routing. Switch privacy or views, start replay and interrupt with agent activity. Check no stale display, shared receipt, repeated speech or lost agent update. Check disabled voice and Kart.
4. For both readers interrupt a delayed receipt with a short follow-up without preview. Repeat with access withdrawal. A finished chat's open question blocks a different chat's request even after speech ends. Clearing it must not resurrect the receipt.
5. In a single scan, deliver a short correction from one chat before an older request from another. Skip ambiguous batches (multiple starts/follow-ups or competing progress), regardless of file order.
