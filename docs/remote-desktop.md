# Remote Desktop

## Overview

A remote desktop environment is available for GUI-based tasks, running XFCE4 with VNC access. The setup uses TigerVNC for the VNC server and noVNC for browser-based access. All external access is blocked; connection requires an SSH tunnel.

## Architecture

```
Client Browser
    │
    ▼ (SSH tunnel: localhost:6080)
    │
SSH Server
    │
    ▼ (localhost:6080)
    │
noVNC (websockify, port 6080)
    │
    ▼ (WebSocket → VNC)
    │
TigerVNC Server (display :1, XFCE4)
```

## Components

### XFCE4

Lightweight desktop environment providing a full graphical interface:

- File manager (Thunar)
- Terminal emulator
- Task manager
- Application launcher

### TigerVNC

VNC server running on display `:1`:

- Provides the X11 display for XFCE4
- Listens on the VNC port (5901 for display :1)
- Password-protected VNC session

### noVNC

Browser-based VNC client:

- Runs on port **6080**
- Uses websockify to bridge WebSocket connections to the VNC server
- Provides a full desktop experience in the browser
- No client-side installation required (just a web browser)

## Access

### Port Configuration

- **VNC port**: 5901 (display :1) — localhost only
- **noVNC port**: 6080 — localhost only, **blocked externally** via iptables

### SSH Tunnel Setup

To access the remote desktop, establish an SSH tunnel from your local machine:

```bash
ssh -L 6080:localhost:6080 user@server
```

Where:
- `user@server` is your SSH credentials and server address
- `-L 6080:localhost:6080` forwards local port 6080 to the server's localhost:6080

### Connect

After establishing the SSH tunnel:

1. Open a browser on your local machine.
2. Navigate to: **http://localhost:6080**
3. The noVNC interface loads with the XFCE4 desktop.

### Tips

- Use **fullscreen** mode in noVNC for the best experience (toggle via the sidebar panel).
- The clipboard is shared between the remote desktop and your local machine via the noVNC clipboard panel.
- If the connection is slow, reduce the image quality in noVNC settings.

## Security

- Port **6080** is explicitly blocked in the iptables `DOCKER-USER` chain (see [security.md](security.md)).
- The **only** way to access noVNC is through an SSH tunnel.
- SSH access is protected by fail2ban (see [security.md](security.md)).
- VNC sessions are password-protected.

## Troubleshooting

- **Blank screen**: The VNC server or XFCE4 session may not be running. Restart the VNC service.
- **Connection refused**: Verify the SSH tunnel is active and the noVNC service is running on the server.
- **Slow performance**: Reduce color depth or resolution in the VNC configuration. Use a wired network connection.
- **Keyboard mapping issues**: Use the noVNC keyboard panel to send special keys (Ctrl+Alt+Del, etc.).
