import { app, BrowserWindow, Menu, session } from "electron";
import { join } from "node:path";

app.whenReady().then(async () => {
  Menu.setApplicationMenu(null);
  session.defaultSession.setPermissionRequestHandler((_web, _permission, reply) => reply(false));
  session.defaultSession.setPermissionCheckHandler(() => false);
  const window = new BrowserWindow({
    width: 924, height: 602, minWidth: 810, minHeight: 550, useContentSize: true,
    backgroundColor: "#edf1f6", show: false,
    webPreferences: {
      sandbox: true, contextIsolation: true, nodeIntegration: false, devTools: false,
    },
  });
  window.webContents.setWindowOpenHandler(() => ({ action: "deny" }));
  window.webContents.on("will-navigate", event => event.preventDefault());
  window.webContents.on("before-input-event", (event, input) => {
    if (input.type === "keyDown" && input.control && input.key.toLowerCase() === "w") {
      event.preventDefault();
      window.close();
    }
  });
  window.once("ready-to-show", () => window.show());
  await window.loadFile(join(__dirname, "index.html"));
}).catch(error => {
  console.error(error);
  app.exit(1);
});

app.on("window-all-closed", () => app.quit());
