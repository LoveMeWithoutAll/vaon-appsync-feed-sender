const readline = require('node:readline');
const { stdin: input, stdout: output } = require('node:process');

const DEFAULT_AWS_REGION = 'ap-northeast-2';

function printHelp() {
  console.log(`Usage: npm run send -- [options]

Options:
  -c, --choice <1|2>    Request body choice
      --profile <name>  AWS CLI profile name
      --region <name>   AWS region. Default: ${DEFAULT_AWS_REGION}
      --dry-run         Print generated request without sending it
  -h, --help            Show this help

Interactive mode:
  요청은 전송 후 계속 반복할 수 있습니다.
  - 엔터 또는 y: 계속 전송
  - n/q/quit/exit: 종료
`);
}

function parseArgs(argv) {
  const options = {
    choice: undefined,
    dryRun: false,
    profile: undefined,
    region: DEFAULT_AWS_REGION,
    help: false,
  };

  for (let index = 0; index < argv.length; index += 1) {
    const arg = argv[index];

    if (arg === '--dry-run') {
      options.dryRun = true;
      continue;
    }

    if (arg === '--choice' || arg === '-c') {
      options.choice = argv[index + 1];
      index += 1;
      continue;
    }

    if (arg.startsWith('--choice=')) {
      options.choice = arg.slice('--choice='.length);
      continue;
    }

    if (arg === '--profile') {
      options.profile = argv[index + 1];
      index += 1;
      continue;
    }

    if (arg.startsWith('--profile=')) {
      options.profile = arg.slice('--profile='.length);
      continue;
    }

    if (arg === '--region') {
      options.region = argv[index + 1];
      index += 1;
      continue;
    }

    if (arg.startsWith('--region=')) {
      options.region = arg.slice('--region='.length);
      continue;
    }

    if (arg === '--help' || arg === '-h') {
      options.help = true;
      continue;
    }

    throw new Error(`Unknown argument: ${arg}`);
  }

  return options;
}

function createReadlineInterface() {
  return readline.createInterface({ input, output });
}

async function askQuestion(rl, text) {
  return new Promise((resolve) => {
    rl.question(text, (answer) => {
      resolve(answer);
    });
  });
}

function closeReadlineInterface(rl) {
  rl.close();
}

async function resolveChoice(requestChoices, initialChoice, rl) {
  if (initialChoice) {
    const choice = requestChoices.find((item) => item.value === initialChoice);
    if (!choice) {
      throw new Error(`Invalid choice "${initialChoice}".`);
    }
    return choice;
  }

  if (!rl) {
    throw new Error('resolveChoice(): readline interface is required for interactive mode.');
  }

  console.log('전송할 request body를 선택하세요.');
  for (const choice of requestChoices) {
    console.log(`${choice.value}. ${choice.label}`);
  }

  const answer = (await askQuestion(rl, `선택 [${requestChoices.map((c) => c.value).join('/')}]: `)).trim();
  const choice = requestChoices.find((item) => item.value === answer);
  if (!choice) {
    throw new Error(
      `Invalid choice "${answer}". Use one of: ${requestChoices.map((c) => c.value).join(', ')}.`,
    );
  }

  return choice;
}

module.exports = {
  DEFAULT_AWS_REGION,
  printHelp,
  parseArgs,
  createReadlineInterface,
  closeReadlineInterface,
  askQuestion,
  resolveChoice,
};
