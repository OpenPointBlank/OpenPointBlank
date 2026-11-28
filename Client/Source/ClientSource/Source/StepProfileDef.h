#if !defined(__STEP_PROFILE_DEF_H__)
#define __STEP_PROFILE_DEF_H__

#define FIXED_BADGE_NUM_RIBBON 14
#define FIXED_BADGE_NUM_ENSIGN 8
#define FIXED_BADGE_NUM_MEDAL 1
#define FIXED_BADGE_NUM_MASTER 19

#define MAX_GAIN_RIBBON_SLOT 10 // 소유 약장 슬롯
#define MAX_GAIN_ENSIGN_SLOT 10 // 소유 휘장/훈장 슬롯
#define MAX_GAIN_TITLE_SLOT 10  // 소유 호칭 교환 휘장/훈장 슬롯

#define MAX_RIBBON_COUNT (MAX_MINIATURE_COUNT + 10) // 이벤트 약장포함
#define MAX_ENSIGN_MEDAL_COUNT (MAX_INSIGNIA_COUNT + MAX_MEDAL_COUNT)

enum BADGE_TYPE
{
	BADGE_TYPE_UNKOWN = -1,
	BADGE_TYPE_RIBBON = 0,
	BADGE_TYPE_ENSIGN,
	BADGE_TYPE_MEDAL,
	BADGE_TYPE_MASTER,

	BADGE_TYPE_COUNT,
};

// 이전 Prize 형식을 BADGE_TYPE로 변경합니다.
// 이전 Prize 형식은 아래와 같습니다.
// 약장 : 1 ~ 50
// 휘장 : 51 ~ 100
// 훈장 : 101 ~ 118
// 마스터 훈장 : 119 ~ 240
inline BADGE_TYPE PrizeToBadgeType(UINT8 Prize)
{
	if (Prize == 0) return BADGE_TYPE_UNKOWN;

	if (Prize > 0 && Prize <= 50) return BADGE_TYPE_RIBBON;

	if (Prize > 50 && Prize <= 100) return BADGE_TYPE_ENSIGN;

	if (Prize >= 101 && Prize <= 118) return BADGE_TYPE_MEDAL;

	if (Prize >= 119 && Prize < 240) return BADGE_TYPE_MASTER;

	return BADGE_TYPE_UNKOWN;
}


#endif
