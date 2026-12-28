# One pairing, relay and headline source for the whole Mac

All scenarios use sample chats, a temporary home and a local relay.

1. **Follow another project.** A browser is paired and live on project A. Start a turn in unrelated project B. The window moves to B, the browser stays live and shows B's turn, and no message text appears in the log.
2. **Carry over.** Save an iPhone pairing and a stopped relay under A's old file name. Open a window in B. It has the pairing and shows the relay as stopped.
3. **Forget.** With pairing files from two folders, choose Forget iPhone, then reopen in each folder. Neither is paired. Forget the relay while an older folder's relay record exists. Neither the record nor its key is left. Separately, with an older live relay and a newer empty record from 5.0.0, the live relay is used.
4. **Lock.** Lock the window on A and start a turn in B. The window and both viewers stay on A. Lock again while a linked worktree of A shows. Turns in A's main folder and in a worktree made later move the window. Delete the worktree on screen. The next turn in the main folder still moves the window, and one in a clone does not.
5. **Direct phone and relay fallback.** Run the desktop, phone and relay flow in `web/relay/tests/phone.test.mjs`.
6. **Headline source.** Pick a model in A, then open or follow into B. B uses it, with its own story. Pick **Agent messages** in B and return to A. A uses Agent messages. Pick Voyage in B, close it and open A without naming a view. Voyage opens.
7. **Two windows.** While another process holds the iPhone ports, the pairing window says another window is sharing. When the ports are free, it starts listening. A second relay publisher shows **Another window is sharing**.
8. **`--ollama`.** Start A with `--ollama` and follow into B. B uses the model. Pick **Agent messages** in B and return to A. A stays on Agent messages.
