#!/usr/bin/env node
import { execSync } from 'node:child_process';
import { copyFileSync, existsSync, mkdirSync, rmSync, writeFileSync } from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import process from 'node:process';

const NODE_VERSION = '24.15.0';

if (process.platform !== 'darwin') {
  throw new Error('현재 빌드는 macOS 전용입니다.');
}

const requestedArch = process.argv[2];
const arch =
  requestedArch === 'x64' || requestedArch === 'arm64'
    ? requestedArch
    : os.arch() === 'arm64'
      ? 'arm64'
      : 'x64';

const ROOT = process.cwd();
const DIST = path.join(ROOT, 'dist');
const CACHE = path.join(ROOT, '.node-cache');
const NODE_DIR_NAME = `node-v${NODE_VERSION}-darwin-${arch}`;
const NODE_DIR = path.join(CACHE, NODE_DIR_NAME);
const NODE_BIN = path.join(NODE_DIR, 'bin', 'node');
const TARBALL = path.join(CACHE, `${NODE_DIR_NAME}.tar.gz`);

const ENTRY = path.join(ROOT, 'scripts', 'send-appsync-feed.cjs');
const BUNDLE = path.join(DIST, 'send-appsync-feed.bundle.cjs');
const SEA_CONFIG = path.join(DIST, 'sea-config.json');
const SEA_BLOB = path.join(DIST, 'send-appsync-feed.blob');
const OUTPUT = path.join(DIST, 'send-appsync-feed');

mkdirSync(DIST, { recursive: true });
mkdirSync(CACHE, { recursive: true });

if (!existsSync(NODE_BIN)) {
  const url = `https://nodejs.org/dist/v${NODE_VERSION}/${NODE_DIR_NAME}.tar.gz`;
  console.log(`Downloading official Node v${NODE_VERSION} (${arch})...`);
  execSync(`curl -fsSL -o ${JSON.stringify(TARBALL)} ${JSON.stringify(url)}`, {
    stdio: 'inherit',
  });
  execSync(`tar -xzf ${JSON.stringify(TARBALL)} -C ${JSON.stringify(CACHE)}`, {
    stdio: 'inherit',
  });
  rmSync(TARBALL, { force: true });
}

execSync(
  `npx --no-install esbuild ${JSON.stringify(ENTRY)} --bundle --platform=node --target=node20 --format=cjs --outfile=${JSON.stringify(BUNDLE)}`,
  { stdio: 'inherit' },
);

writeFileSync(
  SEA_CONFIG,
  JSON.stringify(
    {
      main: BUNDLE,
      output: SEA_BLOB,
      disableExperimentalSEAWarning: true,
    },
    null,
    2,
  ),
);

execSync(
  `${JSON.stringify(NODE_BIN)} --experimental-sea-config ${JSON.stringify(SEA_CONFIG)}`,
  { stdio: 'inherit' },
);

copyFileSync(NODE_BIN, OUTPUT);
execSync(`chmod +w ${JSON.stringify(OUTPUT)}`, { stdio: 'inherit' });
execSync(`codesign --remove-signature ${JSON.stringify(OUTPUT)}`, { stdio: 'inherit' });
execSync(
  `npx --no-install postject ${JSON.stringify(OUTPUT)} NODE_SEA_BLOB ${JSON.stringify(SEA_BLOB)} --sentinel-fuse NODE_SEA_FUSE_fce680ab2cc467b6e072b8b5df1996b2 --macho-segment-name NODE_SEA`,
  { stdio: 'inherit' },
);
execSync(`codesign --sign - ${JSON.stringify(OUTPUT)}`, { stdio: 'inherit' });

for (const tmp of [BUNDLE, SEA_CONFIG, SEA_BLOB]) {
  rmSync(tmp, { force: true });
}

console.log(`Single executable generated: ${OUTPUT}`);
