#!/usr/bin/env node

import fs from 'node:fs/promises';

const files = process.argv.slice(2);

await Promise.all(
  files.map(async (file) => {
    try {
      await fs.unlink(file);
      console.log(`removed: ${file}`);
    } catch (error) {
      if (error.code !== 'ENOENT') {
        throw error;
      }
    }
  }),
);
