const { app, BrowserWindow, Menu, protocol, session, shell } = require('electron');
const path = require('path');
const fs = require('fs');

const ROOT = path.join(__dirname, 'web');

protocol.registerSchemesAsPrivileged([
  {
    scheme: 'kiwi',
    privileges: {
      standard: true,
      secure: true,
      supportFetchAPI: true,
      corsEnabled: true,
      stream: true,
    },
  },
]);

const MIME = {
  '.html': 'text/html; charset=utf-8',
  '.js': 'application/javascript; charset=utf-8',
  '.mjs': 'application/javascript; charset=utf-8',
  '.json': 'application/json; charset=utf-8',
  '.css': 'text/css; charset=utf-8',
  '.wasm': 'application/wasm',
  '.png': 'image/png',
  '.jpg': 'image/jpeg',
  '.jpeg': 'image/jpeg',
  '.webp': 'image/webp',
  '.svg': 'image/svg+xml',
  '.ico': 'image/x-icon',
  '.ttf': 'font/ttf',
  '.otf': 'font/otf',
  '.woff': 'font/woff',
  '.woff2': 'font/woff2',
  '.map': 'application/json; charset=utf-8',
};

function createWindow() {
  const win = new BrowserWindow({
    width: 1280,
    height: 860,
    minWidth: 980,
    minHeight: 640,
    backgroundColor: '#e7ebdc',
    title: 'KiwiText',
    icon: path.join(__dirname, 'icon.ico'),
    autoHideMenuBar: true,
    webPreferences: {
      contextIsolation: true,
      nodeIntegration: false,
      sandbox: true,
      spellcheck: true,
    },
  });

  win.setMenuBarVisibility(false);
  win.loadURL('kiwi://kiwitext/index.html');

  win.webContents.setWindowOpenHandler(({ url }) => {
    if (url.startsWith('http://') || url.startsWith('https://')) {
      shell.openExternal(url);
    }
    return { action: 'deny' };
  });

  return win;
}

app.whenReady().then(() => {
  // Микрофон для аудиозаметок: разрешаем только страницам самого KiwiText.
  session.defaultSession.setPermissionRequestHandler(
    (webContents, permission, callback) => {
      callback(webContents.getURL().startsWith('kiwi://kiwitext/'));
    },
  );
  session.defaultSession.setPermissionCheckHandler(
    (webContents, permission, requestingOrigin) =>
      requestingOrigin.startsWith('kiwi://kiwitext/'),
  );

  protocol.handle('kiwi', async (request) => {
    try {
      const url = new URL(request.url);
      let pathname = decodeURIComponent(url.pathname);
      if (pathname === '/' || pathname === '') pathname = '/index.html';
      const filePath = path.normalize(path.join(ROOT, pathname));
      if (!filePath.startsWith(path.normalize(ROOT))) {
        return new Response('Forbidden', { status: 403 });
      }
      const data = await fs.promises.readFile(filePath);
      const ext = path.extname(filePath).toLowerCase();
      return new Response(data, {
        status: 200,
        headers: {
          'content-type': MIME[ext] || 'application/octet-stream',
          'cache-control': 'no-cache',
        },
      });
    } catch (error) {
      return new Response('Not found', { status: 404 });
    }
  });

  Menu.setApplicationMenu(null);
  const smokeTest = process.argv.includes('--smoke-test');
  const win = createWindow();

  if (smokeTest) {
    win.webContents.once('did-finish-load', () => {
      console.log('SMOKE_OK');
      setTimeout(() => app.quit(), 1200);
    });
    win.webContents.once('did-fail-load', (_event, code, description) => {
      console.error('SMOKE_FAIL', code, description);
      app.quit();
    });
    setTimeout(() => {
      console.error('SMOKE_TIMEOUT');
      app.quit();
    }, 20000).unref();
  }

  app.on('activate', () => {
    if (BrowserWindow.getAllWindows().length === 0) createWindow();
  });
});

app.on('window-all-closed', () => {
  if (process.platform !== 'darwin') app.quit();
});

// Один экземпляр приложения — как у обычного настольного блокнота.
const gotLock = app.requestSingleInstanceLock();
if (!gotLock) {
  app.quit();
} else {
  app.on('second-instance', () => {
    const [win] = BrowserWindow.getAllWindows();
    if (win) {
      if (win.isMinimized()) win.restore();
      win.focus();
    }
  });
}

// Запрещаем навигацию на внешние адреса внутри окна.
app.on('web-contents-created', (_event, contents) => {
  contents.on('will-navigate', (event, url) => {
    if (!url.startsWith('kiwi://kiwitext/')) {
      event.preventDefault();
      if (url.startsWith('http')) shell.openExternal(url);
    }
  });
});
