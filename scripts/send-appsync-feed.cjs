#!/usr/bin/env node
'use strict';

const { uuidV6 } = require('./uuid-v6.cjs');
const { buildMarketMidVariables } = require('./request-builders/market-mid-variables.cjs');
const { buildAnalystReportTargetPriceChangeVariables } = require('./request-builders/analyst-report-target-price-change-variables.cjs');
const { buildAnalystReportIndepthVariables } = require('./request-builders/analyst-report-indepth-variables.cjs');
const { buildAwakeFilingsVariables } = require('./request-builders/awake-filings-variables.cjs');
const { buildMarketCloseVariables } = require('./request-builders/market-close-variables.cjs');
const {
  APPSYNC_ENDPOINT,
  EPIC_USERNAME,
  AppSyncRequestError,
  getOpenIdTokenForDeveloperIdentity,
  sendRequest,
} = require('./api-request.cjs');
const {
  parseArgs,
  printHelp,
  resolveChoice,
  createReadlineInterface,
  askQuestion,
  closeReadlineInterface,
} = require('./input-handler.cjs');

const REQUEST_CHOICES = [
  {
    value: '1',
    label: '장중 시황',
    buildVariables: buildMarketMidVariables,
  },
  {
    value: '2',
    label: '목표주가 상향 하향 리포트',
    buildVariables: buildAnalystReportTargetPriceChangeVariables,
  },
  {
    value: '3',
    label: '오늘의 인뎁스 리포트',
    buildVariables: buildAnalystReportIndepthVariables,
  },
  {
    value: '4',
    label: '공시',
    buildVariables: buildAwakeFilingsVariables,
  },
  {
    value: '5',
    label: '장마감 시황',
    buildVariables: buildMarketCloseVariables,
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

function createGeneratedVariables() {
  const now = new Date();
  return {
    id: uuidV6(),
    createdAt: now.toISOString(),
    messageId: createMessageId(now),
  };
}

function isAuthError(error) {
  if (error instanceof AppSyncRequestError) {
    const status = error.statusCode;
    if (status === 401 || status === 403) {
      return true;
    }
  }

  const parsed = error && typeof error === 'object' ? error.parsedBody : undefined;
  const text = typeof parsed === 'string' ? parsed.toLowerCase() : '';
  const graphErrors = Array.isArray(parsed?.errors)
    ? parsed.errors
        .map((item) => `${item.message || ''} ${item.errorType || ''}`.toLowerCase())
        .join(' ')
    : '';
  const combined = `${text} ${graphErrors}`;

  return /unauthorized|expired|invalid token|token expired|forbidden/i.test(combined);
}

async function getFreshAuth(options) {
  const { token, identityId } = await getOpenIdTokenForDeveloperIdentity({
    profile: options.profile,
    region: options.region,
  });
  return { token, identityId };
}

async function askContinue(rl) {
  while (true) {
    const answer = (await askQuestion(rl, '\n다음 메시지를 계속 전송할까요? (y:계속, n/quit/q:종료, 엔터:계속): ')).trim().toLowerCase();

    if (!answer || answer === 'y' || answer === 'yes' || answer === '진행') {
      return true;
    }

    if (answer === 'n' || answer === 'no' || answer === 'q' || answer === 'quit' || answer === 'exit') {
      return false;
    }

    console.log('유효하지 않은 입력입니다. y, n, q, 또는 엔터만 사용하세요.');
  }
}

async function main() {
  const options = parseArgs(process.argv.slice(2));
  if (options.help) {
    printHelp();
    return;
  }

  const rl = createReadlineInterface();

  if (options.dryRun) {
    const choice = await resolveChoice(REQUEST_CHOICES, options.choice, rl);
    const generated = createGeneratedVariables();
    const payload = buildPayload(choice, generated);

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
    return closeReadlineInterface(rl);
  }

  try {
    console.log('AWS CLI로 Cognito OpenID token과 IdentityId를 조회합니다...');
    let { token, identityId } = await getFreshAuth(options);

    const fixedChoice = options.choice
      ? await resolveChoice(REQUEST_CHOICES, options.choice)
      : undefined;

    while (true) {
      const choice = fixedChoice || (await resolveChoice(REQUEST_CHOICES, undefined, rl));
      const generated = createGeneratedVariables();
      const payload = buildPayload(choice, generated);
      let result;

      console.log(`AppSync로 ${choice.label} feed mutation을 전송합니다...`);
      try {
        result = await sendRequest({ payload, token, identityId });
      } catch (error) {
        if (isAuthError(error)) {
          ({ token, identityId } = await getFreshAuth(options));
          const retried = await sendRequest({ payload, token, identityId });
          console.log(
            JSON.stringify(
              {
                ok: true,
                status: retried.status,
                choice: choice.label,
                id: generated.id,
                createdAt: generated.createdAt,
                messageId: generated.messageId,
                identityId,
                response: retried.body,
                retriedAfterAuthRefresh: true,
              },
              null,
              2,
            ),
          );
          const continueLoop = await askContinue(rl);
          if (!continueLoop) {
            break;
          }
          continue;
        }

        throw error;
      }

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

      const continueLoop = await askContinue(rl);
      if (!continueLoop) {
        break;
      }
    }
  } finally {
    closeReadlineInterface(rl);
  }
}

main().catch((error) => {
  console.error(error instanceof Error ? error.message : error);
  process.exitCode = 1;
});
