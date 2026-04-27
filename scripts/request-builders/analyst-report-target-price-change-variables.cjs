function buildAnalystReportTargetPriceChangeVariables({ id, createdAt, messageId }) {
  return {
    id,
    feedType: 'ANALYST_REPORT_TARGET_PRICE_CHANGE',
    title: '오늘의 목표주가 상향 하향 리포트',
    titlePrefix: '리서치 요약 test',
    data: JSON.stringify({
      upgradedReports: [
        {
          companyCode: 'A000660',
          companyName: 'SK하이닉스',
          reports: [
            {
              targetPrice: 820000.0,
              currency: 'KRW',
              priceChangeAmount: 141.1,
              companyInvestmentOpinion: 'STRONG_BUY',
              companyInvestmentOpinionChange: 'UPGRADE',
              reportId: '9c46526c-27db-4670-a067-0b99376e9910',
              reportTitle: '삭제 후 발간 테스트33',
              contributor: '삼성증권',
              pageCount: 4,
              analysts: ['김경빈'],
            },
          ],
        },
        {
          companyCode: 'A097950',
          companyName: 'CJ제일제당',
          reports: [
            {
              targetPrice: 90000.0,
              currency: 'KRW',
              priceChangeAmount: null,
              companyInvestmentOpinion: 'STRONG_BUY',
              companyInvestmentOpinionChange: 'UPGRADE',
              reportId: '3d78af09-1576-4f72-8b41-7f49d271b7ad',
              reportTitle: '삼양식품으로 변경',
              contributor: '키움증권',
              pageCount: 2,
              analysts: ['김도현'],
            },
          ],
        },
      ],
      downgradedReports: [
        {
          companyCode: 'A005930',
          companyName: '삼성전자',
          reports: [
            {
              targetPrice: 140000.0,
              currency: 'KRW',
              priceChangeAmount: 66.7,
              companyInvestmentOpinion: 'SELL',
              companyInvestmentOpinionChange: 'DOWNGRADE',
              reportId: 'af61d824-9b55-4e8f-bf7e-4d9d81d5b7d8',
              reportTitle: '발간 후 삭제 테스트22',
              contributor: '하나증권',
              pageCount: 7,
              analysts: ['김근아', '김두언'],
            },
          ],
        },
      ],
    }),
    createdAt,
    messageId,
  };
}
module.exports = { buildAnalystReportTargetPriceChangeVariables };
