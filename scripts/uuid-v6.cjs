const { randomBytes } = require('node:crypto');

const GREGORIAN_OFFSET = 0x01b21dd213814000n;
const NANOSECONDS_PER_MS = 10000n;
const MAX_SEQUENCE = 0xffffn;

let lastTimestamp = 0n;
let sequence = 0n;

function toHex(value, width) {
  return value.toString(16).padStart(width, '0');
}

function nextSequence(timestamp) {
  if (timestamp === lastTimestamp) {
    sequence = (sequence + 1n) & MAX_SEQUENCE;
  } else {
    lastTimestamp = timestamp;
    sequence = BigInt(randomBytes(2).readUInt16BE(0));
  }
  return sequence;
}

function generateNodeId() {
  return randomBytes(6).toString('hex');
}

function generateTimeComponent() {
  return BigInt(Date.now()) * NANOSECONDS_PER_MS + GREGORIAN_OFFSET;
}

function uuidV6() {
  const timestamp = generateTimeComponent();
  const seq = nextSequence(timestamp);
  const hexTime = toHex(timestamp, 16);

  const timeHigh = hexTime.slice(0, 8);
  const timeMid = hexTime.slice(8, 12);
  const timeLow = hexTime.slice(12, 16);
  const versionedTimeLow = toHex((BigInt('0x' + timeLow) & 0x0fffn) | 0x6000n, 4);
  const clockSeq = toHex((seq & 0x3fffn) | 0x8000n, 4);
  const node = generateNodeId();

  return `${timeHigh}-${timeMid}-${versionedTimeLow}-${clockSeq}-${node}`;
}

module.exports = { uuidV6 };
