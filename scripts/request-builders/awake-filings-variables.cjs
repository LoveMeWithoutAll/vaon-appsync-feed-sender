function buildAwakeFilingsVariables({ id, createdAt, messageId }) {
  return {
    id,
    feedType: 'AWAKE_FILINGS',
    title: '현대건설, 연결재무제표기준영업(잠정)실적(공정공시)',
    titlePrefix: '공시 test',
    data: JSON.stringify({
      url: 'https://dart.fss.or.kr/dsaf001/main.do?rcpNo=20260428800324',
      contents:
        '매출액 : 62,813억(예상치 : 67,699억/ -7%)\n' +
        '영업익 : 1,809억(예상치 : 1,670억/ +8%)\n' +
        '순이익 : 1,735억(예상치 : 1,480억+/ 17%)\n' +
        '\n' +
        '**최근 실적 추이**\n' +
        '2026.1Q 62,813억/ 1,809억/ 1,735억\n' +
        '2025.4Q 80,601억/ 1,188억/ 1,659억\n' +
        '2025.3Q 78,265억/ 1,035억/ 678억\n' +
        '2025.2Q 77,207억/ 2,170억/ 1,586억\n' +
        '2025.1Q 74,556억/ 2,137억/ 1,667억',
      companies: [
        {
          companyCode: '000720',
          companyName: '현대건설',
        },
      ],
    }),
    createdAt,
    messageId,
  };
}

module.exports = { buildAwakeFilingsVariables };
