USE [PBOption]
GO

/* ============================================================================
   Compatibility Patch for PBOption (2015-02 SQL schema -> 2016 Server Source)
   - Creates missing tables & seeds safe local-dev defaults if empty
   - Creates all stored procedures expected by ControlServer (LoadOptionDB.cpp)
   - Safe to re-run (idempotent)
   ============================================================================ */

-------------------------------------------------------------------------------
-- 1. Seed required rows in existing tables if missing
-------------------------------------------------------------------------------
IF NOT EXISTS (SELECT 1 FROM dbo.TPBF_Basic)
BEGIN
    INSERT INTO dbo.TPBF_Basic
        (QuestEvent, ClanMaxCount, ui8Version, ui8AASEnableFlag, ui16AASProhibitionFlag,
         ui16AASDailyUsageMaxMin, ui16AASDailyUsageResetTime, ui64AASAppointedTimeTable, LocalCode)
    VALUES
        (0, 10000, 1, 0, 0, 0, 0, 0, 1); -- LocalCode 1 = Indonesia
END
GO

IF NOT EXISTS (SELECT 1 FROM dbo.TPBC_Basic)
BEGIN
    INSERT INTO dbo.TPBC_Basic
        (NewUserPoint, ClanCreateRank, ClanCreatePoint, sdtRSEventStartTime, sdtRSEventEndTime,
         strAdMessage1, strAdMessage2, strAdMessage3, i8RSAdMessage1Active, i8RSAdMessage2Active,
         i8RSAdMessage3Active, FieldShopFlag, ClanDefalutMemberCnt, strBillingURL)
    VALUES
        (10000, 0, 100, '2010-01-01 01:01:01', '2010-01-01 01:01:02',
         N'', N'', N'', 0, 0, 0, 0, 50, N'');
END
GO

IF NOT EXISTS (SELECT 1 FROM dbo.Vote)
BEGIN
    INSERT INTO dbo.Vote (MaxVoteCount, MinRank, ReportGuardTime)
    VALUES (3, 5, 60);
END
GO

IF NOT EXISTS (SELECT 1 FROM dbo.ChannelType WHERE ServerID = 0)
BEGIN
    INSERT INTO dbo.ChannelType
        (ServerID, Type0, Type1, Type2, Type3, Type4, Type5, Type6, Type7, Type8, Type9,
         ChannelUserCount, ExtraUserCount, NowChannelUserCount)
    VALUES
        (0, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 100, 50, 100);
END
GO

IF NOT EXISTS (SELECT 1 FROM dbo.TPBC_ChangeLog)
BEGIN
    INSERT INTO dbo.TPBC_ChangeLog (ID, Comment, Date)
    VALUES (N'Zepetto', N'CompatPatch Init', GETDATE());
END
GO

IF NOT EXISTS (SELECT 1 FROM dbo.TPBF_Medal)
BEGIN
    INSERT INTO dbo.TPBF_Medal (ui8MedalEnable, sdtEventMedalSetStartTime, sdtEventMedalSetEndTime, i16EventMedalSetIdx)
    VALUES (1, '2014-01-01', '2030-01-01', 0);
END
GO

-- Ensure DBList has entries required by TransServer & SIAServer
-- Copies strDataSource / strID / strPW from your existing PBSIA row automatically
DECLARE @ds NVARCHAR(50), @id NVARCHAR(50), @pw NVARCHAR(50), @nextIdx INT;
SELECT TOP 1 @ds = strDataSource, @id = strID, @pw = strPW FROM dbo.DBList WHERE strDBName = N'PBSIA';
IF @ds IS NOT NULL
BEGIN
    IF NOT EXISTS (SELECT 1 FROM dbo.DBList WHERE strDBName = N'PBOption')
    BEGIN
        SELECT @nextIdx = ISNULL(MAX(Idx), 40) + 1 FROM dbo.DBList;
        INSERT INTO dbo.DBList (Idx, strDBName, strDataSource, strCatalog, strID, strPW, iUseServer)
        VALUES (@nextIdx, N'PBOption', @ds, N'ShopInventoryAgent', @id, @pw, 1);
    END

    IF NOT EXISTS (SELECT 1 FROM dbo.DBList WHERE strDBName = N'PBLink')
    BEGIN
        SELECT @nextIdx = ISNULL(MAX(Idx), 40) + 1 FROM dbo.DBList;
        INSERT INTO dbo.DBList (Idx, strDBName, strDataSource, strCatalog, strID, strPW, iUseServer)
        VALUES (@nextIdx, N'PBLink', @ds, N'ShopInventoryAgent', @id, @pw, 513); -- Trans(1) | SIA(512)
    END

    -- TransServer (bit 1) also queries ZLog
    UPDATE dbo.DBList
    SET iUseServer = (iUseServer | 1)
    WHERE strDBName = N'ZLog' AND (iUseServer & 1) = 0;

    -- SIAServer Billing & AccountTrans use PBAccount (PBBilling / ZAccount are not in DataBase scripts)
    UPDATE dbo.DBList
    SET strCatalog = N'PBAccount'
    WHERE strDBName IN (N'Billing', N'AccountTrans') AND strCatalog IN (N'PBBilling', N'ZAccount');
END
GO

-- Enable CONTENTS_MISSION_CARD (10) and seed active mission card sets
UPDATE dbo.ControlContents SET IsEnable = 1 WHERE ContentsNum = 10;
GO

MERGE INTO dbo.TPBF_MissionCard AS target
USING (VALUES
    (1,  1, N'Tutorial'),
    (2,  1, N'Dino Tutorial'),
    (3,  1, N'Human Tutorial'),
    (4,  0, N'Gold (Deleted)'),
    (5,  1, N'Assault'),
    (6,  1, N'BackUp'),
    (7,  1, N'Infiltration'),
    (8,  1, N'Special'),
    (9,  1, N'Defcon'),
    (10, 1, N'Commissioned Officer'),
    (11, 1, N'Company Officer'),
    (12, 1, N'Field Officer'),
    (13, 0, N'Event'),
    (14, 1, N'Dino Basic'),
    (15, 1, N'Human Basic'),
    (16, 1, N'Dino Intensify'),
    (17, 1, N'Human Intensify')
) AS src ([Type], [Active], [Name])
ON target.[Type] = src.[Type]
WHEN MATCHED THEN
    UPDATE SET [Active] = src.[Active], [Name] = src.[Name]
WHEN NOT MATCHED THEN
    INSERT ([Type], [Active], [Name]) VALUES (src.[Type], src.[Active], src.[Name]);
GO

-- Disable CONTENTS_MEDAL (11) when server-side Medal .mqf files are not present
UPDATE dbo.ControlContents SET IsEnable = 0 WHERE ContentsNum = 11;
GO

-------------------------------------------------------------------------------
-- 2. Create missing tables expected by newer ControlServer
-------------------------------------------------------------------------------
IF OBJECT_ID(N'dbo.MapRule', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.MapRule (
        RuleIdx           INT           NOT NULL PRIMARY KEY,
        RuleName          NVARCHAR(64)  NOT NULL,
        StageMode         TINYINT       NOT NULL,
        WeaponRestriction TINYINT       NOT NULL DEFAULT(0),
        AIUse             TINYINT       NOT NULL DEFAULT(0),
        ClanMatch         BIT           NOT NULL DEFAULT(0),
        AtkDefChange      BIT           NOT NULL DEFAULT(0),
        DefaultStage      INT           NOT NULL DEFAULT(0),
        MinorRules        INT           NOT NULL DEFAULT(0),
        RuleLabel         NVARCHAR(64)  NOT NULL DEFAULT(N'')
    );
END
GO

-- Idempotent upsert of all sequential RuleIdx 1..20 (ControlServer indexes m_aRuleData[RuleIdx])
MERGE INTO dbo.MapRule AS target
USING (VALUES
    (1,  N'Deathmatch',    1,  0, 0, 1, 0, 1,  0,  N'Team Deathmatch'),
    (2,  N'Bomb Mission',  2,  0, 0, 1, 1, 12, 0,  N'Bomb Mission'),
    (3,  N'Destroy',       3,  0, 0, 1, 1, 17, 0,  N'Destroy'),
    (4,  N'Annihilation',  4,  0, 0, 1, 1, 1,  0,  N'Elimination'),
    (5,  N'Tutorial',      10, 0, 0, 0, 0, 57, 0,  N'Tutorial'),
    (6,  N'Defense',       5,  0, 0, 1, 1, 52, 0,  N'Defense'),
    (7,  N'Dino Escape',   7,  0, 0, 0, 1, 53, 0,  N'Boss Battle (Escape)'),
    (8,  N'Cross Counter', 12, 0, 0, 0, 1, 54, 0,  N'Cross Counter'),
    (9,  N'Convoy',        13, 0, 0, 0, 1, 40, 0,  N'Convoy Mode'),
    (10, N'AI Challenge',  1,  0, 1, 0, 0, 1,  0,  N'AI Mode (Challenge)'),
    (11, N'AI DieHard',    1,  0, 2, 0, 0, 1,  0,  N'AI Mode (DieHard)'),
    (12, N'AI Madness',    1,  0, 3, 0, 0, 1,  0,  N'AI Mode (Madness)'),
    (13, N'Head Hunter',   1,  0, 0, 0, 0, 1,  32, N'Head Hunter'),
    (14, N'Chaos Mode',    1,  0, 0, 0, 0, 1,  80, N'Chaos Mode'),
    (15, N'Space Mode',    1,  0, 0, 0, 0, 1,  8,  N'Space Mode'),
    (16, N'Sniper Mode',   1,  3, 0, 1, 0, 1,  0,  N'Sniper Mode'),
    (17, N'Shotgun Mode',  1,  4, 0, 1, 0, 1,  0,  N'Shotgun Mode'),
    (18, N'Knuckle Mode',  1,  7, 0, 0, 0, 1,  0,  N'Knuckle Mode'),
    (19, N'Pistol Mode',   1,  6, 0, 0, 0, 1,  0,  N'Pistol Mode'),
    (20, N'RPG Mode',      1,  8, 0, 0, 0, 1,  0,  N'RPG Mode')
) AS src (RuleIdx, RuleName, StageMode, WeaponRestriction, AIUse, ClanMatch, AtkDefChange, DefaultStage, MinorRules, RuleLabel)
ON target.RuleIdx = src.RuleIdx
WHEN MATCHED THEN
    UPDATE SET
        RuleName          = src.RuleName,
        StageMode         = src.StageMode,
        WeaponRestriction = src.WeaponRestriction,
        AIUse             = src.AIUse,
        ClanMatch         = src.ClanMatch,
        AtkDefChange      = src.AtkDefChange,
        DefaultStage      = src.DefaultStage,
        MinorRules        = src.MinorRules,
        RuleLabel         = src.RuleLabel
WHEN NOT MATCHED THEN
    INSERT (RuleIdx, RuleName, StageMode, WeaponRestriction, AIUse, ClanMatch, AtkDefChange, DefaultStage, MinorRules, RuleLabel)
    VALUES (src.RuleIdx, src.RuleName, src.StageMode, src.WeaponRestriction, src.AIUse, src.ClanMatch, src.AtkDefChange, src.DefaultStage, src.MinorRules, src.RuleLabel);
GO

IF OBJECT_ID(N'dbo.MapStage', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.MapStage (
        StageUID  INT          NOT NULL PRIMARY KEY,
        StageName NVARCHAR(64) NOT NULL,
        CodeName  NVARCHAR(32) NOT NULL,
        Priority  INT          NOT NULL DEFAULT(0)
    );
END
GO

IF NOT EXISTS (SELECT 1 FROM dbo.MapStage)
BEGIN
    -- Sequential StageUID 1..57 matching enum STAGE_UID in CommonDef_Stage.h
    INSERT INTO dbo.MapStage (StageUID, StageName, CodeName, Priority)
    VALUES
        (1,  N'Port Akaba',       N'PORT_AKABA',       1),
        (2,  N'Red Rock',         N'RED_ROCK',         2),
        (3,  N'Library',          N'LIBRARY',          3),
        (4,  N'MStation',         N'MSTATION',         4),
        (5,  N'Midnight Zone',    N'MIDNIGHT_ZONE',    5),
        (6,  N'Uptown',           N'UPTOWN',           6),
        (7,  N'Burning Hall',     N'BURNINGHALL',      7),
        (8,  N'DSquad',           N'DSQUAD',           8),
        (9,  N'Crackdown',        N'CRACKDOWN',        9),
        (10, N'Saint Mansion',    N'SAINTMANSION',    10),
        (11, N'Eastern Road',     N'EASTERNROAD',     11),
        (12, N'Downtown',         N'DOWNTOWN',        12),
        (13, N'Luxville',         N'LUXVILLE',        13),
        (14, N'Blow City',        N'BLOWCITY',        14),
        (15, N'Stormtube',        N'STORMTUBE',       15),
        (16, N'Giran2',           N'GIRAN2',          16),
        (17, N'Breakdown',        N'BREAKDOWN',       17),
        (18, N'Training Camp',    N'TRAININGCAMP',    18),
        (19, N'Sentry Base',      N'SENTRYBASE',      19),
        (20, N'Desert Camp',      N'DESERTCAMP',      20),
        (21, N'Kick Point',       N'KICKPOINT',       21),
        (22, N'Face Rock',        N'FACEROCK',        22),
        (23, N'Supply Base',      N'SUPPLYBASE',      23),
        (24, N'Sandstorm',        N'SANDSTORM',       24),
        (25, N'Shopping Center',  N'SHOPPINGCENTER',  25),
        (26, N'Safari',           N'SAFARI',          26),
        (27, N'Dragon Alley',     N'DRAGONALLEY',     27),
        (28, N'Machu Picchu',     N'MACHUPICHU',      28),
        (29, N'Two Towers',       N'TWOTOWERS',       29),
        (30, N'Angkor',           N'ANGKOR',          30),
        (31, N'Ghost Town',       N'GHOSTTOWN',       31),
        (32, N'Grand Bazaar',     N'GRANDBAZAAR',     32),
        (33, N'Under23',          N'UNDER23',         33),
        (34, N'Taipei City Mall', N'TAIPEICITYMALL',  34),
        (35, N'Safari2',          N'SAFARI2',         35),
        (36, N'Metro',            N'METRO',           36),
        (37, N'Rush Hour',        N'RUSHHOUR',        37),
        (38, N'Cargo Port',       N'CARGOPORT',       38),
        (39, N'Black Mamba',      N'BLACKMAMBA',      39),
        (40, N'Holiday',          N'HOLIDAY',         40),
        (41, N'West Station',     N'WESTSTATION',     41),
        (42, N'House Museum',     N'HOUSEMUSEUM',     42),
        (43, N'Outpost',          N'OUTPOST',         43),
        (44, N'Hospital',         N'HOSPITAL',        44),
        (45, N'Downtown2',        N'DOWNTOWN2',       45),
        (46, N'Cargo Ship',       N'CARGOSHIP',       46),
        (47, N'Airport',          N'AIRPORT',         47),
        (48, N'Safe House',       N'SAFEHOUSE',       48),
        (49, N'Hard Rock',        N'HARDROCK',        49),
        (50, N'Giran',            N'GIRAN',           50),
        (51, N'Helispot',         N'HELISPOT',        51),
        (52, N'Black Panther',    N'BLACKPANTHER',    52),
        (53, N'Breeding Nest',    N'BREEDING_NEST',   53),
        (54, N'DUptown',          N'DUPTOWN',         54),
        (55, N'Dino Breakdown',   N'DINOBREAKDOWN',   55),
        (56, N'Dino Lab',         N'DINOLAB',         56),
        (57, N'Tutorial',         N'TUTORIAL',        57);
END
GO

IF OBJECT_ID(N'dbo.MapRuleStageMatching', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.MapRuleStageMatching (
        RuleIdx   INT     NOT NULL,
        StageUID  INT     NOT NULL,
        MaxPerson TINYINT NOT NULL DEFAULT(16),
        Event     TINYINT NOT NULL DEFAULT(0),
        Mark      TINYINT NOT NULL DEFAULT(0),
        IsOpen    BIT     NOT NULL DEFAULT(1),
        PRIMARY KEY (RuleIdx, StageUID)
    );
END
GO

-- Idempotent upsert of stage matchings for all 20 modes (every DefaultStage must be open for CheckDefaultMap)
MERGE INTO dbo.MapRuleStageMatching AS target
USING (VALUES
    -- 1: Team Deathmatch (Default: 1 Port Akaba)
    (1, 1,  16, 0, 0, 1), (1, 2,  16, 0, 0, 1), (1, 3,  16, 0, 0, 1), (1, 4,  16, 0, 0, 1),
    (1, 5,  16, 0, 0, 1), (1, 6,  16, 0, 0, 1), (1, 7,  16, 0, 0, 1), (1, 8,  16, 0, 0, 1),
    (1, 9,  16, 0, 0, 1), (1, 10, 16, 0, 0, 1), (1, 11, 16, 0, 0, 1), (1, 12, 16, 0, 0, 1),
    (1, 13, 16, 0, 0, 1), (1, 18, 16, 0, 0, 1), (1, 19, 16, 0, 0, 1), (1, 20, 16, 0, 0, 1),
    (1, 21, 16, 0, 0, 1), (1, 22, 16, 0, 0, 1), (1, 25, 16, 0, 0, 1), (1, 26, 16, 0, 0, 1),
    (1, 27, 16, 0, 0, 1), (1, 28, 16, 0, 0, 1), (1, 29, 16, 0, 0, 1), (1, 30, 16, 0, 0, 1),
    (1, 31, 16, 0, 0, 1), (1, 32, 16, 0, 0, 1), (1, 33, 16, 0, 0, 1), (1, 34, 16, 0, 0, 1),
    (1, 35, 16, 0, 0, 1), (1, 36, 16, 0, 0, 1), (1, 37, 16, 0, 0, 1), (1, 38, 16, 0, 0, 1),
    (1, 39, 16, 0, 0, 1), (1, 41, 16, 0, 0, 1), (1, 42, 16, 0, 0, 1),
    -- 2: Bomb Mission (Default: 12 Downtown)
    (2, 12, 16, 0, 0, 1), (2, 13, 16, 0, 0, 1), (2, 14, 16, 0, 0, 1), (2, 15, 16, 0, 0, 1),
    (2, 23, 16, 0, 0, 1), (2, 24, 16, 0, 0, 1), (2, 43, 16, 0, 0, 1), (2, 44, 16, 0, 0, 1),
    (2, 45, 16, 0, 0, 1), (2, 46, 16, 0, 0, 1), (2, 47, 16, 0, 0, 1), (2, 48, 16, 0, 0, 1),
    (2, 49, 16, 0, 0, 1),
    -- 3: Destroy (Default: 17 Breakdown)
    (3, 16, 16, 0, 0, 1), (3, 17, 16, 0, 0, 1), (3, 50, 16, 0, 0, 1), (3, 51, 16, 0, 0, 1),
    -- 4: Elimination / Annihilation (Default: 1 Port Akaba)
    (4, 1,  16, 0, 0, 1), (4, 2,  16, 0, 0, 1), (4, 3,  16, 0, 0, 1), (4, 4,  16, 0, 0, 1),
    (4, 7,  16, 0, 0, 1), (4, 9,  16, 0, 0, 1), (4, 12, 16, 0, 0, 1), (4, 13, 16, 0, 0, 1),
    (4, 14, 16, 0, 0, 1), (4, 15, 16, 0, 0, 1), (4, 18, 16, 0, 0, 1), (4, 20, 16, 0, 0, 1),
    (4, 23, 16, 0, 0, 1), (4, 24, 16, 0, 0, 1),
    -- 5: Tutorial (Default: 57 Tutorial)
    (5, 57,  1, 0, 0, 1),
    -- 6: Defense (Default: 52 Black Panther)
    (6, 52, 16, 0, 0, 1),
    -- 7: Boss Battle / Dino Escape (Default: 53 Breeding Nest)
    (7, 53, 16, 0, 0, 1), (7, 55, 16, 0, 0, 1), (7, 56, 16, 0, 0, 1),
    -- 8: Cross Counter (Default: 54 DUptown)
    (8, 53, 16, 0, 0, 1), (8, 54, 16, 0, 0, 1), (8, 55, 16, 0, 0, 1), (8, 56, 16, 0, 0, 1),
    -- 9: Convoy Mode (Default: 40 Holiday)
    (9, 38, 16, 0, 0, 1), (9, 40, 16, 0, 0, 1),
    -- 10: AI Mode - Challenge (Default: 1 Port Akaba)
    (10, 1,  16, 0, 0, 1), (10, 2,  16, 0, 0, 1), (10, 3,  16, 0, 0, 1), (10, 4,  16, 0, 0, 1),
    (10, 5,  16, 0, 0, 1), (10, 6,  16, 0, 0, 1), (10, 7,  16, 0, 0, 1), (10, 9,  16, 0, 0, 1),
    (10, 10, 16, 0, 0, 1), (10, 11, 16, 0, 0, 1), (10, 18, 16, 0, 0, 1), (10, 20, 16, 0, 0, 1),
    (10, 22, 16, 0, 0, 1), (10, 25, 16, 0, 0, 1), (10, 27, 16, 0, 0, 1), (10, 28, 16, 0, 0, 1),
    (10, 36, 16, 0, 0, 1), (10, 37, 16, 0, 0, 1),
    -- 11: AI Mode - DieHard (Default: 1 Port Akaba)
    (11, 1,  16, 0, 0, 1), (11, 2,  16, 0, 0, 1), (11, 3,  16, 0, 0, 1), (11, 4,  16, 0, 0, 1),
    (11, 7,  16, 0, 0, 1), (11, 9,  16, 0, 0, 1), (11, 10, 16, 0, 0, 1), (11, 18, 16, 0, 0, 1),
    (11, 20, 16, 0, 0, 1),
    -- 12: AI Mode - Madness (Default: 1 Port Akaba)
    (12, 1,  16, 0, 0, 1), (12, 3,  16, 0, 0, 1), (12, 7,  16, 0, 0, 1), (12, 10, 16, 0, 0, 1),
    (12, 44, 16, 0, 0, 1),
    -- 13: Head Hunter (Default: 1 Port Akaba)
    (13, 1,  16, 0, 0, 1), (13, 2,  16, 0, 0, 1), (13, 3,  16, 0, 0, 1), (13, 4,  16, 0, 0, 1),
    (13, 6,  16, 0, 0, 1), (13, 7,  16, 0, 0, 1), (13, 9,  16, 0, 0, 1), (13, 10, 16, 0, 0, 1),
    (13, 18, 16, 0, 0, 1), (13, 20, 16, 0, 0, 1), (13, 25, 16, 0, 0, 1), (13, 29, 16, 0, 0, 1),
    -- 14: Chaos Mode (Default: 1 Port Akaba)
    (14, 1,  16, 0, 0, 1), (14, 2,  16, 0, 0, 1), (14, 3,  16, 0, 0, 1), (14, 4,  16, 0, 0, 1),
    (14, 7,  16, 0, 0, 1), (14, 9,  16, 0, 0, 1), (14, 10, 16, 0, 0, 1), (14, 12, 16, 0, 0, 1),
    (14, 13, 16, 0, 0, 1), (14, 18, 16, 0, 0, 1), (14, 20, 16, 0, 0, 1),
    -- 15: Space Mode (Default: 1 Port Akaba)
    (15, 1,  16, 0, 0, 1), (15, 2,  16, 0, 0, 1), (15, 4,  16, 0, 0, 1), (15, 7,  16, 0, 0, 1),
    (15, 10, 16, 0, 0, 1), (15, 18, 16, 0, 0, 1), (15, 29, 16, 0, 0, 1),
    -- 16: Sniper Mode (Default: 1 Port Akaba)
    (16, 1,  16, 0, 0, 1), (16, 2,  16, 0, 0, 1), (16, 3,  16, 0, 0, 1), (16, 4,  16, 0, 0, 1),
    (16, 6,  16, 0, 0, 1), (16, 7,  16, 0, 0, 1), (16, 10, 16, 0, 0, 1), (16, 11, 16, 0, 0, 1),
    (16, 12, 16, 0, 0, 1), (16, 13, 16, 0, 0, 1), (16, 18, 16, 0, 0, 1), (16, 20, 16, 0, 0, 1),
    (16, 22, 16, 0, 0, 1), (16, 24, 16, 0, 0, 1), (16, 29, 16, 0, 0, 1),
    -- 17: Shotgun Mode (Default: 1 Port Akaba)
    (17, 1,  16, 0, 0, 1), (17, 2,  16, 0, 0, 1), (17, 3,  16, 0, 0, 1), (17, 4,  16, 0, 0, 1),
    (17, 5,  16, 0, 0, 1), (17, 7,  16, 0, 0, 1), (17, 9,  16, 0, 0, 1), (17, 10, 16, 0, 0, 1),
    (17, 12, 16, 0, 0, 1), (17, 13, 16, 0, 0, 1), (17, 18, 16, 0, 0, 1), (17, 25, 16, 0, 0, 1),
    (17, 36, 16, 0, 0, 1),
    -- 18: Knuckle Mode (Default: 1 Port Akaba)
    (18, 1,  16, 0, 0, 1), (18, 2,  16, 0, 0, 1), (18, 3,  16, 0, 0, 1), (18, 4,  16, 0, 0, 1),
    (18, 7,  16, 0, 0, 1), (18, 9,  16, 0, 0, 1), (18, 10, 16, 0, 0, 1), (18, 18, 16, 0, 0, 1),
    (18, 21, 16, 0, 0, 1), (18, 29, 16, 0, 0, 1),
    -- 19: Pistol Mode (Default: 1 Port Akaba)
    (19, 1,  16, 0, 0, 1), (19, 2,  16, 0, 0, 1), (19, 3,  16, 0, 0, 1), (19, 4,  16, 0, 0, 1),
    (19, 7,  16, 0, 0, 1), (19, 9,  16, 0, 0, 1), (19, 10, 16, 0, 0, 1), (19, 12, 16, 0, 0, 1),
    (19, 13, 16, 0, 0, 1), (19, 18, 16, 0, 0, 1),
    -- 20: RPG Mode (Default: 1 Port Akaba)
    (20, 1,  16, 0, 0, 1), (20, 2,  16, 0, 0, 1), (20, 4,  16, 0, 0, 1), (20, 6,  16, 0, 0, 1),
    (20, 7,  16, 0, 0, 1), (20, 10, 16, 0, 0, 1), (20, 11, 16, 0, 0, 1), (20, 18, 16, 0, 0, 1),
    (20, 20, 16, 0, 0, 1), (20, 29, 16, 0, 0, 1)
) AS src (RuleIdx, StageUID, MaxPerson, Event, Mark, IsOpen)
ON target.RuleIdx = src.RuleIdx AND target.StageUID = src.StageUID
WHEN MATCHED THEN
    UPDATE SET
        MaxPerson = src.MaxPerson,
        Event     = src.Event,
        Mark      = src.Mark,
        IsOpen    = src.IsOpen
WHEN NOT MATCHED THEN
    INSERT (RuleIdx, StageUID, MaxPerson, Event, Mark, IsOpen)
    VALUES (src.RuleIdx, src.StageUID, src.MaxPerson, src.Event, src.Mark, src.IsOpen);
GO

IF OBJECT_ID(N'dbo.MapRandomProbability', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.MapRandomProbability (
        RuleIdx    TINYINT  NOT NULL,
        StageUID   TINYINT  NOT NULL,
        MaxPerson  TINYINT  NOT NULL,
        Percentage SMALLINT NOT NULL
    );
END
GO

IF OBJECT_ID(N'dbo.DefaultItem', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.DefaultItem (
        Idx     INT     NOT NULL IDENTITY(1,1) PRIMARY KEY,
        ui8Type TINYINT NOT NULL,
        TItemID INT     NOT NULL
    );
END
GO

IF OBJECT_ID(N'dbo.ShopGiftStat', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.ShopGiftStat (
        StatDate SMALLDATETIME NOT NULL,
        RankNo   TINYINT       NOT NULL,
        GiftID   INT           NOT NULL
    );
END
GO

IF OBJECT_ID(N'dbo.LobbyNotice', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.LobbyNotice (
        NoticeType INT           NOT NULL PRIMARY KEY, -- 3=NOTICE_TYPE_SLIDING, 4=NOTICE_TYPE_CHAT
        NoticeText NVARCHAR(255) NOT NULL,
        RGB        INT           NOT NULL DEFAULT(16777215)
    );
END
GO

IF NOT EXISTS (SELECT 1 FROM dbo.LobbyNotice)
BEGIN
    INSERT INTO dbo.LobbyNotice (NoticeType, NoticeText, RGB)
    VALUES
        (3, N'Welcome to Point Blank Local Dev Server!', 16777215),
        (4, N'Point Blank Dev Server Online.', 65280);
END
GO

IF OBJECT_ID(N'dbo.ChatHack', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.ChatHack (
        Size      TINYINT NOT NULL,
        Count     TINYINT NOT NULL,
        Time      TINYINT NOT NULL,
        LimitTime INT     NOT NULL
    );
END
GO

IF NOT EXISTS (SELECT 1 FROM dbo.ChatHack)
BEGIN
    INSERT INTO dbo.ChatHack (Size, Count, Time, LimitTime)
    VALUES (5, 5, 5, 10);
END
GO

IF OBJECT_ID(N'dbo.BillingURLList', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.BillingURLList (
        LinkMethod INT           NOT NULL PRIMARY KEY,
        BillingURL NVARCHAR(255) NOT NULL
    );
END
GO

IF OBJECT_ID(N'dbo.URLList', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.URLList (
        URLType INT           NOT NULL,
        URLData INT           NOT NULL DEFAULT(0),
        URLText NVARCHAR(255) NOT NULL
    );
END
GO

-------------------------------------------------------------------------------
-- 3. Stored Procedures expected by ControlServer (LoadOptionDB.cpp)
-------------------------------------------------------------------------------

-- 3.1 usp_Config_scan (_LoadFixBasic)
IF OBJECT_ID(N'dbo.usp_Config_scan', N'P') IS NOT NULL DROP PROCEDURE dbo.usp_Config_scan;
GO
CREATE PROCEDURE dbo.usp_Config_scan
AS
BEGIN
    SET NOCOUNT ON;
    SELECT TOP 1
        QuestEvent,
        ClanMaxCount,
        ui8Version,
        ui8AASEnableFlag,
        ui16AASProhibitionFlag,
        ui16AASDailyUsageMaxMin,
        ui16AASDailyUsageResetTime,
        ui64AASAppointedTimeTable,
        LocalCode,
        CAST(0  AS TINYINT) AS GiftShopRank,
        CAST(10 AS TINYINT) AS MultiWeaponCount
    FROM dbo.TPBF_Basic;
END
GO

-- 3.2 usp_MapRule_scan (_LoadMap)
IF OBJECT_ID(N'dbo.usp_MapRule_scan', N'P') IS NOT NULL DROP PROCEDURE dbo.usp_MapRule_scan;
GO
CREATE PROCEDURE dbo.usp_MapRule_scan
AS
BEGIN
    SET NOCOUNT ON;
    SELECT RuleIdx, RuleName, StageMode, WeaponRestriction, AIUse, ClanMatch, AtkDefChange, DefaultStage, MinorRules, RuleLabel
    FROM dbo.MapRule
    ORDER BY RuleIdx ASC;
END
GO

-- 3.3 usp_MapStage_scan (_LoadMap)
IF OBJECT_ID(N'dbo.usp_MapStage_scan', N'P') IS NOT NULL DROP PROCEDURE dbo.usp_MapStage_scan;
GO
CREATE PROCEDURE dbo.usp_MapStage_scan
AS
BEGIN
    SET NOCOUNT ON;
    SELECT StageUID, StageName, CodeName, Priority
    FROM dbo.MapStage
    ORDER BY StageUID ASC;
END
GO

-- 3.4 usp_MapRuleStageMatching_sel (_LoadMap)
IF OBJECT_ID(N'dbo.usp_MapRuleStageMatching_sel', N'P') IS NOT NULL DROP PROCEDURE dbo.usp_MapRuleStageMatching_sel;
GO
CREATE PROCEDURE dbo.usp_MapRuleStageMatching_sel
AS
BEGIN
    SET NOCOUNT ON;
    SELECT RuleIdx, StageUID, MaxPerson, Event, Mark
    FROM dbo.MapRuleStageMatching
    WHERE IsOpen = 1
    ORDER BY RuleIdx ASC, StageUID ASC;
END
GO

-- 3.5 usp_MapRandomProbability_scan (_LoadRandomMap)
IF OBJECT_ID(N'dbo.usp_MapRandomProbability_scan', N'P') IS NOT NULL DROP PROCEDURE dbo.usp_MapRandomProbability_scan;
GO
CREATE PROCEDURE dbo.usp_MapRandomProbability_scan
AS
BEGIN
    SET NOCOUNT ON;
    SELECT RuleIdx, StageUID, MaxPerson, Percentage
    FROM dbo.MapRandomProbability
    ORDER BY RuleIdx ASC, MaxPerson ASC, StageUID ASC;
END
GO

-- 3.6 usp_MissionCard_scan (_LoadMissionCard)
IF OBJECT_ID(N'dbo.usp_MissionCard_scan', N'P') IS NOT NULL DROP PROCEDURE dbo.usp_MissionCard_scan;
GO
CREATE PROCEDURE dbo.usp_MissionCard_scan
AS
BEGIN
    SET NOCOUNT ON;
    SELECT Active, Type
    FROM dbo.TPBF_MissionCard;
END
GO

-- 3.7 usp_EventDailyGift_scan & usp_EventDailyGiftReward_scan (_LoadDailyGift)
IF OBJECT_ID(N'dbo.usp_EventDailyGift_scan', N'P') IS NOT NULL DROP PROCEDURE dbo.usp_EventDailyGift_scan;
GO
CREATE PROCEDURE dbo.usp_EventDailyGift_scan
AS
BEGIN
    SET NOCOUNT ON;
    EXEC dbo.usp_ODailyGiftInfo_scan;
END
GO

IF OBJECT_ID(N'dbo.usp_EventDailyGiftReward_scan', N'P') IS NOT NULL DROP PROCEDURE dbo.usp_EventDailyGiftReward_scan;
GO
CREATE PROCEDURE dbo.usp_EventDailyGiftReward_scan
AS
BEGIN
    SET NOCOUNT ON;
    EXEC dbo.usp_ODailyGiftGoods_scan;
END
GO

-- 3.8 usp_EventAttendance_sel_All & usp_EventAttendanceReward_sel_All (_LoadAttendance)
IF OBJECT_ID(N'dbo.usp_EventAttendance_sel_All', N'P') IS NOT NULL DROP PROCEDURE dbo.usp_EventAttendance_sel_All;
GO
CREATE PROCEDURE dbo.usp_EventAttendance_sel_All
    @dtNow SMALLDATETIME = NULL
AS
BEGIN
    SET NOCOUNT ON;
    IF @dtNow IS NULL SET @dtNow = GETDATE();
    SELECT
        i32AttendanceUID,
        strAttendanceName,
        dtStartDate,
        dtEndDate,
        ui8DayCNT,
        bRepeat,
        bReset,
        dtStartDate AS dtConditionDate
    FROM dbo.OAttendanceDate
    WHERE bEnable = 1 AND dtEndDate >= @dtNow
    ORDER BY dtStartDate ASC;
END
GO

IF OBJECT_ID(N'dbo.usp_EventAttendanceReward_sel_All', N'P') IS NOT NULL DROP PROCEDURE dbo.usp_EventAttendanceReward_sel_All;
GO
CREATE PROCEDURE dbo.usp_EventAttendanceReward_sel_All
    @i32AttendanceUID INT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT ui8GoodsOrder, i32GoodsID
    FROM dbo.OAttendanceGoodsID
    WHERE i32AttendanceUID = @i32AttendanceUID
    ORDER BY ui8GoodsOrder ASC;
END
GO

-- 3.9 usp_MedalEvent_scan (_LoadMedal)
IF OBJECT_ID(N'dbo.usp_MedalEvent_scan', N'P') IS NOT NULL DROP PROCEDURE dbo.usp_MedalEvent_scan;
GO
CREATE PROCEDURE dbo.usp_MedalEvent_scan
AS
BEGIN
    SET NOCOUNT ON;
    SELECT TOP 1 ui8MedalEnable, sdtEventMedalSetStartTime, sdtEventMedalSetEndTime, i16EventMedalSetIdx
    FROM dbo.TPBF_Medal;
END
GO

-- 3.10 usp_DefaultItem_scan (_LoadDefaultItem)
IF OBJECT_ID(N'dbo.usp_DefaultItem_scan', N'P') IS NOT NULL DROP PROCEDURE dbo.usp_DefaultItem_scan;
GO
CREATE PROCEDURE dbo.usp_DefaultItem_scan
AS
BEGIN
    SET NOCOUNT ON;
    SELECT Idx, ui8Type, TItemID
    FROM dbo.DefaultItem
    ORDER BY Idx ASC;
END
GO

-- 3.11 usp_ShopGiftStat_scan (_LoadGiftBuyRanking)
IF OBJECT_ID(N'dbo.usp_ShopGiftStat_scan', N'P') IS NOT NULL DROP PROCEDURE dbo.usp_ShopGiftStat_scan;
GO
CREATE PROCEDURE dbo.usp_ShopGiftStat_scan
    @i32TopCount INT = 5
AS
BEGIN
    SET NOCOUNT ON;
    SELECT TOP (@i32TopCount) StatDate, RankNo, GiftID
    FROM dbo.ShopGiftStat
    ORDER BY StatDate DESC, RankNo ASC;
END
GO

-- 3.12 Gacha SP aliases (_LoadGachaSystem)
IF OBJECT_ID(N'dbo.usp_GachaMessage_scan', N'P') IS NOT NULL DROP PROCEDURE dbo.usp_GachaMessage_scan;
GO
CREATE PROCEDURE dbo.usp_GachaMessage_scan
AS
BEGIN
    SET NOCOUNT ON;
    EXEC dbo.usp_LuckyItemAction_scan;
END
GO

IF OBJECT_ID(N'dbo.usp_GachaBasic_sel_All', N'P') IS NOT NULL DROP PROCEDURE dbo.usp_GachaBasic_sel_All;
GO
CREATE PROCEDURE dbo.usp_GachaBasic_sel_All
AS
BEGIN
    SET NOCOUNT ON;
    EXEC dbo.usp_LuckyItem_scan;
END
GO

IF OBJECT_ID(N'dbo.usp_GachaWinItem_sel_All', N'P') IS NOT NULL DROP PROCEDURE dbo.usp_GachaWinItem_sel_All;
GO
CREATE PROCEDURE dbo.usp_GachaWinItem_sel_All
    @ui8Group TINYINT
AS
BEGIN
    SET NOCOUNT ON;
    EXEC dbo.usp_LuckyItemWin_sel @ui8Group;
END
GO

IF OBJECT_ID(N'dbo.usp_GachaBustNormal_sel_All', N'P') IS NOT NULL DROP PROCEDURE dbo.usp_GachaBustNormal_sel_All;
GO
CREATE PROCEDURE dbo.usp_GachaBustNormal_sel_All
    @i32ItemKey INT
AS
BEGIN
    SET NOCOUNT ON;
    EXEC dbo.usp_LuckyItemBustNormal_sel @i32ItemKey;
END
GO

IF OBJECT_ID(N'dbo.usp_GachaBustRandom_sel_All', N'P') IS NOT NULL DROP PROCEDURE dbo.usp_GachaBustRandom_sel_All;
GO
CREATE PROCEDURE dbo.usp_GachaBustRandom_sel_All
    @ui8Group TINYINT
AS
BEGIN
    SET NOCOUNT ON;
    EXEC dbo.usp_LuckyItemBustRandom_sel @ui8Group;
END
GO

-- 3.13 usp_ChatHack_scan (_LoadChatHack)
IF OBJECT_ID(N'dbo.usp_ChatHack_scan', N'P') IS NOT NULL DROP PROCEDURE dbo.usp_ChatHack_scan;
GO
CREATE PROCEDURE dbo.usp_ChatHack_scan
AS
BEGIN
    SET NOCOUNT ON;
    SELECT TOP 1 Size, Count, Time, LimitTime
    FROM dbo.ChatHack;
END
GO

-- 3.14 usp_LobbyNotice_scan (_LoadGameNotice)
IF OBJECT_ID(N'dbo.usp_LobbyNotice_scan', N'P') IS NOT NULL DROP PROCEDURE dbo.usp_LobbyNotice_scan;
GO
CREATE PROCEDURE dbo.usp_LobbyNotice_scan
AS
BEGIN
    SET NOCOUNT ON;
    SELECT NoticeType, NoticeText, RGB
    FROM dbo.LobbyNotice;
END
GO

-- 3.15 usp_BillingURLList_scan (_LoadBillingURL)
IF OBJECT_ID(N'dbo.usp_BillingURLList_scan', N'P') IS NOT NULL DROP PROCEDURE dbo.usp_BillingURLList_scan;
GO
CREATE PROCEDURE dbo.usp_BillingURLList_scan
AS
BEGIN
    SET NOCOUNT ON;
    SELECT LinkMethod, BillingURL
    FROM dbo.BillingURLList;
END
GO

-- 3.16 usp_OptionVersion_scan (GetControlVersion)
IF OBJECT_ID(N'dbo.usp_OptionVersion_scan', N'P') IS NOT NULL DROP PROCEDURE dbo.usp_OptionVersion_scan;
GO
CREATE PROCEDURE dbo.usp_OptionVersion_scan
AS
BEGIN
    SET NOCOUNT ON;
    SELECT ISNULL(MAX(Idx), 1) AS Version
    FROM dbo.TPBC_ChangeLog;
END
GO

-- 3.17 usp_ConfigSync_scan (_LoadChangeBasic)
IF OBJECT_ID(N'dbo.usp_ConfigSync_scan', N'P') IS NOT NULL DROP PROCEDURE dbo.usp_ConfigSync_scan;
GO
CREATE PROCEDURE dbo.usp_ConfigSync_scan
AS
BEGIN
    SET NOCOUNT ON;
    SELECT TOP 1
        NewUserPoint,
        CAST(ClanCreateRank AS INT) AS ClanCreateRank,
        ClanCreatePoint,
        ClanDefalutMemberCnt
    FROM dbo.TPBC_Basic;
END
GO

-- 3.18 usp_EventBoost_scan (_LoadBoostEvent)
IF OBJECT_ID(N'dbo.usp_EventBoost_scan', N'P') IS NOT NULL DROP PROCEDURE dbo.usp_EventBoost_scan;
GO
CREATE PROCEDURE dbo.usp_EventBoost_scan
AS
BEGIN
    SET NOCOUNT ON;
    EXEC dbo.usp_BoostEvent_AllLoclae_scan;
END
GO

-- 3.19 usp_MacAddress_scan (_LoadMACAddress)
IF OBJECT_ID(N'dbo.usp_MacAddress_scan', N'P') IS NOT NULL DROP PROCEDURE dbo.usp_MacAddress_scan;
GO
CREATE PROCEDURE dbo.usp_MacAddress_scan
AS
BEGIN
    SET NOCOUNT ON;
    SELECT MacAddress
    FROM dbo.TPBC_Mac
    ORDER BY Idx ASC;
END
GO

-- 3.20 usp_Notice_scan (_LoadNotice)
IF OBJECT_ID(N'dbo.usp_Notice_scan', N'P') IS NOT NULL DROP PROCEDURE dbo.usp_Notice_scan;
GO
CREATE PROCEDURE dbo.usp_Notice_scan
AS
BEGIN
    SET NOCOUNT ON;
    SELECT TOP 5 Active, RepeatTime, Text, BeginTime, FinishTime
    FROM dbo.TPBC_Notice
    ORDER BY Idx ASC;
END
GO

-- 3.21 usp_EventNewUser_scan (_LoadNewUserEvent)
IF OBJECT_ID(N'dbo.usp_EventNewUser_scan', N'P') IS NOT NULL DROP PROCEDURE dbo.usp_EventNewUser_scan;
GO
CREATE PROCEDURE dbo.usp_EventNewUser_scan
AS
BEGIN
    SET NOCOUNT ON;
    EXEC dbo.usp_NewUserEvent_AllLoclae_scan;
END
GO

-- 3.22 usp_EventLogin_scan (_LoadLoginEvent)
IF OBJECT_ID(N'dbo.usp_EventLogin_scan', N'P') IS NOT NULL DROP PROCEDURE dbo.usp_EventLogin_scan;
GO
CREATE PROCEDURE dbo.usp_EventLogin_scan
AS
BEGIN
    SET NOCOUNT ON;
    EXEC dbo.usp_LoginEvent_AllLoclae_scan;
END
GO

-- 3.23 usp_EventRankUp_scan (_LoadRankUpItem)
IF OBJECT_ID(N'dbo.usp_EventRankUp_scan', N'P') IS NOT NULL DROP PROCEDURE dbo.usp_EventRankUp_scan;
GO
CREATE PROCEDURE dbo.usp_EventRankUp_scan
AS
BEGIN
    SET NOCOUNT ON;
    SELECT iRank, iItemGoodsID1, iItemGoodsID2, iItemGoodsID3, iItemGoodsID4
    FROM dbo.TPBF_RankUpItem
    ORDER BY iRank ASC;
END
GO

-- 3.24 usp_AllowIP_scan & usp_AllowNation_scan (_LoadIPBlock)
IF OBJECT_ID(N'dbo.usp_AllowIP_scan', N'P') IS NOT NULL DROP PROCEDURE dbo.usp_AllowIP_scan;
GO
CREATE PROCEDURE dbo.usp_AllowIP_scan
AS
BEGIN
    SET NOCOUNT ON;
    EXEC dbo.usp_IPWhite_scan;
END
GO

IF OBJECT_ID(N'dbo.usp_AllowNation_scan', N'P') IS NOT NULL DROP PROCEDURE dbo.usp_AllowNation_scan;
GO
CREATE PROCEDURE dbo.usp_AllowNation_scan
AS
BEGIN
    SET NOCOUNT ON;
    EXEC dbo.usp_NationWhite_scan;
END
GO

-- 3.25 usp_ChannelType_scan_UserCount (_LoadNowChannelUserCount)
IF OBJECT_ID(N'dbo.usp_ChannelType_scan_UserCount', N'P') IS NOT NULL DROP PROCEDURE dbo.usp_ChannelType_scan_UserCount;
GO
CREATE PROCEDURE dbo.usp_ChannelType_scan_UserCount
AS
BEGIN
    SET NOCOUNT ON;
    EXEC dbo.usp_NowChannelUserCount_scan;
END
GO

-- 3.26 usp_URLList_scan (_LoadURLList)
IF OBJECT_ID(N'dbo.usp_URLList_scan', N'P') IS NOT NULL DROP PROCEDURE dbo.usp_URLList_scan;
GO
CREATE PROCEDURE dbo.usp_URLList_scan
AS
BEGIN
    SET NOCOUNT ON;
    SELECT URLType, URLData, URLText
    FROM dbo.URLList;
END
GO

-- 3.27 usp_ShopTagPriority_scan (_LoadTagPriority)
IF OBJECT_ID(N'dbo.usp_ShopTagPriority_scan', N'P') IS NOT NULL DROP PROCEDURE dbo.usp_ShopTagPriority_scan;
GO
CREATE PROCEDURE dbo.usp_ShopTagPriority_scan
AS
BEGIN
    SET NOCOUNT ON;
    SELECT CAST(TagNo AS TINYINT) AS TagNo
    FROM dbo.ShopTagPriority
    ORDER BY Priority ASC;
END
GO

-- 3.28 usp_WebToolUser_sel (ControlTool / Admin Login)
IF OBJECT_ID(N'dbo.usp_WebToolUser_sel', N'P') IS NOT NULL DROP PROCEDURE dbo.usp_WebToolUser_sel;
GO
CREATE PROCEDURE dbo.usp_WebToolUser_sel
    @strID NVARCHAR(50),
    @strPW NVARCHAR(50)
AS
BEGIN
    SET NOCOUNT ON;
    SELECT CAST(AuthService AS INT) AS AuthService
    FROM dbo.PB_BT_ToolUserAuth
    WHERE UserID = @strID AND PW = @strPW;
END
GO

PRINT N'PBOption compatibility patch applied successfully.';
GO
