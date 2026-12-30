# Codex Chat for KDE Plasma

**Lightweight quick chat with Codex from your Plasma desktop or panel.** Use your existing Codex CLI sign-in to send a prompt, stream Markdown replies, and follow agent activity.

[![KDE Plasma 6](https://img.shields.io/badge/KDE%20Plasma-6-1D99F3?logo=kde&logoColor=white)](https://kde.org/plasma-desktop/)
[![Qt Quick and QML](https://img.shields.io/badge/Qt%20Quick-QML-23753A?logo=qt&logoColor=white)](https://doc.qt.io/qt-6/qtquick-index.html)
[![Python 3.8 or later](https://img.shields.io/badge/Python-3.8%2B-3776AB?logo=python&logoColor=white)](https://www.python.org/)

![Expanded panel chat showing a formatted Codex reply and the command that produced it](images/widget-3.png)

| Desktop widget | Panel composer |
| :---: | :---: |
| ![Compact desktop chat with a reply and message controls](images/widget.png) | ![From Panel](images/widget-4.png) ![Frameless message field below the Codex panel button](images/widget-2.png) |

## What you can do

- **Chat from anywhere on the desktop.** Add the widget to the desktop or any panel edge. Click **Codex** on a panel to open the composer, then drag any corner of the expanded chat to resize it.
- **Follow the work.** Read formatted replies as they stream, see commands and tool activity, and stop a running turn.
- **Keep or discard chats.** Resume saved Codex CLI conversations or start a disposable session that leaves no local chat transcript.
- **Choose how Codex works.** Pick a project folder and a model from the CLI catalog. Enable workspace edits or approval prompts when you need them.

## Sign in with your Codex account

The widget uses the **account and workspace already signed in to the Codex CLI** on your computer. If `codex login status` shows you’re signed in, you’re ready. Otherwise, run `codex login` and complete the browser sign-in. You can then use the widget with the ChatGPT desktop app closed. [Codex sign-in guide](https://learn.chatgpt.com/docs/auth)

The same sign-in applies to **saved** and **disposable** chats. That choice controls whether the conversation is kept in local Codex history.

## Install

You’ll need **KDE Plasma 6** with the Plasma5Support executable engine, **Python 3.8+**, and the **Codex CLI** with App Server support. Make sure `codex` is on your desktop session’s PATH.

From the repository root, install for your user:

```sh
kpackagetool6 --type Plasma/Applet --install ./package
```

In Plasma Edit Mode, open **Add Widgets** and add **Codex Chat** to your desktop or panel. Press **Enter** to send. For a standalone preview, run `plasmawindowed local.codex.chat`.

## Configure

Open **Configure Codex Chat** from the widget’s context menu. **Session** controls the model, project folder, permissions, and chat history. **Appearance** controls the title, icons, and activity display.

By default, Codex starts in your home folder with **read-only access**, approval prompts disabled, and chats saved to local CLI history. **Clear display** keeps the current chat context. **New chat** starts fresh.

<details>
<summary>Upgrade or uninstall</summary>

Upgrade from the repository root:

```sh
kpackagetool6 --type Plasma/Applet --upgrade ./package
```

Log out and back in to reload the widget. If Plasma runs as a systemd user service, you can also run `systemctl --user restart plasma-plasmashell.service`.

To uninstall, remove the widget from your desktop or panel first, then run:

```sh
kpackagetool6 --type Plasma/Applet --remove local.codex.chat
```

</details>
