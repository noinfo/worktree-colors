# Worktree Colors

Gives every git worktree its own color, so you always know which checkout you're in, without adding anything to the repo's shared `.vscode` folder.

## How colors are made

Colors are defined in **OKLCH**, a perceptual color space:

- **Hue** (0–360°) and **chroma** (within a narrow range) come from a hash of the branch name, or of the worktree path if you choose that.
- **Lightness** is one global setting.

Because OKLCH lightness is perceptual, every worktree color has the same perceived brightness and similar vibrance; only the hue really changes. VS Code only accepts hex for theme colors, so the extension converts OKLCH to sRGB hex itself. If a hue doesn't fit the sRGB gamut at your chroma, its chroma is lowered while lightness and hue stay the same.

The defaults (`lightness 0.5`, `chroma 0.065–0.085`) are muted, fit in sRGB for every hue, and give enough contrast for white title-bar text.

A worktree's color is a pure function of its branch name (or path) plus your global settings. The only exception is **Re-roll**, which saves a seed for that branch in the extension's internal storage.

## Where the colors live

VS Code has no per-window settings. User settings are shared by every window, so per-worktree colors can't go there. Instead, the extension:

1. Creates a `.code-workspace` file for the worktree in its own storage folder, outside your repo.
2. Copies the repo's shared `.vscode/settings.json` into that file and adds the computed colors on top.
3. Reopens the window through the workspace file. This happens once when you open a worktree as a plain folder (for example with `code .`).

### Shared repo settings stay in effect

When a folder is opened through a workspace file, VS Code only reads the folder's *resource-level* settings from `.vscode/settings.json`, such as editor, formatter and language settings. It ignores *window-level* ones, such as `typescript.tsdk`, `window.*` or many extension settings. To keep all shared settings working, the extension mirrors the repo file into the workspace file:

- Every key in `.vscode/settings.json` is copied.
- The file is watched. Edits, pulls and branch switches are synced within a moment, and keys removed from the repo are removed from the workspace too.
- If the repo defines its own `workbench.colorCustomizations`, the worktree colors are layered on top. With `replaceRepoColors` (on by default), every key this extension manages is removed from the repo's colors first. Leftovers from tools like Peacock then don't show, even on parts you haven't targeted. Unrelated color customizations are kept.
- If `.vscode/settings.json` is temporarily invalid JSON (mid-edit), the last good copy is kept.

To change a shared setting for everyone, edit `.vscode/settings.json` in the repo as usual. `launch.json`, `tasks.json` and `extensions.json` from the repo's `.vscode` folder keep working as before. To turn mirroring off, set `worktreeColors.mirrorRepoSettings` to `false`.

### Overriding a setting for one worktree

Change it in the worktree's workspace file, either through the **Workspace** tab of the Settings UI or with **Workspaces: Open Workspace Configuration File**. Local changes win over the repo:

- A key you add, or a mirrored key whose value you change, is kept, even when the repo's value changes later.
- To go back to the shared value, delete the key from the workspace file. The repo's value returns on the next sync.
- Colors are always managed by the extension; override them with the settings above, not in the file.

The extension rewrites the file as plain JSON, so comments you add there are lost.

## Where the workspace files are

One file per worktree, named `<worktree folder>-<8 hex chars of sha1(worktree path)>.code-workspace`, in:

| OS | Folder |
|---|---|
| macOS | `~/Library/Application Support/Code/User/globalStorage/local.worktree-colors/workspaces/` |
| Linux | `~/.config/Code/User/globalStorage/local.worktree-colors/workspaces/` |
| Windows | `%APPDATA%\Code\User\globalStorage\local.worktree-colors\workspaces\` |

(Use `Code - Insiders` instead of `Code` for Insiders.) **Worktree Colors: Reveal Workspace Files** opens the folder. From inside a worktree window, **Workspaces: Open Workspace Configuration File** opens that worktree's file directly.

Besides `folders` and `settings`, each file has a `worktreeColors.mirrored` block. It records what was copied from the repo last time, which is how local overrides are recognized. Don't edit it.

## Housekeeping

Files of removed worktrees are deleted automatically: on every VS Code start, any workspace file whose worktree folder no longer exists is removed (`worktreeColors.autoCleanup`). **Clean Up Workspace Files of Removed Worktrees** does the same on demand.

To delete the file the moment a worktree is removed, add a worktrunk `post-remove` hook to your user config (`~/.config/worktrunk/config.toml`). In post-remove hooks, `{{ worktree_path }}` refers to the removed worktree:

```toml
[post-remove]
vscode-workspace = "sh ~/.config/worktrunk/remove-vscode-workspace.sh '{{ worktree_path }}'"
```

`scripts/remove-vscode-workspace.sh` (copy it to `~/.config/worktrunk/`) computes the same file name as the extension and deletes the file. For VS Code Insiders, VSCodium or a custom user-data dir, set `WORKTREE_COLORS_DIR` to the workspaces folder. If the hook's path differs from the one VS Code saw (for example through a symlink), the startup cleanup still catches the file.

## Window restore

VS Code restores the windows that were open when it quit (`"window.restoreWindows": "all"`, the default), including these workspace windows. The extension doesn't take part in that. Things that do break it:

- **Starting VS Code with a path** (`code .`, or a worktrunk hook that runs `code`): with `"all"`, only that path opens. Set `"window.restoreWindows": "preserve"` to always restore everything as well.
- **Closing windows one by one before quitting** (macOS keeps the app running without windows): there is nothing left to restore, so you get an empty window. Quit with ⌘Q while the windows are still open.
- **`window.restoreWindows` set to `one`, `folders` or `none`.**

**File › Open Recent** lists each worktree's workspace by its folder name, so you can jump straight back into a worktree.

If you'd rather not have the reopen, set `worktreeColors.autoReopen` to `false` to get a prompt instead. Or set `worktreeColors.storage` to `folderSettings` to use `.vscode/settings.json` in repos where that file isn't shared.

## Install (no build step)

```sh
cp -r worktree-colors ~/.vscode/extensions/local.worktree-colors-0.6.1
```

or package it as a `.vsix`:

```sh
cd worktree-colors && npx @vscode/vsce package --allow-missing-repository
code --install-extension worktree-colors-0.6.1.vsix
```

## Commands

- **Re-roll Color**: picks a new random hue and chroma for this branch (remembered).
- **Reset to Default Color**: goes back to the hash-based color.
- **Show Current Color**: shows the `oklch(...)` value.
- **Remove Colors From This Window**
- **Clean Up Workspace Files of Removed Worktrees**
- **Reveal Workspace Files**
- **Show Log**: what was mirrored, which keys are local overrides, and any errors reading the repo's settings.

## Settings (all user-level)

| Setting | Default | |
|---|---|---|
| `worktreeColors.lightness` | `0.5` | OKLCH L, shared by all colors |
| `worktreeColors.chromaMin` / `chromaMax` | `0.065` / `0.085` | chroma range picked by the hash |
| `worktreeColors.hashSource` | `branch` | `branch` or `path` |
| `worktreeColors.targets` | `["border", "titleBar"]` | `border`, `titleBar`, `statusBar` (bottom), `activityBar` (left/top) |
| `worktreeColors.colorMainWorktree` | `false` | also color the main checkout |
| `worktreeColors.mirrorRepoSettings` | `true` | keep the repo's `.vscode/settings.json` in sync |
| `worktreeColors.replaceRepoColors` | `true` | drop managed keys (e.g. Peacock leftovers) from the repo's colors |
| `worktreeColors.storage` | `workspaceFile` | or `folderSettings` |
| `worktreeColors.autoCleanup` | `true` | delete workspace files of removed worktrees on startup |
| `worktreeColors.autoReopen` | `true` | reopen automatically vs. ask |

`window.activeBorder` is only drawn with the custom title bar (`"window.titleBarStyle": "custom"`).
