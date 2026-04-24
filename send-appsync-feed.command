#!/usr/bin/env bash

set -euo pipefail

ENDPOINT='https://vhgvnaipubhgpjzstp63nbbbie.appsync-api.ap-northeast-2.amazonaws.com/graphql'
IDENTITY_POOL_ID='ap-northeast-2:8e12a81b-45f6-49a1-aafb-4dd3e625c924'
DEVELOPER_LOGIN='vaon-appsync-dispatcher=vaon-feeds-v1-appsync-dispatcher'
EPIC_USERNAME='epic-appsync-dispatcher'
REGION='ap-northeast-2'

usage() {
  cat <<'EOF'
Usage: ./send-appsync-feed.command --choice <1|2> [options]

Options:
  -c, --choice <1|2>    Request body choice
      --profile <name>  AWS CLI profile name
      --region <name>   AWS region. Default: ap-northeast-2
      --dry-run         Print generated request without sending it
  -h, --help            Show this help

선택지:
1. 장중 시황
2. 주간 소비자 인사이트
EOF
}

if ! command -v aws >/dev/null 2>&1; then
  echo "AWS CLI가 필요합니다."
  exit 1
fi

if ! command -v curl >/dev/null 2>&1; then
  echo "curl이 필요합니다."
  exit 1
fi

template_query() {
  cat <<'EOF'
mutation CreateFeed($id: String, $feedType: String, $title: String, $titlePrefix: String, $data: String!, $createdAt: AWSDateTime, $messageId: String) { createFeed(id: $id, feedType: $feedType, title: $title, titlePrefix: $titlePrefix, data: $data, createdAt: $createdAt, messageId: $messageId) { id feed_type title title_prefix data created_at excluded_roles } }
EOF
}

build_market_mid_data() {
  cat <<'EOF'
{"summary":"코스피 1.16% 상승… 기관 순매수 지속, 반도체·이차전지 강세 속 외국인 매도 확대\n기관 매수세 지속… 외국인 차익 실현 확대\n오후 12시 기준, 한국 증시는 기관의 대규모 순매수세에 힘입어 상승세를 이어가고 있습니다.\n코스피는 1.16% 상승한 5,439.74, 코스닥은 1.06% 하락한 1,052.45에 거래되고 있습니다.\n삼성전자 1분기 실적 발표(7일)를 앞두고 반도체 업종이 강세를 보이는 가운데, 이차전지재료및장비 업종도 높은 상승률을 기록하며 지수 상승을 견인하고 있습니다.\n다만 장중 5,505.61까지 올랐던 코스피는 외국인의 차익 실현 매도가 확대되며 상승폭이 축소되었고, 코스닥은 제약바이오 업종 급락으로 하락폭이 확대되었습니다.\n코스피 | 5,440선 유지… 외국인 매도에 상승폭 축소\n코스피는 장 초반 5,423.35에서 출발한 후 오전 9시 11분경 5,493.78까지 상승하며 2%대 오름세를 기록했습니다.\n이후 기관의 대규모 순매수세가 유입되며 오전 11시 23분경 5,505.61까지 상승했으나, 외국인의 차익 실현 매도가 본격화되며 상승폭이 빠르게 축소되었습니다.\n오후 12시 기준, 코스피는 전일 대비 62.44포인트(1.16%) 상승한 5,439.74를 기록 중입니다.\n기관이 1조 256억 원을 순매수하며 지수를 떠받치고 있으나, 외국인은 750억 원을 순매도하며 차익 실현에 나서고 있고, 개인도 1조 1,190억 원을 순매도하고 있습니다.\n업종별로는 반도체(+2.67%)가 삼성전자(+3.57%), SK하이닉스(+1.26%)의 강세로 시장을 견인하고 있으며, 이차전지재료및장비(+2.99%)도 LG에너지솔루션(+3.51%)의 상승에 힘입어 강세를 유지하고 있습니다.\n반면 항공기제작및방위산업(-2.92%)은 한화에어로스페이스(-2.48%)의 약세로 하락했습니다.\n코스닥 | 제약바이오 급락에 1.06% 하락\n코스닥은 장 초반 1,068.33에서 출발한 후 오전 9시 14분경 1,077.04까지 상승했으나, 이후 제약바이오 업종의 급락으로 하락 전환했습니다.\n오전 10시 이후 기관과 외국인의 매도세가 확대되며 낙폭이 커졌고, 오전 10시 58분경 1,049.4까지 밀리기도 했습니다.\n오후 12시 기준, 코스닥은 전일 대비 11.3포인트(1.06%) 하락한 1,052.45를 기록하고 있습니다.\n개인이 2,597억 원을 순매수하며 지수 방어에 나서고 있으나, 기관과 외국인은 각각 1,260억 원, 1,422억 원을 순매도하며 매도 우위를 보이고 있습니다.\n업종별로는 이차전지재료및장비(+1.88%)가 에코프로(+1.41%), 에코프로비엠(+3.43%)의 강세로 상승세를 유지하고 있으나, 제약바이오(-1.78%) 업종이 급락하며 지수 하락을 주도하고 있습니다.\n의료기기(-2.91%) 업종도 약세를 보이며 지수 부담으로 작용하고 있습니다.\n에너지·이차전지 강세, 상사·의료서비스 급락\n현재 국내 시장에서의 업종별 흐름을 살펴보겠습니다.\n오후 12시 기준, 에너지(+2.88%) 업종이 중동 전쟁 장기화에 따른 유가 급등 수혜로 가장 높은 상승률을 기록하고 있습니다.\n이차전지재료및장비 업종은 코스피 +2.71%, 코스닥 +1.88%를 기록하며 LG에너지솔루션(+3.51%), 에코프로(+1.41%), 에코프로비엠(+3.43%) 등이 강세를 보이고 있습니다.\n반도체(+2.5%) 업종은 삼성전자 1분기 실적 발표 기대감에 힘입어 삼성전자(+3.57%), SK하이닉스(+1.26%)의 상승세로 강세를 유지하고 있습니다.\n건설(+2.14%), 화학(+1.99%) 업종도 높은 상승률을 보이고 있습니다.\n반면, 상사(-5.55%) 업종이 가장 큰 폭의 하락세를 나타내고 있으며, 의료서비스(-3.08%), 태양광(-3.03%), 항공기제작및방위산업(-2.95%), 자동차기타(-2.79%) 업종도 약세를 보이고 있습니다.\n외국인 차익 실현 확대… 삼성전자 실적·트럼프 협상 시한 주목\n코스피는 장중 5,505.61까지 상승했으나 외국인의 차익 실현 매도가 확대되며 오후 12시 기준 5,439.74로 상승폭이 축소되었습니다.\n기관 투자자는 1조 256억 원을 순매수하며 지수를 떠받치고 있으나, 외국인과 개인의 대규모 순매도가 상승세를 제한하고 있습니다.\n반도체 업종은 삼성전자 1분기 실적 발표(7일)를 앞두고 기대감이 반영되며 +2.67%의 강세를 보이고 있으며, 이차전지재료및장비 업종도 LG에너지솔루션을 중심으로 높은 상승률을 기록하고 있습니다.\n다만 코스닥은 제약바이오 업종의 급락(-1.78%)으로 1.06% 하락하며 양 시장 간 괴리가 확대되고 있습니다.\n이번 주 한국 증시는 삼성전자 1분기 잠정 실적 발표(7일), 트럼프 대통령의 이란 협상 시한(8일 오전 9시), 미국 3월 CPI 발표(10일), 한국은행 금융통화위원회(10일) 등 주요 이벤트가 집중되며 높은 변동성이 예상됩니다.\n삼성전자 실적이 증권가 컨센서스(영업이익 40조~50조 원)를 충족할 경우 반도체 및 IT 섹터 전반에 긍정적 영향을 미칠 것이나, 실망스러운 결과 시 외국인 수급 악화로 이어질 가능성이 있습니다.\n트럼프-이란 협상 타결 여부는 중동 리스크 해소와 유가 안정화의 분수령이 될 것이며, 협상 결렬 시 에너지 비용 급등으로 한국 제조업 원가 부담이 가중될 수 있으나, 타결 시 반등 모멘텀으로 작용할 수 있습니다.\n미국 3월 CPI가 블룸버그 컨센서스(3.4%)를 상회할 경우 스태그플레이션 우려 확대로 글로벌 증시 조정 압력이 커질 수 있으며, 한국은행의 통화정책 메시지도 시장 심리에 영향을 줄 전망입니다.\n단기적으로는 외국인 매도세 지속 여부와 삼성전자 실적 발표가 시장 방향성을 결정하는 핵심 변수로 작용할 것이며, 중동 리스크 완화와 삼성전자 실적 호조 시 코스피 5,500선 재돌파 가능성도 열려 있으나, 신중한 접근이 필요한 시점입니다.","preface":null,"summaries":[{"title":"기관 매수세 지속… 외국인 차익 실현 확대","body":"오후 12시 기준, 한국 증시는 기관의 대규모 순매수세에 힘입어 상승세를 이어가고 있습니다.\n코스피는 1.16% 상승한 5,439.74, 코스닥은 1.06% 하락한 1,052.45에 거래되고 있습니다.\n삼성전자 1분기 실적 발표(7일)를 앞두고 반도체 업종이 강세를 보이는 가운데, 이차전지재료및장비 업종도 높은 상승률을 기록하며 지수 상승을 견인하고 있습니다.\n다만 장중 5,505.61까지 올랐던 코스피는 외국인의 차익 실현 매도가 확대되며 상승폭이 축소되었고, 코스닥은 제약바이오 업종 급락으로 하락폭이 확대되었습니다.","tag":{"type":"overview","additionalTypeInfo":null}},{"title":"코스피 | 5,440선 유지… 외국인 매도에 상승폭 축소","body":"코스피는 장 초반 5,423.35에서 출발한 후 오전 9시 11분경 5,493.78까지 상승하며 2%대 오름세를 기록했습니다.\n이후 기관의 대규모 순매수세가 유입되며 오전 11시 23분경 5,505.61까지 상승했으나, 외국인의 차익 실현 매도가 본격화되며 상승폭이 빠르게 축소되었습니다.\n오후 12시 기준, 코스피는 전일 대비 62.44포인트(1.16%) 상승한 5,439.74를 기록 중입니다.\n기관이 1조 256억 원을 순매수하며 지수를 떠받치고 있으나, 외국인은 750억 원을 순매도하며 차익 실현에 나서고 있고, 개인도 1조 1,190억 원을 순매도하고 있습니다.\n업종별로는 반도체(+2.67%)가 삼성전자(+3.57%), SK하이닉스(+1.26%)의 강세로 시장을 견인하고 있으며, 이차전지재료및장비(+2.99%)도 LG에너지솔루션(+3.51%)의 상승에 힘입어 강세를 유지하고 있습니다.\n반면 항공기제작및방위산업(-2.92%)은 한화에어로스페이스(-2.48%)의 약세로 하락했습니다.","tag":{"type":"kospi","additionalTypeInfo":1.16}},{"title":"코스닥 | 제약바이오 급락에 1.06% 하락","body":"코스닥은 장 초반 1,068.33에서 출발한 후 오전 9시 14분경 1,077.04까지 상승했으나, 이후 제약바이오 업종의 급락으로 하락 전환했습니다.\n오전 10시 이후 기관과 외국인의 매도세가 확대되며 낙폭이 커졌고, 오전 10시 58분경 1,049.4까지 밀리기도 했습니다.\n오후 12시 기준, 코스닥은 전일 대비 11.3포인트(1.06%) 하락한 1,052.45를 기록하고 있습니다.\n개인이 2,597억 원을 순매수하며 지수 방어에 나서고 있으나, 기관과 외국인은 각각 1,260억 원, 1,422억 원을 순매도하며 매도 우위를 보이고 있습니다.\n업종별로는 이차전지재료및장비(+1.88%)가 에코프로(+1.41%), 에코프로비엠(+3.43%)의 강세로 상승세를 유지하고 있으나, 제약바이오(-1.78%) 업종이 급락하며 지수 하락을 주도하고 있습니다.\n의료기기(-2.91%) 업종도 약세를 보이며 지수 부담으로 작용하고 있습니다.","tag":{"type":"kosdaq","additionalTypeInfo":-1.06}},{"title":"에너지·이차전지 강세, 상사·의료서비스 급락","body":"현재 국내 시장에서의 업종별 흐름을 살펴보겠습니다.\n오후 12시 기준, 에너지(+2.88%) 업종이 중동 전쟁 장기화에 따른 유가 급등 수혜로 가장 높은 상승률을 기록하고 있습니다.\n이차전지재료및장비 업종은 코스피 +2.71%, 코스닥 +1.88%를 기록하며 LG에너지솔루션(+3.51%), 에코프로(+1.41%), 에코프로비엠(+3.43%) 등이 강세를 보이고 있습니다.\n반도체(+2.5%) 업종은 삼성전자 1분기 실적 발표 기대감에 힘입어 삼성전자(+3.57%), SK하이닉스(+1.26%)의 상승세로 강세를 유지하고 있습니다.\n건설(+2.14%), 화학(+1.99%) 업종도 높은 상승률을 보이고 있습니다.\n반면, 상사(-5.55%) 업종이 가장 큰 폭의 하락세를 나타내고 있으며, 의료서비스(-3.08%), 태양광(-3.03%), 항공기제작및방위산업(-2.95%), 자동차기타(-2.79%) 업종도 약세를 보이고 있습니다.","tag":{"type":"sector","additionalTypeInfo":null}},{"title":"외국인 차익 실현 확대… 삼성전자 실적·트럼프 협상 시한 주목","body":"코스피는 장중 5,505.61까지 상승했으나 외국인의 차익 실현 매도가 확대되며 오후 12시 기준 5,439.74로 상승폭이 축소되었습니다.\n기관 투자자는 1조 256억 원을 순매수하며 지수를 떠받치고 있으나, 외국인과 개인의 대규모 순매도가 상승세를 제한하고 있습니다.\n반도체 업종은 삼성전자 1분기 실적 발표(7일)를 앞두고 기대감이 반영되며 +2.67%의 강세를 보이고 있으며, 이차전지재료및장비 업종도 LG에너지솔루션을 중심으로 높은 상승률을 기록하고 있습니다.\n다만 코스닥은 제약바이오 업종의 급락(-1.78%)으로 1.06% 하락하며 양 시장 간 괴리가 확대되고 있습니다.\n이번 주 한국 증시는 삼성전자 1분기 잠정 실적 발표(7일), 트럼프 대통령의 이란 협상 시한(8일 오전 9시), 미국 3월 CPI 발표(10일), 한국은행 금융통화위원회(10일) 등 주요 이벤트가 집중되며 높은 변동성이 예상됩니다.\n삼성전자 실적이 증권가 컨센서스(영업이익 40조~50조 원)를 충족할 경우 반도체 및 IT 섹터 전반에 긍정적 영향을 미칠 것이나, 실망스러운 결과 시 외국인 수급 악화로 이어질 가능성이 있습니다.\n트럼프-이란 협상 타결 여부는 중동 리스크 해소와 유가 안정화의 분수령이 될 것이며, 협상 결렬 시 에너지 비용 급등으로 한국 제조업 원가 부담이 가중될 수 있으나, 타결 시 반등 모멘텀으로 작용할 수 있습니다.\n미국 3월 CPI가 블룸버그 컨센서스(3.4%)를 상회할 경우 스태그플레이션 우려 확대로 글로벌 증시 조정 압력이 커질 수 있으며, 한국은행의 통화정책 메시지도 시장 심리에 영향을 줄 전망입니다.\n단기적으로는 외국인 매도세 지속 여부와 삼성전자 실적 발표가 시장 방향성을 결정하는 핵심 변수로 작용할 것이며, 중동 리스크 완화와 삼성전자 실적 호조 시 코스피 5,500선 재돌파 가능성도 열려 있으나, 신중한 접근이 필요한 시점입니다.","tag":{"type":"view_of_market","additionalTypeInfo":null}}],"indexInfos":[{"marketType":"KOSPI","tradePrice":5439.74,"comparedPreviousDayPrice":62.44,"individualTradeValue":-1119000000000,"foreignerTradeValue":-75000000000,"institutionalTradeValue":1025600000000,"risingStockCount":329,"flatStockCount":81,"fallingStockCount":509},{"marketType":"KOSDAQ","tradePrice":1052.45,"comparedPreviousDayPrice":-11.3,"individualTradeValue":259700000000,"foreignerTradeValue":-142200000000,"institutionalTradeValue":-126000000000,"risingStockCount":558,"flatStockCount":152,"fallingStockCount":1094}],"notableCompanies":[{"companyCode":"064260","companyName":"다날","summary":null,"tradePrice":7800,"previousTradePrice":6000,"stockPriceFluctuationRate":30},{"companyCode":"017900","companyName":"광전자","summary":null,"tradePrice":5790,"previousTradePrice":4455,"stockPriceFluctuationRate":29.97},{"companyCode":"005810","companyName":"풍산홀딩스","summary":null,"tradePrice":47050,"previousTradePrice":36350,"stockPriceFluctuationRate":29.44},{"companyCode":"008350","companyName":"남선알미늄","summary":"2026년 3월 29일(현지시각) 이란이 아랍에미리트(UAE)와 바레인의 주요 알루미늄 생산 시설을 공격한 사실이 확인되었습니다.\n미-이란 전쟁에 따른 글로벌 알루미늄 공급 축소 가능성이 부각되면서, 남선알미늄 주가는 2026년 4월 6일 정오 기준 전 거래일 대비 20.5% 상승한 2,175원을 기록하였습니다.\n같은 시각 조일알미늄은 21.77%, 알루코는 15.37% 상승하며 알루미늄 관련주 전반의 급등세가 나타났습니다.","tradePrice":2165,"previousTradePrice":1805,"stockPriceFluctuationRate":19.94},{"companyCode":"001250","companyName":"GS글로벌","summary":null,"tradePrice":3750,"previousTradePrice":3170,"stockPriceFluctuationRate":18.3},{"companyCode":"402490","companyName":"그린리소스","summary":null,"tradePrice":14880,"previousTradePrice":13160,"stockPriceFluctuationRate":13.07},{"companyCode":"103140","companyName":"풍산","summary":null,"tradePrice":109200,"previousTradePrice":96800,"stockPriceFluctuationRate":12.81},{"companyCode":"114810","companyName":"한솔아이원스","summary":null,"tradePrice":14280,"previousTradePrice":12730,"stockPriceFluctuationRate":12.18},{"companyCode":"020150","companyName":"롯데에너지머티리얼즈","summary":null,"tradePrice":45200,"previousTradePrice":40450,"stockPriceFluctuationRate":11.74},{"companyCode":"432720","companyName":"퀄리타스반도체","summary":null,"tradePrice":15760,"previousTradePrice":14180,"stockPriceFluctuationRate":11.14},{"companyCode":"093370","companyName":"후성","summary":null,"tradePrice":9910,"previousTradePrice":8920,"stockPriceFluctuationRate":11.1},{"companyCode":"028050","companyName":"삼성E&A","summary":null,"tradePrice":45050,"previousTradePrice":40550,"stockPriceFluctuationRate":11.1},{"companyCode":"171090","companyName":"선익시스템","summary":null,"tradePrice":93300,"previousTradePrice":84300,"stockPriceFluctuationRate":10.68},{"companyCode":"001780","companyName":"알루코","summary":"2026년 3월 29일 이란의 UAE 및 바레인 주요 알루미늄 생산 시설 공격으로 글로벌 공급 축소 가능성이 부각되었습니다.\n미-이란 전쟁에 따른 알루미늄 수급 불안 우려가 국내 알루미늄 관련 기업의 반사 수혜 기대로 이어지고 있는 것으로 나타났습니다.\n알루코(조일알미늄) 주가는 4월 6일 현재 전 거래일 대비 10.86% 상승세를 기록하였습니다.","tradePrice":2705,"previousTradePrice":2440,"stockPriceFluctuationRate":10.86},{"companyCode":"222800","companyName":"심텍","summary":null,"tradePrice":54800,"previousTradePrice":49550,"stockPriceFluctuationRate":10.6},{"companyCode":"475150","companyName":"SK이터닉스","summary":null,"tradePrice":60900,"previousTradePrice":68200,"stockPriceFluctuationRate":-10.7},{"companyCode":"338840","companyName":"와이바이오로직스","summary":null,"tradePrice":25000,"previousTradePrice":28150,"stockPriceFluctuationRate":-11.19},{"companyCode":"161000","companyName":"애경케미칼","summary":null,"tradePrice":12450,"previousTradePrice":14040,"stockPriceFluctuationRate":-11.32},{"companyCode":"357580","companyName":"아모센스","summary":null,"tradePrice":16420,"previousTradePrice":18590,"stockPriceFluctuationRate":-11.67},{"companyCode":"010820","companyName":"퍼스텍","summary":null,"tradePrice":7910,"previousTradePrice":9130,"stockPriceFluctuationRate":-13.36},{"companyCode":"478340","companyName":"나라스페이스테크놀로지","summary":null,"tradePrice":32950,"previousTradePrice":38600,"stockPriceFluctuationRate":-14.64},{"companyCode":"448900","companyName":"한국피아이엠","summary":null,"tradePrice":86500,"previousTradePrice":102000,"stockPriceFluctuationRate":-15.2},{"companyCode":"084990","companyName":"헬릭스미스","summary":null,"tradePrice":7510,"previousTradePrice":8880,"stockPriceFluctuationRate":-15.43},{"companyCode":"214370","companyName":"케어젠","summary":null,"tradePrice":90100,"previousTradePrice":107500,"stockPriceFluctuationRate":-16.19},{"companyCode":"466100","companyName":"클로봇","summary":null,"tradePrice":41550,"previousTradePrice":51500,"stockPriceFluctuationRate":-19.32},{"companyCode":"376900","companyName":"로킷헬스케어","summary":null,"tradePrice":110900,"previousTradePrice":142000,"stockPriceFluctuationRate":-21.9},{"companyCode":"0120G0","companyName":"삼양바이오팜","summary":null,"tradePrice":82000,"previousTradePrice":106700,"stockPriceFluctuationRate":-23.15}],"marketCapTopCompanies":[{"companyCode":"005930","companyName":"삼성전자","summary":"삼성전자의 1분기 잠정 실적 발표를 앞두고 증권가는 영업이익 전망치를 대폭 상향 조정했으며, 메리츠증권은 53조 9,000억원, 시티글로벌마켓증권은 51조원, 미래에셋증권은 46조 8,000억원, 신한투자증권은 44조 2,000억원으로 제시한 것으로 확인되었습니다.\n삼성전자는 제4 평택캠퍼스(P4) 내 ph2·ph4 2개 구역에 대한 전공정 설비를 지난달 일괄 발주했으며, 해당 라인은 최첨단 1c(6세대 10나노급) D램 양산을 전담하고 HBM4의 코어 다이로 활용될 예정인 것으로 밝혀졌습니다.\n삼성전자는 지난해 별도 기준 매출 238조 430억원, 연결 기준 매출 333조 6,059억원을 기록하며 역대 최고치를 경신했고, 2002년 이후 24년 연속 국내 1000대 상장사 매출 1위를 유지한 것으로 나타났습니다.\n한국투자신탁운용은 삼성전자·SK하이닉스·마이크론 등 빅3가 메모리 반도체에 대한 장기 공급 계약을 확대하고 있어 과거와 같은 공급과잉 사태는 재현되지 않을 것이며, 전방 수요처의 B2B 거래 비중이 절반을 넘어서며 수요 변동성이 감소할 것으로 분석한 바 공개되었습니다.\n삼성전자와 LG전자는 미국의 관세 부과에 따른 비용 부담을 최소화하기 위해 미국 및 멕시코 소재 가전 공장의 생산 비중 및 품목 확대, 현지 조달 비중 확대 등의 전략을 추진할 것으로 전망되는 것으로 부각되었습니다.","tradePrice":192700,"previousTradePrice":186200,"stockPriceFluctuationRate":3.49},{"companyCode":"000660","companyName":"SK하이닉스","summary":"SK하이닉스는 2025년 별도 기준 매출 86조8521억원을 기록하며 국내 1000대 상장사 중 3위를 차지했으며, 전년 5위에서 두 계단 상승한 것으로 확인되었습니다.\n청주시는 SK하이닉스의 청주테크노폴리스 산업단지 내 첨단 패키징 공장(P&T7)에 하루 11만㎡ 규모의 공업용수를 공급하기 위해 2027년 6월까지 총사업비 278억원을 투입하여 길이 2.4㎞의 배수관로 매설 사업을 본격 추진한다고 밝혔습니다.\n삼성증권 집계 결과 금융자산 30억원 이상 고객들이 3월 들어 SK하이닉스를 순매수 2위 종목으로 선택한 것으로 나타났으며, 4월 6일 오전 미래에셋증권 계좌 기준 최근 한 달 수익률 상위 1% 투자자들이 SK하이닉스를 가장 많이 순매수한 것으로 집계되었습니다.\n한국투자신탁운용 채장진 부장은 삼성전자·SK하이닉스·마이크론 등 빅3가 메모리 반도체에 대한 장기 공급 계약을 확대하고 있으며, 과거와 달리 예상된 주문 수량에 맞춰 증설하는 방식으로 진화했다고 밝혔습니다.","tradePrice":886000,"previousTradePrice":876000,"stockPriceFluctuationRate":1.14},{"companyCode":"005380","companyName":"현대차","summary":"현대차는 대전 소재 안전공업 화재로 인한 엔진밸브 공급 차질에 대응해 멕시코 협력업체로부터 부품을 역수입하여 울산 엔진공장 내 감마·세타 엔진 생산라인을 4월 13일부터 순차적으로 재가동할 예정임이 확인되었습니다.\n안전공업 화재로 인해 현대차 울산 엔진공장은 3월 30일~4월 3일 1차 휴업에 이어 4월 10일까지 2차 휴업에 들어간 상태이며, 엔진밸브 공급사가 제한적인 고난도 부품 특성상 하이브리드 차종 생산을 비롯한 완전 정상화에는 상당한 시일이 소요될 전망임이 보고되었습니다.\n한편, 현대차 수소전기차 넥쏘는 2026년 3월 판매량이 1025대로 전년 동월(296대) 대비 246.3% 증가했으며, 2026년 1분기 총 1577대가 판매되어 전년 동기(568대) 대비 약 2.7배(177.6%) 증가한 것으로 나타났습니다.\n넥쏘의 2025년 총 판매량 5678대 중 약 88%(5003대)가 풀체인지 모델 출시 이후인 2025년 6월 이후 판매되었으며, 중동 사태 이후 고유가 지속 및 정부 시행 차량 2·5부제에서 수소차가 예외 대상이 되면서 수요가 증가한 것으로 확인되었습니다.\n다만, 전국 수소충전기 수는 2026년 3월 기준 총 468기로 2025년 말(449기) 대비 4.2%(19기) 증가에 그쳐, 수소차 보급 확대 속도에 비해 충전 인프라 확충이 더딘 수준임이 지적되었습니다.","tradePrice":468500,"previousTradePrice":471000,"stockPriceFluctuationRate":-0.53},{"companyCode":"373220","companyName":"LG에너지솔루션","summary":"6일 오전 12시 기준 코스피 지수는 전 거래일 대비 1.96%(105.22포인트) 오른 5482.52를 기록하며 5400선을 회복한 것으로 확인되었습니다.\n기관이 7903억원 순매수를 주도하는 가운데, 개인과 외국인은 각각 7982억원, 1201억원 순매도하고 있는 것으로 나타났습니다.\n유가증권시장 시가총액 상위 종목 중 삼성전자가 3%대 상승세를 보이고 있으며, SK하이닉스, LG에너지솔루션, SK스퀘어, 기아 등도 오름세를 나타낸 것으로 보고되었습니다.\n전기차 시장 성장 둔화 국면에서 저평가됐던 이차전지주가 실적 개선과 차세대 성장동력 기대감에 힘입어 동반 강세를 나타냈습니다.\nLG는 4일부터 1박2일 일정으로 'LG 에이머스 해커톤'을 개최하였으며, 5일 LG에너지솔루션을 포함한 주요 계열사 8곳이 참여하는 채용 박람회를 진행한 것으로 공개되었습니다.","tradePrice":411500,"previousTradePrice":398500,"stockPriceFluctuationRate":3.26},{"companyCode":"012450","companyName":"한화에어로스페이스","summary":"한화에어로스페이스가 풍산 탄약사업부 비공개 입찰에 최종입찰제안서를 제출하며 사실상 단독으로 인수전에 참여한 것으로 확인되었습니다.\n풍산은 4월 3일 공시를 통해 사업구조 개편 등 다양한 방안을 검토 중이나 구체적으로 확정된 바는 없다고 밝힌 바 있으며, 한화에어로스페이스는 지난해 초 풍산과 5년간 3,585억원 규모의 대구경 포탄 공급 계약을 체결한 바 있습니다.\n탄약사업부 인수 시 K-9 자주포 등 방산 플랫폼과 함께 탄약 생산 역량을 직접 확보하여 공급 안정성과 가격 경쟁력 측면에서 우위를 점할 수 있다는 분석이 제기되고 있습니다.\n한화에어로스페이스 주가는 전일 대비 2.48% 하락한 1,413,000원을 기록했습니다.","tradePrice":1410000,"previousTradePrice":1449000,"stockPriceFluctuationRate":-2.69},{"companyCode":"207940","companyName":"삼성바이오로직스","summary":"삼성바이오로직스 노조가 4월 21일 단체행동을 시작하고 5월 1일 파업을 예고한 것으로 확인되었습니다.\n바이오의약품 생산 특성상 1년 365일 24시간 연속 가동이 필수적이며 공정 중단 시 배양 중인 의약품 전량 폐기가 불가피한 구조로 확인되었습니다.\n한편 동사는 2025년 매출 4조5000억원, 영업이익 2조원을 기록하며 2011년 설립 이후 14년 만에 삼성그룹 내 독보적 성장 실적을 달성한 것으로 보고되었으며, 미국 트럼프 행정부가 무역확장법 232조에 근거해 의약품 및 원료에 관세를 부과하는 포고령에 서명함에 따라 한국을 포함한 미국과 무역 합의를 맺은 국가에 대해서는 생산 의약품에 15% 관세가 적용되는 것으로 확인되었습니다.","tradePrice":1552000,"previousTradePrice":1554000,"stockPriceFluctuationRate":-0.13},{"companyCode":"402340","companyName":"SK스퀘어","summary":"SK스퀘어의 자회사 SK플래닛이 운영하는 OK캐쉬백과 시럽의 '쇼핑적립' 서비스 사용자가 2026년 1분기 전년 동기 대비 35% 증가한 것으로 확인되었습니다.\n<br>\n고유가·고환율 등 대외 경제 불확실성 속에서 포인트 적립 등 체감 혜택을 챙기는 '스마트 컨슈머' 증가가 사용자 증가의 주요 요인으로 분석되었습니다.\n<br>\n쇼핑적립 서비스는 오픈마켓, 홈쇼핑, 해외 직구 사이트 등 약 60여 곳의 제휴 채널을 확보하며 SK플래닛 커머스 생태계의 핵심 서비스로 자리 잡은 것으로 나타났습니다.","tradePrice":483500,"previousTradePrice":483000,"stockPriceFluctuationRate":0.1},{"companyCode":"034020","companyName":"두산에너빌리티","summary":"두산에너빌리티 주가는 전일 대비 0.31% 하락한 96,300원을 기록한 것으로 확인되었습니다.\n유가증권시장 시가총액 상위 종목 중 두산에너빌리티는 약세를 보인 것으로 나타났습니다.","tradePrice":96100,"previousTradePrice":96600,"stockPriceFluctuationRate":-0.52},{"companyCode":"000270","companyName":"기아","summary":"기아는 안전공업 화재로 인한 엔진밸브 공급 차질에 대응하여 멕시코 소재 협력업체로부터 부품을 역수입해 일부 엔진라인을 13일부터 순차적으로 재가동할 계획인 것으로 나타났습니다.\n안전공업 화재로 인해 현대차 울산 엔진공장 내 감마·세타 엔진 생산라인이 3월 30일부터 4월 3일까지 1차 휴업에 이어 4월 10일까지 2차 휴업에 들어간 상태인 것으로 나타났습니다.\n엔진밸브는 공급사가 제한적인 고난도 부품으로 단기간 내 충분한 물량 확보에 한계가 있어 하이브리드 차종 생산을 비롯한 완전 정상화에는 상당한 시일이 걸릴 것으로 전망되었습니다.","tradePrice":151000,"previousTradePrice":150200,"stockPriceFluctuationRate":0.53},{"companyCode":"105560","companyName":"KB금융","summary":"KB금융그룹은 4월 13일 써클 CEO 제레미 얼레어가 방한해 경영진과 회담을 갖고 전략적 협업 관계 강화 및 미래 금융 인프라 혁신을 위한 구체적 실행 방안을 논의할 예정임이 공개되었습니다.\n양사는 2025년 6월 싱가포르 경영진 미팅을 시작으로 실무 중심의 실행형 파트너십을 본격화했으며, 지난해 하반기 써클 민트 플랫폼을 활용한 기술 검증(PoC)을 성공적으로 수행하며 법정화폐 입금을 통한 USDC 발행부터 송금, 법정화폐 인출, 스테이블코인 간 교환 등 스테이블코인의 모든 생애주기를 직접 시현한 것으로 확인되었습니다.\nKB금융은 PoC를 통해 써클 민트 방식의 효율성, 지갑 구조, 거래 한도, 비용 관리 등 실제 금융 서비스 운영에 필수적인 핵심 기술 시스템 노하우를 축적했으며, 글로벌 스테이블코인 USDC의 국내 활용 방안, 국제결제 분야 협력, 원화 기반 스테이블코인 발행 가능성 등을 논의 중인 것으로 나타났습니다.","tradePrice":147000,"previousTradePrice":145500,"stockPriceFluctuationRate":1.03}]} 
EOF
}

build_weekly_consumer_insights_data() {
  cat <<'EOF'
{"summary":"오로라, 뷰티셀렉션 관심도 증가 중","globalSearchTrend":{"risingKeywords":[{"keyword":"samjin amook","company":"삼진식품"},{"keyword":"blue archive","company":"넥슨게임즈"},{"keyword":"goover","company":"솔트룩스"},{"keyword":"cgv","company":"CJ CGV"},{"keyword":"kooksoondang","company":"국순당"}],"fallingKeywords":[{"keyword":"cravity","company":"카카오"},{"keyword":"k808","company":"현대로템"},{"keyword":"soop live","company":"SOOP"},{"keyword":"aespa","company":"에스엠"},{"keyword":"nexz","company":"JYP Ent."}]},"naverSearchTrend":{"risingKeywords":[{"keyword":"울트라베라","company":"하이로닉"},{"keyword":"제주드림타워","company":"롯데관광개발"},{"keyword":"SLL","company":"콘텐트리중앙"},{"keyword":"코딩스토리","company":"로보로보"},{"keyword":"리얼베이스","company":"흥국에프엔비"}],"fallingKeywords":[{"keyword":"시프트G","company":"삼성물산"},{"keyword":"리네이처","company":"쿠쿠홈시스"},{"keyword":"엘라비에","company":"휴메딕스"},{"keyword":"누즈","company":"아이패밀리에스씨"},{"keyword":"소녀시대","company":"에스엠"}]},"vaonTrends":{"risingKeywords":[{"keyword":"palm pals","company":"오로라"},{"keyword":"biodance","company":"뷰티셀렉션"},{"keyword":"shin ramyun","company":"농심"},{"keyword":"lg dryer","company":"LG전자"},{"keyword":"black desert","company":"펄어비스"},{"keyword":"후레쉬베리","company":"오리온"},{"keyword":"다모케어정","company":"이노진"},{"keyword":"무툰","company":"핑거스토리"},{"keyword":"제주드림타워","company":"롯데관광개발"},{"keyword":"스마트베어","company":"예림당"},{"keyword":"KT알파쇼핑","company":"케이티알파"},{"keyword":"SLL","company":"콘텐트리중앙"},{"keyword":"엑소","company":"에스엠"},{"keyword":"마이리틀타이거","company":"삼성출판사"},{"keyword":"울트라베라","company":"하이로닉"},{"keyword":"르샵","company":"패션플랫폼"},{"keyword":"올리지오","company":"패션플랫폼"}],"newsBrandKeywords":[{"keyword":"melona","company":"빙그레"},{"keyword":"the hyundai","company":"현대백화점"},{"keyword":"pubg","company":"크래프톤"},{"keyword":"exynos 2600","company":"삼성전자"},{"keyword":"lg sound suite","company":"LG전자"}],"reportFileUrl":"https://vaon-ai.aiceltech-corp.com/reports/weekly_consumer_insights/2025/12-22/epic_CI_weekly_20251222-1766380172660.pdf"}
EOF
}

parse_choice() {
  local choice_value="$1"
  case "$choice_value" in
    1)
      CHOICE_LABEL='장중 시황'
      FEED_TYPE='MARKET_MID'
      TITLE='코스피 5,173선 급락… 반도체 3.3%↓·제약바이오 5.46%↓, 외국인 2.3조 이탈  '
      TITLE_PREFIX='3월 31일 test 12시 장중'
      DATA_BUILDER='build_market_mid_data'
      ;;
    2)
      CHOICE_LABEL='주간 소비자 인사이트'
      FEED_TYPE='WEEKLY_CONSUMER_INSIGHTS'
      TITLE='2025년 12월 3주차'
      TITLE_PREFIX='epic Weekly Consumer Insights test'
      DATA_BUILDER='build_weekly_consumer_insights_data'
      ;;
    *)
      echo "Invalid choice \"$choice_value\"."
      usage
      exit 1
      ;;
  esac
}

create_uuid_v6() {
  rand_hex() {
    local len="$1"
    if command -v od >/dev/null 2>&1; then
      local bytes=$(( (len + 1) / 2 ))
      od -An -N "$bytes" -tx1 /dev/urandom | tr -d ' \n' | cut -c1-"$len"
    else
      local i
      local out=''
      for ((i = 0; i < len; i += 1)); do
        local nibble=$((RANDOM % 16))
        out+=$(printf '%x' "$nibble")
      done
      printf '%s' "$out"
    fi
  }

  local ts_hex seg1 seg2 seg3 seg4 seg5
  ts_hex="$(printf '%012x' "$(date +%s)")"
  seg1="${ts_hex:0:8}"
  seg2="${ts_hex:8:4}"
  seg3="6${ts_hex:12:3}"
  seg4="$(rand_hex 4)"
  seg5="$(rand_hex 12)"

  if [[ -z "$seg4" || -z "$seg5" ]]; then
    seg4="$(rand_hex 4)"
    seg5="$(rand_hex 12)"
  fi

  if [[ ${#seg4} -ne 4 || ${#seg5} -ne 12 ]]; then
    seg4="$(printf '%04x' "$((RANDOM * RANDOM + RANDOM))")"
    seg5="$(printf '%012x' "$((RANDOM * RANDOM + RANDOM))")"
  fi

  if [[ ${#seg3} -ne 4 ]]; then
    seg3="6000"
  fi

  if [[ ${#seg1} -ne 8 || ${#seg2} -ne 4 ]]; then
    seg1="$(printf '%08x' "$RANDOM$RANDOM")"
    seg2="$(printf '%04x' "$RANDOM")"
  fi

  echo "${seg1}-${seg2}-${seg3}-${seg4}-${seg5}"
}

create_created_at() {
  local milliseconds
  milliseconds="$(date -u +%N | cut -c1-3)"
  echo "$(date -u +%Y-%m-%dT%H:%M:%S).${milliseconds}Z"
}

create_message_id() {
  date -u +%Y%m%d%H%M%S
}

json_escape() {
  local text="$1"
  text="${text//\\/\\\\}"
  text="${text//\"/\\\"}"
  text="${text//$'\b'/\\b}"
  text="${text//$'\f'/\\f}"
  text="${text//$'\n'/\\n}"
  text="${text//$'\r'/}"
  text="${text//$'\t'/\\t}"
  printf '%s' "$text"
}

PROFILE=""
DRY_RUN=0
CHOICE=""

while [[ $# -gt 0 ]]; do
  case "$1" in
    -c|--choice)
      CHOICE="${2:-}"
      shift 2
      ;;
    --profile)
      PROFILE="${2:-}"
      shift 2
      ;;
    --region)
      REGION="${2:-$REGION}"
      shift 2
      ;;
    --dry-run)
      DRY_RUN=1
      shift
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      echo "Unknown option: $1"
      usage
      exit 1
      ;;
  esac
done

if [[ -z "$CHOICE" ]]; then
  echo "요청 본문 선택지를 입력하세요."
  echo "1. 장중 시황"
  echo "2. 주간 소비자 인사이트"
  read -r CHOICE
  if [[ -z "$CHOICE" ]]; then
    echo "선택지가 비어 있습니다."
    exit 1
  fi
fi

parse_choice "$CHOICE"

ID="$(create_uuid_v6)"
CREATED_AT="$(create_created_at)"
MESSAGE_ID="$(create_message_id)"
RAW_QUERY="$(template_query)"
RAW_DATA="$("$DATA_BUILDER")"
QUERY="$(json_escape "$RAW_QUERY")"
TITLE_ESC="$(json_escape "$TITLE")"
TITLE_PREFIX_ESC="$(json_escape "$TITLE_PREFIX")"
DATA_ESC="$(json_escape "$RAW_DATA")"

PAYLOAD=$(printf '%s' \
  "{\"query\":\"$QUERY\",\"variables\":{\"id\":\"$ID\",\"feedType\":\"$FEED_TYPE\",\"title\":\"$TITLE_ESC\",\"titlePrefix\":\"$TITLE_PREFIX_ESC\",\"data\":\"$DATA_ESC\",\"createdAt\":\"$CREATED_AT\",\"messageId\":\"$MESSAGE_ID\"}}")

if [[ "$DRY_RUN" -eq 1 ]]; then
  echo "{"
  echo "  \"dryRun\": true,"
  echo "  \"endpoint\": \"$ENDPOINT\","
  echo "  \"choice\": { \"value\": \"$CHOICE\", \"label\": \"$CHOICE_LABEL\" },"
  echo "  \"generated\": {"
  echo "    \"id\": \"$ID\","
  echo "    \"createdAt\": \"$CREATED_AT\","
  echo "    \"messageId\": \"$MESSAGE_ID\""
  echo "  },"
  echo "  \"headers\": {"
  echo "    \"Content-Type\": \"application/json\","
  echo "    \"Authorization\": \"Bearer <token>\","
  echo "    \"IdentityId\": \"<identityId>\","
  echo "    \"X-Aicel-Epic-Username\": \"$EPIC_USERNAME\""
  echo "  },"
  echo "  \"payload\": $PAYLOAD"
  echo "}"
  exit 0
fi

aws_args=(--region "$REGION" cognito-identity get-open-id-token-for-developer-identity --identity-pool-id "$IDENTITY_POOL_ID" --logins "$DEVELOPER_LOGIN")
if [[ -n "$PROFILE" ]]; then
  aws_args=(--profile "$PROFILE" "${aws_args[@]}")
fi

echo "AWS CLI로 Cognito OpenID token과 IdentityId를 조회합니다..."
TOKEN="$(aws "${aws_args[@]}" --query Token --output text)"
IDENTITY_ID="$(aws "${aws_args[@]}" --query IdentityId --output text)"

echo "AppSync로 ${CHOICE_LABEL} feed mutation을 전송합니다..."
RAW_RESPONSE=$(curl -sS -X POST "$ENDPOINT" \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer ${TOKEN}" \
  -H "IdentityId: ${IDENTITY_ID}" \
  -H "X-Aicel-Epic-Username: ${EPIC_USERNAME}" \
  -d "$PAYLOAD" \
  -w "\n%{http_code}")

HTTP_STATUS=$(printf '%s' "$RAW_RESPONSE" | tail -n 1)
RESPONSE_BODY=$(printf '%s' "$RAW_RESPONSE" | sed '$d')

cat <<EOF_OUT
{
  "ok": $([[ "$HTTP_STATUS" == "200" ]] && echo true || echo false),
  "status": $HTTP_STATUS,
  "choice": "$CHOICE_LABEL",
  "id": "$ID",
  "createdAt": "$CREATED_AT",
  "messageId": "$MESSAGE_ID",
  "identityId": "$IDENTITY_ID",
  "response": $RESPONSE_BODY
}
