const { execFile } = require('node:child_process');
const { promisify } = require('node:util');
const https = require('node:https');
const { URL } = require('node:url');

const execFileAsync = promisify(execFile);

const APPSYNC_ENDPOINT =
  'https://vhgvnaipubhgpjzstp63nbbbie.appsync-api.ap-northeast-2.amazonaws.com/graphql';
const IDENTITY_POOL_ID = 'ap-northeast-2:8e12a81b-45f6-49a1-aafb-4dd3e625c924';
const DEVELOPER_LOGIN = 'vaon-appsync-dispatcher=vaon-feeds-v1-appsync-dispatcher';
const EPIC_USERNAME = 'epic-appsync-dispatcher';

class AppSyncRequestError extends Error {
  constructor(message, options = {}) {
    super(message);
    this.name = 'AppSyncRequestError';
    this.statusCode = options.statusCode;
    this.statusMessage = options.statusMessage;
    this.body = options.body;
    this.parsedBody = options.parsedBody;
  }
}

async function getOpenIdTokenForDeveloperIdentity({ profile, region }) {
  const args = [
    'cognito-identity',
    'get-open-id-token-for-developer-identity',
    '--region',
    region,
    '--identity-pool-id',
    IDENTITY_POOL_ID,
    '--logins',
    DEVELOPER_LOGIN,
    '--output',
    'json',
  ];

  if (profile) {
    args.push('--profile', profile);
  }

  const { stdout } = await execFileAsync('aws', args, {
    maxBuffer: 1024 * 1024 * 10,
  });
  const result = JSON.parse(stdout);

  if (!result.Token || !result.IdentityId) {
    throw new Error(`AWS CLI response did not include Token and IdentityId: ${stdout}`);
  }

  return {
    token: result.Token,
    identityId: result.IdentityId,
  };
}

async function sendRequest({ payload, token, identityId, endpoint = APPSYNC_ENDPOINT }) {
  const url = new URL(endpoint);
  const requestBody = JSON.stringify(payload);

  const responseText = await new Promise((resolve, reject) => {
    const request = https.request(
      {
        method: 'POST',
        protocol: url.protocol,
        hostname: url.hostname,
        port: url.port,
        path: `${url.pathname}${url.search}`,
        headers: {
          'Content-Type': 'application/json',
          Authorization: `Bearer ${token}`,
          IdentityId: identityId,
          'X-Aicel-Epic-Username': EPIC_USERNAME,
          'Content-Length': Buffer.byteLength(requestBody),
        },
      },
      (response) => {
        let body = '';
        response.on('data', (chunk) => {
          body += chunk;
        });
        response.on('end', () => {
          resolve({
            statusCode: response.statusCode || 0,
            statusMessage: response.statusMessage || '',
            body,
          });
        });
      },
    );

    request.on('error', reject);
    request.write(requestBody);
    request.end();
  });

  const parsedBody = parseJsonIfPossible(responseText.body);

  if (responseText.statusCode < 200 || responseText.statusCode >= 300) {
    const bodyText =
      typeof parsedBody === 'string' ? responseText.body : JSON.stringify(parsedBody, null, 2);
    throw new AppSyncRequestError(
      `HTTP ${responseText.statusCode} ${responseText.statusMessage}\n${bodyText}`,
      {
        statusCode: responseText.statusCode,
        statusMessage: responseText.statusMessage,
        body: responseText.body,
        parsedBody,
      },
    );
  }

  if (parsedBody && parsedBody.errors && parsedBody.errors.length) {
    const message = `GraphQL errors:\n${JSON.stringify(parsedBody.errors, null, 2)}`;
    throw new AppSyncRequestError(message, {
      statusCode: 200,
      statusMessage: responseText.statusMessage,
      body: responseText.body,
      parsedBody,
    });
  }

  return {
    status: responseText.statusCode,
    body: parsedBody,
  };
}

function parseJsonIfPossible(text) {
  try {
    return JSON.parse(text);
  } catch {
    return text;
  }
}

module.exports = {
  APPSYNC_ENDPOINT,
  EPIC_USERNAME,
  AppSyncRequestError,
  getOpenIdTokenForDeveloperIdentity,
  sendRequest,
};
