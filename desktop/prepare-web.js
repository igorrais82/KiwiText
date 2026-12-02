const fs = require('fs');
const path = require('path');

const source = path.join(__dirname, '..', 'build', 'web');
const target = path.join(__dirname, 'web');

if (!fs.existsSync(path.join(source, 'index.html'))) {
  console.error('Не найден build/web. Сначала выполните: flutter build web --release --pwa-strategy=none');
  process.exit(1);
}

fs.rmSync(target, { recursive: true, force: true });
fs.mkdirSync(target, { recursive: true });
fs.cpSync(source, target, { recursive: true });
fs.copyFileSync(path.join(__dirname, 'icon.ico'), path.join(target, 'favicon.ico'));
console.log('web скопирован в desktop/web');
