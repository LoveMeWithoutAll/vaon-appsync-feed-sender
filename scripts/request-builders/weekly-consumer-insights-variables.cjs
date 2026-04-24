function buildWeeklyConsumerInsightsVariables({ id, createdAt, messageId }) {
  return {
    id,
    feedType: 'WEEKLY_CONSUMER_INSIGHTS',
    title: '2025년 12월 3주차',
    titlePrefix: 'epic Weekly Consumer Insights test',
    data: JSON.stringify({
      summary: '오로라, 뷰티셀렉션 관심도 증가 중',
      globalSearchTrend: {
        risingKeywords: [
          { keyword: 'samjin amook', company: '삼진식품' },
          { keyword: 'blue archive', company: '넥슨게임즈' },
          { keyword: 'goover', company: '솔트룩스' },
          { keyword: 'cgv', company: 'CJ CGV' },
          { keyword: 'kooksoondang', company: '국순당' },
        ],
        fallingKeywords: [
          { keyword: 'cravity', company: '카카오' },
          { keyword: 'k808', company: '현대로템' },
          { keyword: 'soop live', company: 'SOOP' },
          { keyword: 'aespa', company: '에스엠' },
          { keyword: 'nexz', company: 'JYP Ent.' },
        ],
      },
      naverSearchTrend: {
        risingKeywords: [
          { keyword: '울트라베라', company: '하이로닉' },
          { keyword: '제주드림타워', company: '롯데관광개발' },
          { keyword: 'SLL', company: '콘텐트리중앙' },
          { keyword: '코딩스토리', company: '로보로보' },
          { keyword: '리얼베이스', company: '흥국에프엔비' },
        ],
        fallingKeywords: [
          { keyword: '시프트G', company: '삼성물산' },
          { keyword: '리네이처', company: '쿠쿠홈시스' },
          { keyword: '엘라비에', company: '휴메딕스' },
          { keyword: '누즈', company: '아이패밀리에스씨' },
          { keyword: '소녀시대', company: '에스엠' },
        ],
      },
      vaonTrends: {
        risingKeywords: [
          { keyword: 'palm pals', company: '오로라' },
          { keyword: 'biodance', company: '뷰티셀렉션' },
          { keyword: 'shin ramyun', company: '농심' },
          { keyword: 'lg dryer', company: 'LG전자' },
          { keyword: 'black desert', company: '펄어비스' },
          { keyword: '후레쉬베리', company: '오리온' },
          { keyword: '다모케어정', company: '이노진' },
          { keyword: '무툰', company: '핑거스토리' },
          { keyword: '제주드림타워', company: '롯데관광개발' },
          { keyword: '스마트베어', company: '예림당' },
          { keyword: 'KT알파쇼핑', company: '케이티알파' },
          { keyword: 'SLL', company: '콘텐트리중앙' },
          { keyword: '엑소', company: '에스엠' },
          { keyword: '마이리틀타이거', company: '삼성출판사' },
          { keyword: '울트라베라', company: '하이로닉' },
          { keyword: '올리지오', company: '올리지오' },
        ],
        newsBrandKeywords: [
          { keyword: 'melona', company: '빙그레' },
          { keyword: 'the hyundai', company: '현대백화점' },
          { keyword: 'pubg', company: '크래프톤' },
          { keyword: 'exynos 2600', company: '삼성전자' },
          { keyword: 'lg sound suite', company: 'LG전자' },
        ],
      },
      reportFileUrl:
        'https://vaon-ai.aiceltech-corp.com/reports/weekly_consumer_insights/2025/12-22/epic_CI_weekly_20251222-1766380172660.pdf',
    }),
    createdAt,
    messageId,
  };
}
module.exports = { buildWeeklyConsumerInsightsVariables };
