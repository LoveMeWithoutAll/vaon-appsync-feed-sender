import { execFile } from 'node:child_process';
import { promisify } from 'node:util';

const execFileAsync = promisify(execFile);

export const APPSYNC_ENDPOINT =
  'https://vhgvnaipubhgpjzstp63nbbbie.appsync-api.ap-northeast-2.amazonaws.com/graphql';
const IDENTITY_POOL_ID = 'ap-northeast-2:8e12a81b-45f6-49a1-aafb-4dd3e625c924';
const DEVELOPER_LOGIN = 'vaon-appsync-dispatcher=vaon-feeds-v1-appsync-dispatcher';
export const EPIC_USERNAME = 'epic-appsync-dispatcher';

export async function getOpenIdTokenForDeveloperIdentity({ profile, region }) {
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

export async function sendRequest({ payload, token, identityId, endpoint = APPSYNC_ENDPOINT }) {
  const response = await fetch(endpoint, {
    method: 'POST',
    headers: {
      'Content-Type': 'application/json',
      Authorization: `Bearer ${token}`,
      IdentityId: identityId,
      'X-Aicel-Epic-Username': EPIC_USERNAME,
    },
    body: JSON.stringify(payload),
  });

  const responseText = await response.text();
  const responseBody = parseJsonIfPossible(responseText);

  if (!response.ok) {
    const bodyText =
      typeof responseBody === 'string' ? responseBody : JSON.stringify(responseBody, null, 2);
    throw new Error(`HTTP ${response.status} ${response.statusText}\n${bodyText}`);
  }

  if (responseBody?.errors?.length) {
    throw new Error(`GraphQL errors:\n${JSON.stringify(responseBody.errors, null, 2)}`);
  }

  return {
    status: response.status,
    body: responseBody,
  };
}

function parseJsonIfPossible(text) {
  try {
    return JSON.parse(text);
  } catch {
    return text;
  }
}
