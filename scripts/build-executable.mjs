import { execSync } from 'node:child_process';
import os from 'node:os';
import path from 'node:path';

const requestedArch = process.argv[2];
const arch =
  requestedArch === 'x64' || requestedArch === 'arm64'
    ? requestedArch
    : os.arch() === 'arm64'
      ? 'arm64'
      : 'x64';

const validPlatforms = new Set(['darwin']);
if (!validPlatforms.has(process.platform)) {
  throw new Error('현재 빌드는 macOS 전용입니다.');
}

const target = `node18-macos-${arch}`;
const input = path.join(process.cwd(), 'scripts', 'send-appsync-feed.cjs');
const output = path.join(process.cwd(), 'dist', 'send-appsync-feed');

execSync(`mkdir -p dist`, { stdio: 'inherit' });
execSync(
  `npx pkg ${JSON.stringify(input)} --targets ${target} --output ${JSON.stringify(output)} --compress GZip`,
  {
    stdio: 'inherit',
  },
);
console.log(`Single executable generated: ${output}`);
