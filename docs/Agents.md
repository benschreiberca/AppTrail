# Local MCP control

BentoClean supplies a native, dependency-free stdio server for clients supporting the [MCP initialization handshake](https://modelcontextprotocol.io/specification/2025-11-25/basic/lifecycle) through revision 2025-11-25. The server connects to the running GUI through a user-only Unix socket. It does not start a network service.

## Connect a client

1. Open the built application. Choose **MCP off · Set Up…** and copy the executable path. Use the path for the copy you will keep using.
2. Register the executable as a stdio server with your chosen client. Examples below use the Homebrew installation. Choose one client or use its own configuration screen.
3. In BentoClean choose **Enable for This Session**. The status strip changes to **MCP on**. Use **Turn Off** to disconnect. Quitting also disables access.
4. Ask the client to list the available BentoClean tools, then request the last recorded use of an installed app. A missing date is returned as unknown.

```sh
codex mcp add bentoclean -- "$(brew --prefix bento-suite)/libexec/BentoClean.app/Contents/MacOS/bentoclean-mcp"
claude mcp add --transport stdio bentoclean -- "$(brew --prefix bento-suite)/libexec/BentoClean.app/Contents/MacOS/bentoclean-mcp"
```

A hosted chat client that requires a remote HTTP transport cannot launch this binary directly. No public HTTP relay is included. Registration is separate from enabling the GUI session.

## Access boundary

**Leave access off unless you trust the processes running under your account.** The socket is restricted to your Mac user, not to one named client. During an enabled session any process with that user’s access can call the tools. The client may send results to its model provider. BentoClean itself does not send telemetry or connect to a model. The server does not provide arbitrary paths, arbitrary commands, automatic permission changes or a way to confirm a removal.

| Tool | Behavior |
|---|---|
| bentoclean_status | Report access estimate, settings, loading, current review and selection. |
| bentoclean_apps | List eligible apps with dates and running state. An optional search limits results. |
| bentoclean_refresh | Refresh installed apps, running state and last-use dates. |
| bentoclean_request_open | Ask the user before launching an installed app. |
| bentoclean_scan | Inspect a unique installed bundle ID without changing the visible review. |
| bentoclean_review | Open a visible scan. Read status after it finishes to get its review ID and row indices. |
| bentoclean_select | Replace selection using the current review ID and all, none, defaults or comma-separated indices. Shared rows stay excluded. |
| bentoclean_settings | Set sort to name, oldest or newest, or set runningOnly. Sort preference survives relaunch. |
| bentoclean_permissions | Display the local permissions panel. Only the user can change permission grants. |
| bentoclean_request_trash | Request local confirmation for the current, non-shared selection. The user can cancel. |
| bentoclean_request_undo | Request local confirmation to restore the last batch. |

A request for confirmation is not proof that a move or restore occurred. The app revalidates file identities before moving anything. Test the bridge with `./test-agent.sh`, which uses a temporary socket and disposable fixture. The tests do not connect to a real agent account.
