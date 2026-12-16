USE [PBUser]
GO

/* ============================================================================
   Compatibility Patch for PBUser (2015-02 SQL schema -> 2016 Server Source)
   - Creates clean character/weapon tables & adds missing Assist/Muzzle columns
   - Creates all Login, UID, Nickname, Character, Load, and Save SPs expected
     by TransServer (PBTransDlg.exe)
   - Safe to re-run (idempotent)
   ============================================================================ */

-------------------------------------------------------------------------------
-- 1. Missing tables / columns
-------------------------------------------------------------------------------
IF OBJECT_ID(N'dbo.PB_GT_UCharacter', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.PB_GT_UCharacter (
        USN            BIGINT        NOT NULL,
        CharaSlot      TINYINT       NOT NULL,
        WeaponDBIdx    INT           NOT NULL DEFAULT(0),
        CharaDBIdx     INT           NOT NULL DEFAULT(0),
        Class          TINYINT       NOT NULL DEFAULT(0),
        CharName       NVARCHAR(50)  NOT NULL DEFAULT(N''),
        HeadGearIdx    INT           NOT NULL DEFAULT(0),
        FaceGearIdx    INT           NOT NULL DEFAULT(0),
        BeretIdx       INT           NOT NULL DEFAULT(0),
        UpperIdx       INT           NOT NULL DEFAULT(0),
        LowerIdx       INT           NOT NULL DEFAULT(0),
        GloveIdx       INT           NOT NULL DEFAULT(0),
        BeltIdx        INT           NOT NULL DEFAULT(0),
        HolsterIdx     INT           NOT NULL DEFAULT(0),
        SkinIdx        INT           NOT NULL DEFAULT(0),
        BattleTime     INT           NOT NULL DEFAULT(0),
        MainSkill      INT           NOT NULL DEFAULT(0),
        AssistSkill    INT           NOT NULL DEFAULT(0),
        CommonSkill    INT           NOT NULL DEFAULT(0),
        SkillRelTime   INT           NOT NULL DEFAULT(0),
        [Enable]       TINYINT       NOT NULL DEFAULT(1),
        CreateDate     SMALLDATETIME NOT NULL DEFAULT(GETDATE()),
        PRIMARY KEY (USN, CharaSlot)
    );
END
GO

IF OBJECT_ID(N'dbo.PB_GT_UWeapon', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.PB_GT_UWeapon (
        WeaponDBIdx    INT NOT NULL IDENTITY(1,1) PRIMARY KEY,
        PrimaryIdx     INT NOT NULL DEFAULT(0),
        SecondaryIdx   INT NOT NULL DEFAULT(0),
        MeleeIdx       INT NOT NULL DEFAULT(0),
        Throwing1Idx   INT NOT NULL DEFAULT(0),
        Throwing2Idx   INT NOT NULL DEFAULT(0)
    );
END
GO

IF COL_LENGTH(N'dbo.AccountItemData', N'MuzzleFlashColor') IS NULL
BEGIN
    ALTER TABLE dbo.AccountItemData ADD MuzzleFlashColor SMALLINT NOT NULL CONSTRAINT DF_AccountItemData_Muzzle DEFAULT(0);
END
GO

IF COL_LENGTH(N'dbo.PB_GT_UUserRecord', N'i32Assist') IS NULL
BEGIN
    ALTER TABLE dbo.PB_GT_UUserRecord ADD i32Assist INT NOT NULL CONSTRAINT DF_UUserRecord_Assist DEFAULT(0);
END
GO

IF COL_LENGTH(N'dbo.PB_GT_UUserDailyRecord', N'AssistCNT') IS NULL
BEGIN
    ALTER TABLE dbo.PB_GT_UUserDailyRecord ADD AssistCNT INT NOT NULL CONSTRAINT DF_UUserDailyRecord_Assist DEFAULT(0);
END
GO

IF COL_LENGTH(N'dbo.PB_GT_UCommonEquip', N'EquipBlueSlot') IS NULL
BEGIN
    ALTER TABLE dbo.PB_GT_UCommonEquip ADD EquipBlueSlot TINYINT NOT NULL CONSTRAINT DF_UCommonEquip_Blue DEFAULT(1);
END
GO

-------------------------------------------------------------------------------
-- 2. UID & Account Stored Procedures (ModuleDBUID.cpp)
-------------------------------------------------------------------------------

-- 2.1 usp_Account_ins_UIDCreateInter_BirthDay
IF OBJECT_ID(N'dbo.usp_Account_ins_UIDCreateInter_BirthDay', N'P') IS NOT NULL DROP PROCEDURE dbo.usp_Account_ins_UIDCreateInter_BirthDay;
GO
CREATE PROCEDURE dbo.usp_Account_ins_UIDCreateInter_BirthDay
    @strID NVARCHAR(50)
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM dbo.TUserIdx WHERE id = @strID)
    BEGIN
        INSERT INTO dbo.TUserIdx (id, Pass, blockdate, isblock, comment, BlockStartDate, BirthDay)
        VALUES (@strID, N'', '2000-01-01 00:00', 0, N'', '2000-01-01 00:00', 19900101);
    END

    SELECT TOP 1
        1 AS Result,
        idx,
        blockdate,
        ISNULL(comment, N'') AS comment,
        0 AS PenaltyAmount,
        BirthDay
    FROM dbo.TUserIdx
    WHERE id = @strID;
END
GO

-- 2.2 usp_Account_ins_UIDCreateExter_BirthDay
IF OBJECT_ID(N'dbo.usp_Account_ins_UIDCreateExter_BirthDay', N'P') IS NOT NULL DROP PROCEDURE dbo.usp_Account_ins_UIDCreateExter_BirthDay;
GO
CREATE PROCEDURE dbo.usp_Account_ins_UIDCreateExter_BirthDay
    @i64UID BIGINT,
    @strID  NVARCHAR(50)
AS
BEGIN
    SET NOCOUNT ON;
    EXEC dbo.usp_Account_ins_UIDCreateInter_BirthDay @strID;
END
GO

-- 2.3 usp_AccountItemData_sel
IF OBJECT_ID(N'dbo.usp_AccountItemData_sel', N'P') IS NOT NULL DROP PROCEDURE dbo.usp_AccountItemData_sel;
GO
CREATE PROCEDURE dbo.usp_AccountItemData_sel
    @i64UID BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT
        NicknameColor,
        DisguiseRank,
        DisguiseRank_AprilFool,
        FakeNick,
        CrossHairColor,
        ChattingColor,
        ISNULL(MuzzleFlashColor, 0) AS MuzzleFlashColor
    FROM dbo.AccountItemData
    WHERE [UID] = @i64UID;
END
GO

-- 2.4 usp_Account_upd_Birthday
IF OBJECT_ID(N'dbo.usp_Account_upd_Birthday', N'P') IS NOT NULL DROP PROCEDURE dbo.usp_Account_upd_Birthday;
GO
CREATE PROCEDURE dbo.usp_Account_upd_Birthday
    @i64UID   BIGINT,
    @BirthDay INT
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE dbo.TUserIdx SET BirthDay = @BirthDay WHERE idx = @i64UID;
    SELECT 1 AS Result;
END
GO

-------------------------------------------------------------------------------
-- 3. User Load Stored Procedures (ModuleDBUserLoad.cpp)
-------------------------------------------------------------------------------

-- 3.1 usp_Basic_sel (27 columns)
IF OBJECT_ID(N'dbo.usp_Basic_sel', N'P') IS NOT NULL DROP PROCEDURE dbo.usp_Basic_sel;
GO
CREATE PROCEDURE dbo.usp_Basic_sel
    @i64UID BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT
        strUNickname,
        i32EXP,
        i32Point,
        i32RANK,
        sdtCreat,
        i32ConnectCNT,
        i32ConnectTime,
        sdtLogin,
        sdtLogout,
        i32KeepRank,
        ui8ESportLevel,
        i32AbusingCNT,
        sdtEventItem,
        ui8Tutorialing,
        i32TotalBattleTime,
        sdtLastBuyCash,
        ui64GuideComplete,
        ui8ReportCount,
        ui32ClanMark,
        strClanName,
        ui16AASAccMin,
        ISNULL(ui8AuthLevel, 0)      AS ui8AuthLevel,
        ISNULL(ui8SpecialAbility, 0) AS ui8SpecialAbility,
        sdtChatBlockDate,
        i32Coin,
        sdtClanRanking,
        VoteCount
    FROM dbo.PB_GT_UUserInfo
    WHERE USN = @i64UID;
END
GO

-- 3.2 usp_EventLoginState_sel
IF OBJECT_ID(N'dbo.usp_EventLoginState_sel', N'P') IS NOT NULL DROP PROCEDURE dbo.usp_EventLoginState_sel;
GO
CREATE PROCEDURE dbo.usp_EventLoginState_sel
    @i64UID BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT EventType, EventDate
    FROM dbo.UserLoginEvent
    WHERE USN = @i64UID;
END
GO

-- 3.3 usp_UAttendanceUser_sel_Dormant (MUST always return 1 row!)
IF OBJECT_ID(N'dbo.usp_UAttendanceUser_sel_Dormant', N'P') IS NOT NULL DROP PROCEDURE dbo.usp_UAttendanceUser_sel_Dormant;
GO
CREATE PROCEDURE dbo.usp_UAttendanceUser_sel_Dormant
    @i64UID  BIGINT,
    @ui8Type TINYINT = 0
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM dbo.UAttendanceUser WHERE i64UserUID = @i64UID)
    BEGIN
        SELECT TOP 1
            i32AttendanceUID,
            CAST(i32ConnectCNT AS TINYINT),
            CAST(i32GetGoodsCNT AS TINYINT),
            i32AttendanceTime,
            CAST(0 AS TINYINT),
            @ui8Type,
            CAST(0 AS BIT)
        FROM dbo.UAttendanceUser
        WHERE i64UserUID = @i64UID;
    END
    ELSE
    BEGIN
        SELECT
            0 AS Ver,
            CAST(0 AS TINYINT) AS DayCnt,
            CAST(0 AS TINYINT) AS ItemCnt,
            0 AS AttTime,
            CAST(0 AS TINYINT) AS ItemNum,
            @ui8Type AS AttType,
            CAST(0 AS BIT) AS IsTarget;
    END
END
GO

-- 3.4 usp_Record_sel (12 columns)
IF OBJECT_ID(N'dbo.usp_Record_sel', N'P') IS NOT NULL DROP PROCEDURE dbo.usp_Record_sel;
GO
CREATE PROCEDURE dbo.usp_Record_sel
    @i64UID BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT
        ui8RecordType,
        i32Match,
        i32Win,
        i32Lose,
        i32Draw,
        i32Kill,
        i32Death,
        i32Headshot,
        i32Disconnect,
        i32dMatch,
        i32dKill,
        ISNULL(i32Assist, 0) AS i32Assist
    FROM dbo.PB_GT_UUserRecord
    WHERE USN = @i64UID;
END
GO

-- 3.5 usp_Equipment_scan
IF OBJECT_ID(N'dbo.usp_Equipment_scan', N'P') IS NOT NULL DROP PROCEDURE dbo.usp_Equipment_scan;
GO
CREATE PROCEDURE dbo.usp_Equipment_scan
    @i64UID BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT
        USN,
        DinoID,
        EquipCharaSlot,
        ISNULL(EquipBlueSlot, 1) AS EquipBlueSlot
    FROM dbo.PB_GT_UCommonEquip
    WHERE USN = @i64UID;
END
GO

-- 3.6 usp_Character_scan (22 columns)
IF OBJECT_ID(N'dbo.usp_Character_scan', N'P') IS NOT NULL DROP PROCEDURE dbo.usp_Character_scan;
GO
CREATE PROCEDURE dbo.usp_Character_scan
    @i64UID BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT
        USN,           -- 0
        CharaSlot,     -- 1
        WeaponDBIdx,   -- 2
        CharaDBIdx,    -- 3
        Class,         -- 4
        CharName,      -- 5
        HeadGearIdx,   -- 6
        FaceGearIdx,   -- 7
        BeretIdx,      -- 8
        UpperIdx,      -- 9
        LowerIdx,      -- 10
        GloveIdx,      -- 11
        BeltIdx,       -- 12
        HolsterIdx,    -- 13
        SkinIdx,       -- 14
        BattleTime,    -- 15
        MainSkill,     -- 16
        AssistSkill,   -- 17
        CommonSkill,   -- 18
        SkillRelTime,  -- 19
        [Enable],      -- 20
        CreateDate     -- 21
    FROM dbo.PB_GT_UCharacter
    WHERE USN = @i64UID
    ORDER BY CharaSlot ASC;
END
GO

-- 3.7 usp_Weapon_scan (6 columns)
IF OBJECT_ID(N'dbo.usp_Weapon_scan', N'P') IS NOT NULL DROP PROCEDURE dbo.usp_Weapon_scan;
GO
CREATE PROCEDURE dbo.usp_Weapon_scan
    @i32WeaponDBIdx INT
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM dbo.PB_GT_UWeapon WHERE WeaponDBIdx = @i32WeaponDBIdx)
    BEGIN
        SELECT WeaponDBIdx, PrimaryIdx, SecondaryIdx, MeleeIdx, Throwing1Idx, Throwing2Idx
        FROM dbo.PB_GT_UWeapon
        WHERE WeaponDBIdx = @i32WeaponDBIdx;
    END
    ELSE
    BEGIN
        SELECT @i32WeaponDBIdx, 0, 0, 0, 0, 0;
    END
END
GO

-- 3.8 usp_MissionCard_sel & usp_MissionCard_mer (loads/saves Mission Cards, Badges, and User Titles)
DECLARE @medalTblIdx INT = 0, @medalTblName NVARCHAR(32), @medalTblSQL NVARCHAR(MAX);
WHILE @medalTblIdx < 10
BEGIN
    SET @medalTblName = N'TUserCh_Medal' + CAST(@medalTblIdx AS NCHAR(1));
    IF OBJECT_ID(N'dbo.' + @medalTblName, N'U') IS NULL
    BEGIN
        SET @medalTblSQL = N'
            CREATE TABLE dbo.' + @medalTblName + N' (
                [UID]        BIGINT     NOT NULL PRIMARY KEY,
                [iMiniature] INT        NOT NULL DEFAULT(0),
                [iInsignia]  INT        NOT NULL DEFAULT(0),
                [iMedal]     INT        NOT NULL DEFAULT(0),
                [iMaster]    INT        NOT NULL DEFAULT(0),
                [iUserTitle] BIGINT     NOT NULL DEFAULT(0),
                [Mission00]  BINARY(40) NULL,
                [Mission01]  BINARY(40) NULL,
                [Mission02]  BINARY(40) NULL,
                [Mission03]  BINARY(40) NULL,
                [MissionIng] BINARY(89) NULL,
                [eventdate]  INT        NOT NULL DEFAULT(0),
                [userTitle1] TINYINT    NOT NULL DEFAULT(0),
                [userTitle2] TINYINT    NOT NULL DEFAULT(0),
                [userTitle3] TINYINT    NOT NULL DEFAULT(0)
            );';
        EXEC sp_executesql @medalTblSQL;
    END
    SET @medalTblIdx = @medalTblIdx + 1;
END
GO

IF OBJECT_ID(N'dbo.usp_MissionCard_sel', N'P') IS NOT NULL DROP PROCEDURE dbo.usp_MissionCard_sel;
GO
CREATE PROCEDURE dbo.usp_MissionCard_sel
    @i32ThreadIdx INT,
    @i64UID       BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @strTable NVARCHAR(32) = N'dbo.TUserCh_Medal' + CAST(ABS(@i64UID) % 10 AS NCHAR(1));
    DECLARE @bExists TINYINT = 0;
    DECLARE @sqlCheck NVARCHAR(256) = N'SELECT @bExists = 1 FROM ' + @strTable + N' WHERE [UID] = @i64UID;';

    EXEC sp_executesql @sqlCheck, N'@i64UID BIGINT, @bExists TINYINT OUTPUT', @i64UID = @i64UID, @bExists = @bExists OUTPUT;

    IF @bExists = 1
    BEGIN
        DECLARE @sqlSel NVARCHAR(1000) = N'
            SELECT
                1 AS Result,
                ISNULL(Mission00,  CAST(0 AS BINARY(40))) AS Mission00,
                ISNULL(Mission01,  CAST(0 AS BINARY(40))) AS Mission01,
                ISNULL(Mission02,  CAST(0 AS BINARY(40))) AS Mission02,
                ISNULL(Mission03,  CAST(0 AS BINARY(40))) AS Mission03,
                ISNULL(MissionIng, CAST(0 AS BINARY(89))) AS MissionIng,
                iMiniature,
                iInsignia,
                iMedal,
                iMaster,
                eventdate,
                iUserTitle,
                userTitle1,
                userTitle2,
                userTitle3
            FROM ' + @strTable + N'
            WHERE [UID] = @i64UID;';
        EXEC sp_executesql @sqlSel, N'@i64UID BIGINT', @i64UID = @i64UID;
    END
    ELSE
    BEGIN
        SELECT 2 AS Result;
    END
END
GO

IF OBJECT_ID(N'dbo.usp_MissionCard_mer', N'P') IS NOT NULL DROP PROCEDURE dbo.usp_MissionCard_mer;
GO
CREATE PROCEDURE dbo.usp_MissionCard_mer
    @i32ThreadIdx        INT,
    @i32Miniature        INT,
    @i32Insignia         INT,
    @i32Order            INT,
    @i32Master           INT,
    @i64GainUserTitle    BIGINT,
    @binMission0         BINARY(40),
    @binMission1         BINARY(40),
    @binMission2         BINARY(40),
    @binMission3         BINARY(40),
    @binMissionIng       BINARY(89),
    @i32QuestEventDate   INT,
    @ui8EquipUserTitle0  TINYINT,
    @ui8EquipUserTitle1  TINYINT,
    @ui8EquipUserTitle2  TINYINT,
    @i64UID              BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        DECLARE @strTable NVARCHAR(32) = N'dbo.TUserCh_Medal' + CAST(ABS(@i64UID) % 10 AS NCHAR(1));
        DECLARE @sqlMer NVARCHAR(2000) = N'
            IF EXISTS (SELECT 1 FROM ' + @strTable + N' WHERE [UID] = @i64UID)
            BEGIN
                UPDATE ' + @strTable + N'
                SET iMiniature = @i32Miniature,
                    iInsignia  = @i32Insignia,
                    iMedal     = @i32Order,
                    iMaster    = @i32Master,
                    iUserTitle = @i64GainUserTitle,
                    Mission00  = @binMission0,
                    Mission01  = @binMission1,
                    Mission02  = @binMission2,
                    Mission03  = @binMission3,
                    MissionIng = @binMissionIng,
                    eventdate  = @i32QuestEventDate,
                    userTitle1 = @ui8EquipUserTitle0,
                    userTitle2 = @ui8EquipUserTitle1,
                    userTitle3 = @ui8EquipUserTitle2
                WHERE [UID] = @i64UID;
            END
            ELSE
            BEGIN
                INSERT INTO ' + @strTable + N'
                    ([UID], iMiniature, iInsignia, iMedal, iMaster, iUserTitle,
                     Mission00, Mission01, Mission02, Mission03, MissionIng,
                     eventdate, userTitle1, userTitle2, userTitle3)
                VALUES
                    (@i64UID, @i32Miniature, @i32Insignia, @i32Order, @i32Master, @i64GainUserTitle,
                     @binMission0, @binMission1, @binMission2, @binMission3, @binMissionIng,
                     @i32QuestEventDate, @ui8EquipUserTitle0, @ui8EquipUserTitle1, @ui8EquipUserTitle2);
            END';

        EXEC sp_executesql
            @sqlMer,
            N'@i64UID BIGINT, @i32Miniature INT, @i32Insignia INT, @i32Order INT, @i32Master INT,
              @i64GainUserTitle BIGINT, @binMission0 BINARY(40), @binMission1 BINARY(40),
              @binMission2 BINARY(40), @binMission3 BINARY(40), @binMissionIng BINARY(89),
              @i32QuestEventDate INT, @ui8EquipUserTitle0 TINYINT, @ui8EquipUserTitle1 TINYINT,
              @ui8EquipUserTitle2 TINYINT',
            @i64UID             = @i64UID,
            @i32Miniature       = @i32Miniature,
            @i32Insignia        = @i32Insignia,
            @i32Order           = @i32Order,
            @i32Master          = @i32Master,
            @i64GainUserTitle   = @i64GainUserTitle,
            @binMission0        = @binMission0,
            @binMission1        = @binMission1,
            @binMission2        = @binMission2,
            @binMission3        = @binMission3,
            @binMissionIng      = @binMissionIng,
            @i32QuestEventDate  = @i32QuestEventDate,
            @ui8EquipUserTitle0 = @ui8EquipUserTitle0,
            @ui8EquipUserTitle1 = @ui8EquipUserTitle1,
            @ui8EquipUserTitle2 = @ui8EquipUserTitle2;

        SELECT 1 AS Result;
    END TRY
    BEGIN CATCH
        SELECT -9999 AS Result;
    END CATCH
END
GO

-- 3.9 usp_EventDailyRecord_ins_Assist (13 columns)
IF OBJECT_ID(N'dbo.usp_EventDailyRecord_ins_Assist', N'P') IS NOT NULL DROP PROCEDURE dbo.usp_EventDailyRecord_ins_Assist;
GO
CREATE PROCEDURE dbo.usp_EventDailyRecord_ins_Assist
    @i64UID BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM dbo.PB_GT_UUserDailyRecord WHERE USN = @i64UID)
    BEGIN
        INSERT INTO dbo.PB_GT_UUserDailyRecord
            (USN, Win, Lose, Draw, KillCNT, DeathCNT, HeadShot, [EXP], [Point], PlayTime, DailyEventDate, DailyGiftPlayTime, GetItem, AssistCNT)
        VALUES
            (@i64UID, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0);
    END

    SELECT
        Win, Lose, Draw, KillCNT, DeathCNT, HeadShot, [EXP], [Point],
        PlayTime, DailyEventDate, DailyGiftPlayTime, GetItem, ISNULL(AssistCNT, 0) AS AssistCNT
    FROM dbo.PB_GT_UUserDailyRecord
    WHERE USN = @i64UID;
END
GO

-- 3.10 usp_QuickJoinNew_sel
IF OBJECT_ID(N'dbo.usp_QuickJoinNew_sel', N'P') IS NOT NULL DROP PROCEDURE dbo.usp_QuickJoinNew_sel;
GO
CREATE PROCEDURE dbo.usp_QuickJoinNew_sel
    @i64UID BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT TOP 0 0 AS Stage1, 0 AS Stage2, 0 AS Stage3;
END
GO

-------------------------------------------------------------------------------
-- 4. Nickname & Character Creation / Save Stored Procedures
-------------------------------------------------------------------------------

-- 4.1 usp_LogNickName_sel
IF OBJECT_ID(N'dbo.usp_LogNickName_sel', N'P') IS NOT NULL DROP PROCEDURE dbo.usp_LogNickName_sel;
GO
CREATE PROCEDURE dbo.usp_LogNickName_sel
    @sdtNow       SMALLDATETIME,
    @strUNickname NVARCHAR(50)
AS
BEGIN
    SET NOCOUNT ON;
    SELECT USN FROM dbo.PB_GT_UUserInfo WHERE strUNickname = @strUNickname;
END
GO

-- 4.2 usp_Basic_ins (Create new user character record on first nickname entry)
IF OBJECT_ID(N'dbo.usp_Basic_ins', N'P') IS NOT NULL DROP PROCEDURE dbo.usp_Basic_ins;
GO
CREATE PROCEDURE dbo.usp_Basic_ins
    @i64UID       BIGINT,
    @strUNickname NVARCHAR(50),
    @sdtCreat     SMALLDATETIME,
    @i32Point     INT
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM dbo.PB_GT_UUserInfo WHERE USN = @i64UID)
    BEGIN
        SELECT CAST(-1 AS SMALLINT) AS Result;
        RETURN;
    END
    IF EXISTS (SELECT 1 FROM dbo.PB_GT_UUserInfo WHERE strUNickname = @strUNickname)
    BEGIN
        SELECT CAST(-2 AS SMALLINT) AS Result;
        RETURN;
    END

    INSERT INTO dbo.PB_GT_UUserInfo
        (USN, strUNickname, ui8NicknameColor, i32EXP, i32Point, i32RANK, sdtCreat,
         i32ConnectCNT, i32ConnectTime, sdtLogin, sdtLogout, i32KeepRank, ui8ESportLevel,
         i32AbusingCNT, sdtEventItem, ui8Tutorialing, i32TotalBattleTime, sdtLastBuyCash,
         ui64GuideComplete, ui8ReportCount, ui32ClanMark, strClanName, ui8AuthLevel,
         ui8SpecialAbility, ui16AASAccMin, sdtChatBlockDate, i32Coin, sdtClanRanking, VoteCount)
    VALUES
        (@i64UID, @strUNickname, 0, 0, @i32Point, 0, @sdtCreat,
         1, 0, @sdtCreat, @sdtCreat, 0, 0,
         0, '2000-01-01 00:00', 0, 0, '2000-01-01 00:00',
         0, 0, 0, N'', 0,
         0, 0, '2000-01-01 00:00', 0, '2000-01-01 00:00', 0);

    SELECT CAST(0 AS SMALLINT) AS Result;
END
GO

-- 4.3 usp_Basic_upd_Nick
IF OBJECT_ID(N'dbo.usp_Basic_upd_Nick', N'P') IS NOT NULL DROP PROCEDURE dbo.usp_Basic_upd_Nick;
GO
CREATE PROCEDURE dbo.usp_Basic_upd_Nick
    @i64UID       BIGINT,
    @strUNickname NVARCHAR(50)
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM dbo.PB_GT_UUserInfo WHERE strUNickname = @strUNickname AND USN <> @i64UID)
    BEGIN
        SELECT 1 AS Result; -- TYPE_NICK_SP_USE
        RETURN;
    END
    UPDATE dbo.PB_GT_UUserInfo SET strUNickname = @strUNickname WHERE USN = @i64UID;
    SELECT 0 AS Result; -- TYPE_NICK_SP_NONE (success)
END
GO

-- 4.4 usp_Weapon_mer
IF OBJECT_ID(N'dbo.usp_Weapon_mer', N'P') IS NOT NULL DROP PROCEDURE dbo.usp_Weapon_mer;
GO
CREATE PROCEDURE dbo.usp_Weapon_mer
    @iIDX       INT,
    @Primary    INT = 0,
    @Secondary  INT = 0,
    @Melee      INT = 0,
    @Throwing1  INT = 0,
    @Throwing2  INT = 0
AS
BEGIN
    SET NOCOUNT ON;
    IF @iIDX > 0 AND EXISTS (SELECT 1 FROM dbo.PB_GT_UWeapon WHERE WeaponDBIdx = @iIDX)
    BEGIN
        UPDATE dbo.PB_GT_UWeapon
        SET PrimaryIdx = @Primary, SecondaryIdx = @Secondary, MeleeIdx = @Melee,
            Throwing1Idx = @Throwing1, Throwing2Idx = @Throwing2
        WHERE WeaponDBIdx = @iIDX;
        SELECT CAST(1 AS SMALLINT) AS Result, @iIDX AS WeaponDBIdx;
    END
    ELSE
    BEGIN
        INSERT INTO dbo.PB_GT_UWeapon (PrimaryIdx, SecondaryIdx, MeleeIdx, Throwing1Idx, Throwing2Idx)
        VALUES (@Primary, @Secondary, @Melee, @Throwing1, @Throwing2);
        SELECT CAST(2 AS SMALLINT) AS Result, CAST(SCOPE_IDENTITY() AS INT) AS WeaponDBIdx;
    END
END
GO

-- 4.5 usp_Character_mer_Buy, usp_Character_upd_PaySuccess, usp_Character_upd_PayFail
IF OBJECT_ID(N'dbo.usp_Character_mer_Buy', N'P') IS NOT NULL DROP PROCEDURE dbo.usp_Character_mer_Buy;
GO
CREATE PROCEDURE dbo.usp_Character_mer_Buy
    @i64UID         BIGINT,
    @ui8CharaSlot   TINYINT,
    @i32CharaDBIDX  INT,
    @strCNickname   NVARCHAR(50),
    @ui8CharaState  TINYINT,
    @sdtCreate      SMALLDATETIME
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM dbo.PB_GT_UCharacter WHERE USN = @i64UID AND CharaSlot = @ui8CharaSlot)
    BEGIN
        UPDATE dbo.PB_GT_UCharacter
        SET CharaDBIdx = @i32CharaDBIDX, CharName = @strCNickname, [Enable] = @ui8CharaState, CreateDate = @sdtCreate
        WHERE USN = @i64UID AND CharaSlot = @ui8CharaSlot;
    END
    ELSE
    BEGIN
        INSERT INTO dbo.PB_GT_UCharacter (USN, CharaSlot, CharaDBIdx, CharName, [Enable], CreateDate)
        VALUES (@i64UID, @ui8CharaSlot, @i32CharaDBIDX, @strCNickname, @ui8CharaState, @sdtCreate);
    END
    SELECT CAST(0 AS SMALLINT) AS Result, 0 AS SkillRelTime;
END
GO

IF OBJECT_ID(N'dbo.usp_Character_upd_PaySuccess', N'P') IS NOT NULL DROP PROCEDURE dbo.usp_Character_upd_PaySuccess;
GO
CREATE PROCEDURE dbo.usp_Character_upd_PaySuccess
    @i64UID       BIGINT,
    @ui8CharaSlot TINYINT,
    @iEnable      TINYINT
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE dbo.PB_GT_UCharacter SET [Enable] = @iEnable WHERE USN = @i64UID AND CharaSlot = @ui8CharaSlot;
    SELECT CAST(0 AS SMALLINT) AS Result;
END
GO

IF OBJECT_ID(N'dbo.usp_Character_upd_PayFail', N'P') IS NOT NULL DROP PROCEDURE dbo.usp_Character_upd_PayFail;
GO
CREATE PROCEDURE dbo.usp_Character_upd_PayFail
    @i64UID       BIGINT,
    @ui8CharaSlot TINYINT,
    @sdtDelete    SMALLDATETIME
AS
BEGIN
    SET NOCOUNT ON;
    DELETE FROM dbo.PB_GT_UCharacter WHERE USN = @i64UID AND CharaSlot = @ui8CharaSlot;
    SELECT CAST(0 AS SMALLINT) AS Result;
END
GO

-- 4.6 Exit Save SPs (usp_Basic_upd, usp_Basic_upd_Login, usp_Basic_upd_Clan, usp_Equipment_mer, etc.)
IF OBJECT_ID(N'dbo.usp_Basic_upd', N'P') IS NOT NULL DROP PROCEDURE dbo.usp_Basic_upd;
GO
CREATE PROCEDURE dbo.usp_Basic_upd
    @i64UID               BIGINT,
    @strUNickname         NVARCHAR(50),
    @i32EXP               INT,
    @i32Point             INT,
    @i32RANK              INT,
    @i32ConnectTime       INT,
    @sdtLogin             SMALLDATETIME,
    @sdtLogout            SMALLDATETIME,
    @i32KeepRank          INT,
    @ui8ESportLevel       TINYINT,
    @i32AbusingCNT        INT,
    @sdtEventItem         SMALLDATETIME,
    @ui8Tutorialing       TINYINT,
    @i32TotalBattleTime   INT,
    @sdtLastBuyCash       SMALLDATETIME,
    @ui64GuideComplete    BIGINT,
    @sdtChatBlockDate     SMALLDATETIME,
    @ui32Coin             INT,
    @VoteCount            TINYINT
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE dbo.PB_GT_UUserInfo
    SET strUNickname = @strUNickname, i32EXP = @i32EXP, i32Point = @i32Point, i32RANK = @i32RANK,
        i32ConnectTime = @i32ConnectTime, sdtLogin = @sdtLogin, sdtLogout = @sdtLogout,
        i32KeepRank = @i32KeepRank, ui8ESportLevel = @ui8ESportLevel, i32AbusingCNT = @i32AbusingCNT,
        sdtEventItem = @sdtEventItem, ui8Tutorialing = @ui8Tutorialing,
        i32TotalBattleTime = @i32TotalBattleTime, sdtLastBuyCash = @sdtLastBuyCash,
        ui64GuideComplete = @ui64GuideComplete, sdtChatBlockDate = @sdtChatBlockDate,
        i32Coin = @ui32Coin, VoteCount = @VoteCount
    WHERE USN = @i64UID;
    SELECT CAST(0 AS SMALLINT) AS Result;
END
GO

IF OBJECT_ID(N'dbo.usp_Basic_upd_Login', N'P') IS NOT NULL DROP PROCEDURE dbo.usp_Basic_upd_Login;
GO
CREATE PROCEDURE dbo.usp_Basic_upd_Login
    @i64UID         BIGINT,
    @i32ConnectTime INT,
    @sdtLogin       SMALLDATETIME,
    @sdtLogout      SMALLDATETIME
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE dbo.PB_GT_UUserInfo
    SET i32ConnectCNT = i32ConnectCNT + 1, i32ConnectTime = @i32ConnectTime, sdtLogin = @sdtLogin, sdtLogout = @sdtLogout
    WHERE USN = @i64UID;
    SELECT CAST(0 AS SMALLINT) AS Result;
END
GO

IF OBJECT_ID(N'dbo.usp_Basic_upd_Clan', N'P') IS NOT NULL DROP PROCEDURE dbo.usp_Basic_upd_Clan;
GO
CREATE PROCEDURE dbo.usp_Basic_upd_Clan
    @i64UID             BIGINT,
    @ui32ClanMark       INT,
    @strClanName        NVARCHAR(50),
    @sdtClanRankingDate SMALLDATETIME
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE dbo.PB_GT_UUserInfo
    SET ui32ClanMark = @ui32ClanMark, strClanName = @strClanName, sdtClanRanking = @sdtClanRankingDate
    WHERE USN = @i64UID;
    SELECT CAST(0 AS SMALLINT) AS Result;
END
GO

IF OBJECT_ID(N'dbo.usp_Equipment_mer', N'P') IS NOT NULL DROP PROCEDURE dbo.usp_Equipment_mer;
GO
CREATE PROCEDURE dbo.usp_Equipment_mer
    @i64UID        BIGINT,
    @i32DinoID     INT = 0,
    @ui8RedSlot    TINYINT = 0,
    @ui8BlueSlot   TINYINT = 1
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM dbo.PB_GT_UCommonEquip WHERE USN = @i64UID)
        UPDATE dbo.PB_GT_UCommonEquip SET DinoID = @i32DinoID, EquipCharaSlot = @ui8RedSlot, EquipBlueSlot = @ui8BlueSlot WHERE USN = @i64UID;
    ELSE
        INSERT INTO dbo.PB_GT_UCommonEquip (USN, DInoIDX, DinoID, EquipCharaSlot, EquipBlueSlot)
        VALUES (@i64UID, 0, @i32DinoID, @ui8RedSlot, @ui8BlueSlot);
    SELECT CAST(0 AS SMALLINT) AS Result;
END
GO

-------------------------------------------------------------------------------
-- 5. User Inventory & GiftBox Tables and Stored Procedures (ModuleDBShop_SP)
--    (TransServer SHDB00..09 connects to PBUser00..09 -> PBUser)
-------------------------------------------------------------------------------
IF OBJECT_ID(N'dbo.PB_GT_UserInventory', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.PB_GT_UserInventory (
        ItemDBIdx INT     NOT NULL IDENTITY(1,1) PRIMARY KEY,
        USN       BIGINT  NOT NULL,
        ItemID    INT     NOT NULL,
        ItemType  TINYINT NOT NULL DEFAULT(1),
        ItemArg   INT     NOT NULL DEFAULT(0)
    );
    CREATE INDEX IX_PB_GT_UserInventory_USN ON dbo.PB_GT_UserInventory (USN);
END
GO

IF OBJECT_ID(N'dbo.PB_GT_UserGiftBox', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.PB_GT_UserGiftBox (
        GiftDBIdx  INT           NOT NULL IDENTITY(1,1) PRIMARY KEY,
        USN        BIGINT        NOT NULL,
        GoodsID    INT           NOT NULL,
        Deliver    TINYINT       NOT NULL DEFAULT(1),
        ExpireDate SMALLDATETIME NOT NULL DEFAULT(DATEADD(DAY, 30, GETDATE())),
        SenderNick NVARCHAR(50)  NOT NULL DEFAULT(N''),
        [Message]  NVARCHAR(255) NOT NULL DEFAULT(N'')
    );
    CREATE INDEX IX_PB_GT_UserGiftBox_USN ON dbo.PB_GT_UserGiftBox (USN);
END
GO

IF OBJECT_ID(N'dbo.usp_Inventory_sel_All', N'P') IS NOT NULL DROP PROCEDURE dbo.usp_Inventory_sel_All;
GO
CREATE PROCEDURE dbo.usp_Inventory_sel_All
    @i32ThreadIdx INT,
    @i64UID       BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT ItemDBIdx, ItemID, ItemType, ItemArg
    FROM dbo.PB_GT_UserInventory
    WHERE USN = @i64UID
    ORDER BY ItemDBIdx ASC;
END
GO

IF OBJECT_ID(N'dbo.usp_Inventory_ins', N'P') IS NOT NULL DROP PROCEDURE dbo.usp_Inventory_ins;
GO
CREATE PROCEDURE dbo.usp_Inventory_ins
    @i32ThreadIdx INT,
    @i64UID       BIGINT,
    @i32ItemID    INT,
    @ui8ItemType  TINYINT,
    @i32ItemArg   INT
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO dbo.PB_GT_UserInventory (USN, ItemID, ItemType, ItemArg)
    VALUES (@i64UID, @i32ItemID, @ui8ItemType, @i32ItemArg);
    SELECT 1 AS Result, CAST(SCOPE_IDENTITY() AS INT) AS ItemDBIdx;
END
GO

IF OBJECT_ID(N'dbo.usp_Inventory_sel_ItemIdx', N'P') IS NOT NULL DROP PROCEDURE dbo.usp_Inventory_sel_ItemIdx;
GO
CREATE PROCEDURE dbo.usp_Inventory_sel_ItemIdx
    @i32ThreadIdx INT,
    @i64UID       BIGINT,
    @i32ItemID    INT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT TOP 1 ItemDBIdx
    FROM dbo.PB_GT_UserInventory
    WHERE USN = @i64UID AND ItemID = @i32ItemID
    ORDER BY ItemDBIdx DESC;
END
GO

IF OBJECT_ID(N'dbo.usp_Inventory_sel_checkItem', N'P') IS NOT NULL DROP PROCEDURE dbo.usp_Inventory_sel_checkItem;
GO
CREATE PROCEDURE dbo.usp_Inventory_sel_checkItem
    @i32ThreadIdx        INT,
    @i64UID              BIGINT,
    @i32ItemID           INT,
    @ui8ExcludeItemType  TINYINT = 7
AS
BEGIN
    SET NOCOUNT ON;
    SELECT TOP 1 ItemDBIdx, ItemType, ItemArg
    FROM dbo.PB_GT_UserInventory
    WHERE USN = @i64UID
      AND ItemID = @i32ItemID
      AND ItemType <> @ui8ExcludeItemType
    ORDER BY ItemDBIdx DESC;
END
GO

IF OBJECT_ID(N'dbo.usp_Inventory_sel_ItemExtend', N'P') IS NOT NULL DROP PROCEDURE dbo.usp_Inventory_sel_ItemExtend;
GO
CREATE PROCEDURE dbo.usp_Inventory_sel_ItemExtend
    @i32ThreadIdx INT,
    @i64UID       BIGINT,
    @i32ItemDBIdx INT,
    @i32ItemID    INT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT TOP 1 ItemDBIdx, ItemType, ItemArg
    FROM dbo.PB_GT_UserInventory
    WHERE USN = @i64UID
      AND ItemDBIdx = @i32ItemDBIdx
      AND ItemID = @i32ItemID
    ORDER BY ItemDBIdx DESC;
END
GO

IF OBJECT_ID(N'dbo.usp_Inventory_del', N'P') IS NOT NULL DROP PROCEDURE dbo.usp_Inventory_del;
GO
CREATE PROCEDURE dbo.usp_Inventory_del
    @i32ThreadIdx INT,
    @i64UID       BIGINT,
    @i32ItemDBIdx INT
AS
BEGIN
    SET NOCOUNT ON;
    DELETE FROM dbo.PB_GT_UserInventory WHERE ItemDBIdx = @i32ItemDBIdx AND USN = @i64UID;
    SELECT 1 AS Result;
END
GO

IF OBJECT_ID(N'dbo.usp_Inventory_upd_ItemAuth', N'P') IS NOT NULL DROP PROCEDURE dbo.usp_Inventory_upd_ItemAuth;
GO
CREATE PROCEDURE dbo.usp_Inventory_upd_ItemAuth
    @i32ThreadIdx INT,
    @i32ItemArg   INT,
    @i64UID       BIGINT,
    @i32ItemDBIdx INT
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE dbo.PB_GT_UserInventory
    SET ItemArg = @i32ItemArg
    WHERE ItemDBIdx = @i32ItemDBIdx AND USN = @i64UID;
    SELECT 1 AS Result;
END
GO

IF OBJECT_ID(N'dbo.usp_Inventory_upd_ItemState', N'P') IS NOT NULL DROP PROCEDURE dbo.usp_Inventory_upd_ItemState;
GO
CREATE PROCEDURE dbo.usp_Inventory_upd_ItemState
    @i32ThreadIdx INT,
    @i64UID       BIGINT,
    @i32ItemDBIdx INT,
    @ui8ItemType  TINYINT
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE dbo.PB_GT_UserInventory
    SET ItemType = @ui8ItemType
    WHERE ItemDBIdx = @i32ItemDBIdx AND USN = @i64UID;
    SELECT 1 AS Result;
END
GO

IF OBJECT_ID(N'dbo.usp_Inventory_sel_AuthArg', N'P') IS NOT NULL DROP PROCEDURE dbo.usp_Inventory_sel_AuthArg;
GO
CREATE PROCEDURE dbo.usp_Inventory_sel_AuthArg
    @i32ThreadIdx INT,
    @i64UID       BIGINT,
    @i32ItemDBIdx INT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT USN, ItemID, ItemType, ItemArg
    FROM dbo.PB_GT_UserInventory
    WHERE ItemDBIdx = @i32ItemDBIdx AND USN = @i64UID;
END
GO

IF OBJECT_ID(N'dbo.usp_Inventory_upd_ItemExpireTime', N'P') IS NOT NULL DROP PROCEDURE dbo.usp_Inventory_upd_ItemExpireTime;
GO
CREATE PROCEDURE dbo.usp_Inventory_upd_ItemExpireTime
    @i32ThreadIdx INT,
    @ui8ItemType  TINYINT,
    @i32ItemArg   INT,
    @i64UID       BIGINT,
    @i32ItemDBIdx INT
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE dbo.PB_GT_UserInventory
    SET ItemType = @ui8ItemType, ItemArg = @i32ItemArg
    WHERE ItemDBIdx = @i32ItemDBIdx AND USN = @i64UID;
    SELECT 1 AS Result;
END
GO

IF OBJECT_ID(N'dbo.usp_Inventory_upd_RepairAuth', N'P') IS NOT NULL DROP PROCEDURE dbo.usp_Inventory_upd_RepairAuth;
GO
CREATE PROCEDURE dbo.usp_Inventory_upd_RepairAuth
    @i32ThreadIdx INT,
    @i64UID       BIGINT,
    @i32ItemDBIdx INT,
    @i32ItemArg   INT
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE dbo.PB_GT_UserInventory
    SET ItemArg = @i32ItemArg
    WHERE ItemDBIdx = @i32ItemDBIdx AND USN = @i64UID;
    SELECT 1 AS Result, @i32ItemArg AS ItemArg;
END
GO

IF OBJECT_ID(N'dbo.usp_GiftBox_sel_All', N'P') IS NOT NULL DROP PROCEDURE dbo.usp_GiftBox_sel_All;
GO
CREATE PROCEDURE dbo.usp_GiftBox_sel_All
    @i32ThreadIdx INT,
    @i64UID       BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT GiftDBIdx, GoodsID, Deliver, ExpireDate, SenderNick, [Message]
    FROM dbo.PB_GT_UserGiftBox
    WHERE USN = @i64UID
    ORDER BY GiftDBIdx DESC;
END
GO

IF OBJECT_ID(N'dbo.usp_GiftBox_ins', N'P') IS NOT NULL DROP PROCEDURE dbo.usp_GiftBox_ins;
GO
CREATE PROCEDURE dbo.usp_GiftBox_ins
    @i32ThreadIdx INT,
    @i64UID       BIGINT,
    @i32GoodsID   INT,
    @i32Deliver   INT,
    @strSender    NVARCHAR(50),
    @strMessage   NVARCHAR(255)
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO dbo.PB_GT_UserGiftBox (USN, GoodsID, Deliver, ExpireDate, SenderNick, [Message])
    VALUES (@i64UID, @i32GoodsID, CAST(@i32Deliver AS TINYINT), DATEADD(DAY, 30, GETDATE()), @strSender, @strMessage);
    SELECT 1 AS Result, CAST(SCOPE_IDENTITY() AS INT) AS GiftDBIdx;
END
GO

IF OBJECT_ID(N'dbo.usp_GiftBox_del', N'P') IS NOT NULL DROP PROCEDURE dbo.usp_GiftBox_del;
GO
CREATE PROCEDURE dbo.usp_GiftBox_del
    @i32ThreadIdx INT,
    @i64UID       BIGINT,
    @i32GiftDBIdx INT
AS
BEGIN
    SET NOCOUNT ON;
    DELETE FROM dbo.PB_GT_UserGiftBox WHERE GiftDBIdx = @i32GiftDBIdx AND USN = @i64UID;
    SELECT 1 AS Result;
END
GO

PRINT N'PBUser compatibility patch (including Inventory & GiftBox) applied successfully.';
GO
