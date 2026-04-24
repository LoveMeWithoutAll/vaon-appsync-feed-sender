#!/usr/bin/env node

import { randomInt } from 'node:crypto';
import { v6 as uuidv6 } from 'uuid';
import { buildMarketMidVariables } from './request-builders/market-mid-variables.mjs';
import { buildWeeklyConsumerInsightsVariables } from './request-builders/weekly-consumer-insights-variables.mjs';
import {
  APPSYNC_ENDPOINT,
  EPIC_USERNAME,
  getOpenIdTokenForDeveloperIdentity,
  sendRequest,
} from './api-request.mjs';
import { parseArgs, printHelp, resolveChoice } from './input-handler.mjs';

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
  const yyyymmdd = date.toISOString().slice(0, 10).replaceAll('-', '');
  const timeSeed = date.getTime() % 1_000_000;
  const randomSeed = randomInt(0, 1_000_000);
  const suffix = String((timeSeed + randomSeed) % 1_000_000).padStart(6, '0');
  return `${yyyymmdd}${suffix}`;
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
    id: uuidv6(),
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
