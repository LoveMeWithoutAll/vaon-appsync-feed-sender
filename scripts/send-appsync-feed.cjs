#!/usr/bin/env node
'use strict';

const { uuidV6 } = require('./uuid-v6.cjs');
const { buildMarketMidVariables } = require('./request-builders/market-mid-variables.cjs');
const { buildWeeklyConsumerInsightsVariables } = require('./request-builders/weekly-consumer-insights-variables.cjs');
const {
  APPSYNC_ENDPOINT,
  EPIC_USERNAME,
  getOpenIdTokenForDeveloperIdentity,
  sendRequest,
} = require('./api-request.cjs');
const { parseArgs, printHelp, resolveChoice } = require('./input-handler.cjs');

const REQUEST_CHOICES = [
  {
    value: '1',
    label: '장중 시황',
    buildVariables: buildMarketMidVariables,
  },
  {
    value: '2',
    label: '주간 소비자 인사이트',
    buildVariables: buildWeeklyConsumerInsightsVariables,
  },
];

const CREATE_FEED_MUTATION =
  'mutation CreateFeed($id: String, $feedType: String, $title: String, $titlePrefix: String, $data: String!, $createdAt: AWSDateTime, $messageId: String) { createFeed(id: $id, feedType: $feedType, title: $title, titlePrefix: $titlePrefix, data: $data, createdAt: $createdAt, messageId: $messageId) { id feed_type title title_prefix data created_at excluded_roles } }';

function buildPayload(choice, generated) {
  return {
    query: CREATE_FEED_MUTATION,
    variables: choice.buildVariables(generated),
  };
}

function createMessageId(date) {
  const y = date.getUTCFullYear();
  const m = String(date.getUTCMonth() + 1).padStart(2, '0');
  const d = String(date.getUTCDate()).padStart(2, '0');
  const hh = String(date.getUTCHours()).padStart(2, '0');
  const mm = String(date.getUTCMinutes()).padStart(2, '0');
  const ss = String(date.getUTCSeconds()).padStart(2, '0');

  return `${y}${m}${d}${hh}${mm}${ss}`;
}

async function main() {
  const options = parseArgs(process.argv.slice(2));
  if (options.help) {
    printHelp();
    return;
  }

  const choice = await resolveChoice(REQUEST_CHOICES, options.choice);
  const now = new Date();
  const generated = {
    id: uuidV6(),
    createdAt: now.toISOString(),
    messageId: createMessageId(now),
  };

  const payload = buildPayload(choice, generated);

  if (options.dryRun) {
    console.log(
      JSON.stringify(
        {
          dryRun: true,
          endpoint: APPSYNC_ENDPOINT,
          choice: {
            value: choice.value,
            label: choice.label,
          },
          generated,
          headers: {
            'Content-Type': 'application/json',
            Authorization: 'Bearer <token>',
            IdentityId: '<identityId>',
            'X-Aicel-Epic-Username': EPIC_USERNAME,
          },
          payload,
        },
        null,
        2,
      ),
    );
    return;
  }

  console.log('AWS CLI로 Cognito OpenID token과 IdentityId를 조회합니다...');
  const { token, identityId } = await getOpenIdTokenForDeveloperIdentity({
    profile: options.profile,
    region: options.region,
  });

  console.log(`AppSync로 ${choice.label} feed mutation을 전송합니다...`);
  const result = await sendRequest({ payload, token, identityId });

  console.log(
    JSON.stringify(
      {
        ok: true,
        status: result.status,
        choice: choice.label,
        id: generated.id,
        createdAt: generated.createdAt,
        messageId: generated.messageId,
        identityId,
        response: result.body,
      },
      null,
      2,
    ),
  );
}

main().catch((error) => {
  console.error(error instanceof Error ? error.message : error);
  process.exitCode = 1;
});
