USE [PBClan]
GO

/* ============================================================================
   Compatibility Patch for PBClan (2015-02 SQL schema -> 2016 Server Source)
   - Creates missing ClanWarResult / ClanWarPlayer tables & Mercenary columns
   - Creates all startup, login, and core Clan/Mercenary SPs expected by PBClan
   - Safe to re-run (idempotent)
   ============================================================================ */

-------------------------------------------------------------------------------
-- 1. Missing tables / columns
-------------------------------------------------------------------------------
IF OBJECT_ID(N'dbo.ClanWarResult', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.ClanWarResult (
        MatchIdx       INT          NOT NULL IDENTITY(1,1) PRIMARY KEY,
        ClanNo         INT          NOT NULL,
        OtherClanName  NVARCHAR(50) NOT NULL DEFAULT(N''),
        StageID        INT          NOT NULL DEFAULT(0),
        Result         TINYINT      NOT NULL DEFAULT(0),
        MyClanScore    TINYINT      NOT NULL DEFAULT(0),
        OtherClanScore TINYINT      NOT NULL DEFAULT(0),
        CreateDate     DATETIME     NOT NULL DEFAULT(GETDATE())
    );
END
GO

IF OBJECT_ID(N'dbo.ClanWarPlayer', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.ClanWarPlayer (
        ClanNo  INT    NOT NULL PRIMARY KEY,
        UID0    BIGINT NOT NULL DEFAULT(0),
        UID1    BIGINT NOT NULL DEFAULT(0),
        UID2    BIGINT NOT NULL DEFAULT(0),
        UID3    BIGINT NOT NULL DEFAULT(0),
        UID4    BIGINT NOT NULL DEFAULT(0),
        UID5    BIGINT NOT NULL DEFAULT(0),
        UID6    BIGINT NOT NULL DEFAULT(0),
        UID7    BIGINT NOT NULL DEFAULT(0)
    );
END
GO

IF COL_LENGTH(N'dbo.Mercenary', N'AssistCount') IS NULL
BEGIN
    ALTER TABLE dbo.Mercenary ADD AssistCount INT NOT NULL CONSTRAINT DF_Mercenary_AssistCount DEFAULT(0);
END
GO

IF COL_LENGTH(N'dbo.Mercenary', N'PenaltyTime') IS NULL
BEGIN
    ALTER TABLE dbo.Mercenary ADD PenaltyTime SMALLDATETIME NOT NULL CONSTRAINT DF_Mercenary_PenaltyTime DEFAULT('2000-01-01 00:00');
END
GO

IF COL_LENGTH(N'dbo.TClanMem', N'Assist') IS NULL
BEGIN
    ALTER TABLE dbo.TClanMem ADD Assist INT NOT NULL CONSTRAINT DF_TClanMem_Assist DEFAULT(0);
END
GO

IF COL_LENGTH(N'dbo.TClanReq', N'Assist') IS NULL
BEGIN
    ALTER TABLE dbo.TClanReq ADD Assist INT NOT NULL CONSTRAINT DF_TClanReq_Assist DEFAULT(0);
END
GO

-------------------------------------------------------------------------------
-- 2. Startup Load Stored Procedures
-------------------------------------------------------------------------------

-- 2.1 usp_Basic_sel_Data (LoadClanDetailData)
IF OBJECT_ID(N'dbo.usp_Basic_sel_Data', N'P') IS NOT NULL DROP PROCEDURE dbo.usp_Basic_sel_Data;
GO
CREATE PROCEDURE dbo.usp_Basic_sel_Data
    @PreSeasonID INT = 0,
    @CurSeasonID INT = 0
AS
BEGIN
    SET NOCOUNT ON;
    SELECT
        TClan.no,
        TClan.builddate,
        TClan.mark,
        TClan.exp,
        TClan.curper,
        TClan.maxper,
        TClan.ranklock,
        TClan.lagelock,
        TClan.hagelock,
        TClan.muid,
        TClan.mrank,
        TClan.mnickcolor,
        TClan.authstaff,
        TClan.statedate,
        TClan.name,
        ISNULL(TClan.mnick, N'') AS mnick,
        TClan.intro,
        TClan.announce,
        TClan.azitURL,
        TClan.match,
        TClan.win,
        TClan.lose,
        TClan.match AS Totalmatch,
        TClan.win   AS Totalwin,
        TClan.lose  AS Totallose,
        ISNULL(PreRecord.MatchCount, 0)       AS PreMatchCount,
        ISNULL(PreRecord.WinMatch, 0)         AS PreWinMatch,
        ISNULL(PreRecord.LoseMatch, 0)        AS PreLoseMatch,
        ISNULL(PreRecord.RatingMean, 1000.0)  AS PreRatingMean,
        ISNULL(PreRecord.RatingDeviation, 0)  AS PreRatingDeviation,
        ISNULL(CurRecord.MatchCount, 0)       AS CurMatchCount,
        ISNULL(CurRecord.WinMatch, 0)         AS CurWinMatch,
        ISNULL(CurRecord.LoseMatch, 0)        AS CurLoseMatch,
        ISNULL(CurRecord.RatingMean, 1000.0)  AS CurRatingMean,
        ISNULL(CurRecord.RatingDeviation, 0)  AS CurRatingDeviation
    FROM dbo.TClan
    LEFT JOIN (
        SELECT ClanID, MatchCount, WinMatch, LoseMatch, RatingMean, RatingDeviation
        FROM dbo.ClanSeasonRecord
        WHERE SeasonID = @PreSeasonID
    ) AS PreRecord ON TClan.no = PreRecord.ClanID
    LEFT JOIN (
        SELECT ClanID, MatchCount, WinMatch, LoseMatch, RatingMean, RatingDeviation
        FROM dbo.ClanSeasonRecord
        WHERE SeasonID = @CurSeasonID
    ) AS CurRecord ON TClan.no = CurRecord.ClanID;
END
GO

-- 2.2 usp_Basic_sel_AllSeasonRanking (LoadSeasonRanking)
IF OBJECT_ID(N'dbo.usp_Basic_sel_AllSeasonRanking', N'P') IS NOT NULL DROP PROCEDURE dbo.usp_Basic_sel_AllSeasonRanking;
GO
CREATE PROCEDURE dbo.usp_Basic_sel_AllSeasonRanking
    @SeasonID INT = 0,
    @SortType INT = 0
AS
BEGIN
    SET NOCOUNT ON;
    IF (@SortType = 0)
    BEGIN
        SELECT B.[no], B.builddate, B.mark, B.curper, B.maxper, B.name
        FROM dbo.TClan AS B
        INNER JOIN (
            SELECT TOP 3 ClanID
            FROM dbo.ClanSeasonRecord
            WHERE SeasonID = @SeasonID
            ORDER BY RatingMean ASC
        ) AS A ON B.[no] = A.ClanID;
    END
    ELSE
    BEGIN
        SELECT B.[no], B.builddate, B.mark, B.curper, B.maxper, B.name
        FROM dbo.TClan AS B
        INNER JOIN (
            SELECT TOP 3 ClanID
            FROM dbo.ClanSeasonRecord
            WHERE SeasonID = @SeasonID
            ORDER BY RatingMean DESC
        ) AS A ON B.[no] = A.ClanID;
    END
END
GO

-- 2.3 usp_Item_scan (LoadClanItem)
IF OBJECT_ID(N'dbo.usp_Item_scan', N'P') IS NOT NULL DROP PROCEDURE dbo.usp_Item_scan;
GO
CREATE PROCEDURE dbo.usp_Item_scan
AS
BEGIN
    SET NOCOUNT ON;
    SELECT idx, no, ItemID, date, ISNULL(Arg0, 0) AS Arg0
    FROM dbo.TClanItem;
END
GO

-- 2.4 usp_Item_del_ExpireItem (LoadClanItem)
IF OBJECT_ID(N'dbo.usp_Item_del_ExpireItem', N'P') IS NOT NULL DROP PROCEDURE dbo.usp_Item_del_ExpireItem;
GO
CREATE PROCEDURE dbo.usp_Item_del_ExpireItem
    @i32Idx INT
AS
BEGIN
    SET NOCOUNT ON;
    DELETE FROM dbo.TClanItem WHERE idx = @i32Idx;
    SELECT 1;
END
GO

-- 2.5 usp_Member_sel_Group (LoadMemberData - paged by no > @i64MaxIdx)
IF OBJECT_ID(N'dbo.usp_Member_sel_Group', N'P') IS NOT NULL DROP PROCEDURE dbo.usp_Member_sel_Group;
GO
CREATE PROCEDURE dbo.usp_Member_sel_Group
    @i64MaxIdx BIGINT = 0
AS
BEGIN
    SET NOCOUNT ON;
    SELECT TOP 1000
        [no],
        clanNo,
        [level],
        joindate,
        ISNULL(nick, N'') AS nick,
        [rank],
        nickcolor,
        CAST(ISNULL(RatingMean, 1000.0) AS FLOAT)         AS RatingMean,
        CAST(ISNULL(RatingStdDeviation, 0.0) AS FLOAT)    AS RatingStdDeviation,
        win,
        lose,
        [kill],
        death,
        ISNULL(Assist, 0) AS Assist
    FROM dbo.TClanMem WITH (NOLOCK)
    WHERE [no] > @i64MaxIdx
    ORDER BY [no] ASC;
END
GO

-- 2.6 usp_Request_scan (LoadRequestData)
IF OBJECT_ID(N'dbo.usp_Request_scan', N'P') IS NOT NULL DROP PROCEDURE dbo.usp_Request_scan;
GO
CREATE PROCEDURE dbo.usp_Request_scan
AS
BEGIN
    SET NOCOUNT ON;
    SELECT
        no,
        clanNo,
        reqdate,
        ISNULL(nick, N'') AS nick,
        rank,
        nickcolor,
        killcount,
        death,
        match,
        win,
        lose,
        ISNULL(comment, N'') AS comment,
        ISNULL(Assist, 0) AS Assist
    FROM dbo.TClanReq WITH (NOLOCK);
END
GO

-- 2.7 usp_ClanWarResult_del_All, usp_ClanWarResult_scan, usp_ClanWarPlayer_scan
IF OBJECT_ID(N'dbo.usp_ClanWarResult_del_All', N'P') IS NOT NULL DROP PROCEDURE dbo.usp_ClanWarResult_del_All;
GO
CREATE PROCEDURE dbo.usp_ClanWarResult_del_All
    @i32KeepCount INT = 15
AS
BEGIN
    SET NOCOUNT ON;
    ;WITH Ranked AS (
        SELECT MatchIdx, ROW_NUMBER() OVER (PARTITION BY ClanNo ORDER BY MatchIdx DESC) AS rn
        FROM dbo.ClanWarResult
    )
    DELETE FROM Ranked WHERE rn > @i32KeepCount;
END
GO

IF OBJECT_ID(N'dbo.usp_ClanWarResult_scan', N'P') IS NOT NULL DROP PROCEDURE dbo.usp_ClanWarResult_scan;
GO
CREATE PROCEDURE dbo.usp_ClanWarResult_scan
AS
BEGIN
    SET NOCOUNT ON;
    SELECT MatchIdx, ClanNo, OtherClanName, StageID, Result, MyClanScore, OtherClanScore
    FROM dbo.ClanWarResult
    ORDER BY ClanNo ASC, MatchIdx ASC;
END
GO

IF OBJECT_ID(N'dbo.usp_ClanWarPlayer_scan', N'P') IS NOT NULL DROP PROCEDURE dbo.usp_ClanWarPlayer_scan;
GO
CREATE PROCEDURE dbo.usp_ClanWarPlayer_scan
AS
BEGIN
    SET NOCOUNT ON;
    SELECT ClanNo, UID0, UID1, UID2, UID3, UID4, UID5, UID6, UID7
    FROM dbo.ClanWarPlayer;
END
GO

-------------------------------------------------------------------------------
-- 3. Login & Core Runtime Stored Procedures
-------------------------------------------------------------------------------

-- 3.1 usp_Member_sel_CheckLogin (_UserLogin)
IF OBJECT_ID(N'dbo.usp_Member_sel_CheckLogin', N'P') IS NOT NULL DROP PROCEDURE dbo.usp_Member_sel_CheckLogin;
GO
CREATE PROCEDURE dbo.usp_Member_sel_CheckLogin
    @i64UID BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM dbo.TClanMem WHERE no = @i64UID)
    BEGIN
        SELECT TOP 1 1 AS Result, clanNo, level FROM dbo.TClanMem WHERE no = @i64UID;
        RETURN;
    END
    IF EXISTS (SELECT 1 FROM dbo.TClanReq WHERE no = @i64UID)
    BEGIN
        SELECT TOP 1 2 AS Result, clanNo, CAST(0 AS TINYINT) AS level FROM dbo.TClanReq WHERE no = @i64UID;
        RETURN;
    END
    SELECT 3 AS Result, 0 AS clanNo, CAST(0 AS TINYINT) AS level;
END
GO

-- 3.2 usp_Basic_ins_ClanCreate (_ClanCreate)
IF OBJECT_ID(N'dbo.usp_Basic_ins_ClanCreate', N'P') IS NOT NULL DROP PROCEDURE dbo.usp_Basic_ins_ClanCreate;
GO
CREATE PROCEDURE dbo.usp_Basic_ins_ClanCreate
    @bAzitActive     INT,
    @i64UID          BIGINT,
    @ui32Date        INT,
    @ui32Rank        INT,
    @wMark           INT,
    @strNick         NVARCHAR(50),
    @szClanName      NVARCHAR(50),
    @szAzitURL       NVARCHAR(32),
    @szClanIntro     NVARCHAR(255),
    @ui8MemberCount  TINYINT,
    @ui8NickColor    TINYINT
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM dbo.TClanMem WHERE no = @i64UID) BEGIN SELECT -1, 0; RETURN; END
    IF EXISTS (SELECT 1 FROM dbo.TClanReq WHERE no = @i64UID) BEGIN SELECT -2, 0; RETURN; END
    IF EXISTS (SELECT 1 FROM dbo.TClan WHERE name = @szClanName) BEGIN SELECT -3, 0; RETURN; END
    IF @bAzitActive <> 0 AND EXISTS (SELECT 1 FROM dbo.TClan WHERE azitURL = @szAzitURL) BEGIN SELECT -4, 0; RETURN; END

    INSERT INTO dbo.TClan (name, mark, curper, maxper, builddate, muid, mnick, mrank, intro, announce, azitURL, authstaff, statedate, mnickcolor)
    VALUES (@szClanName, @wMark, 1, @ui8MemberCount, @ui32Date, @i64UID, @strNick, CAST(@ui32Rank AS TINYINT), @szClanIntro, N'', @szAzitURL, 0, @ui32Date, @ui8NickColor);

    DECLARE @NewCID INT = SCOPE_IDENTITY();

    INSERT INTO dbo.TClanMem ([no], clanNo, [level], auth, joindate, win, lose, [exp], [kill], death, headshot, [connect], nick, [rank], RatingMean, RatingStdDeviation, nickcolor, Assist)
    VALUES (@i64UID, @NewCID, 1, 0, @ui32Date, 0, 0, 0, 0, 0, 0, 0, @strNick, CAST(@ui32Rank AS TINYINT), 1000.0, 0.0, @ui8NickColor, 0);

    SELECT 1, @NewCID;
END
GO

-- 3.3 usp_Basic_sel_NameOverlapCheck & usp_Basic_sel_AzitOverlapCheck
IF OBJECT_ID(N'dbo.usp_Basic_sel_NameOverlapCheck', N'P') IS NOT NULL DROP PROCEDURE dbo.usp_Basic_sel_NameOverlapCheck;
GO
CREATE PROCEDURE dbo.usp_Basic_sel_NameOverlapCheck
    @szClanName NVARCHAR(50)
AS
BEGIN
    SET NOCOUNT ON;
    SELECT no FROM dbo.TClan WHERE name = @szClanName;
END
GO

IF OBJECT_ID(N'dbo.usp_Basic_sel_AzitOverlapCheck', N'P') IS NOT NULL DROP PROCEDURE dbo.usp_Basic_sel_AzitOverlapCheck;
GO
CREATE PROCEDURE dbo.usp_Basic_sel_AzitOverlapCheck
    @szAzitURL NVARCHAR(32)
AS
BEGIN
    SET NOCOUNT ON;
    SELECT no FROM dbo.TClan WHERE azitURL = @szAzitURL;
END
GO

-- 3.4 usp_Basic_sel (ClanFindUserInfo)
IF OBJECT_ID(N'dbo.usp_Basic_sel', N'P') IS NOT NULL DROP PROCEDURE dbo.usp_Basic_sel;
GO
CREATE PROCEDURE dbo.usp_Basic_sel
    @i64FindUID BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT TOP 1 C.no, C.mark, C.name
    FROM dbo.TClanMem M
    INNER JOIN dbo.TClan C ON C.no = M.clanNo
    WHERE M.no = @i64FindUID;
END
GO

-- 3.5 usp_Member_sel_Order (ClanMemberOrder)
IF OBJECT_ID(N'dbo.usp_Member_sel_Order', N'P') IS NOT NULL DROP PROCEDURE dbo.usp_Member_sel_Order;
GO
CREATE PROCEDURE dbo.usp_Member_sel_Order
    @ui32ClanNo INT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT [no], [exp], win, [kill], headshot, [connect]
    FROM dbo.TClanMem
    WHERE clanNo = @ui32ClanNo;
END
GO

-- 3.6 usp_Mercenary_sel, usp_Mercenary_sel_PenaltyTime, usp_Mercenary_upd_Disconnect, usp_Mercenary_upd_Record_Assist
IF OBJECT_ID(N'dbo.usp_Mercenary_sel', N'P') IS NOT NULL DROP PROCEDURE dbo.usp_Mercenary_sel;
GO
CREATE PROCEDURE dbo.usp_Mercenary_sel
    @UserID BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM dbo.Mercenary WHERE UserID = @UserID)
    BEGIN
        INSERT INTO dbo.Mercenary (UserID, Rank, MatchCount, WinMatchCnt, LoseMatchCnt, DisconMatchCnt, KillCount, DeathCount, Headshot, AssistCount, PenaltyTime)
        VALUES (@UserID, 0, 0, 0, 0, 0, 0, 0, 0, 0, '2000-01-01 00:00');
    END
    SELECT
        ISNULL(Rank, 0),
        ISNULL(MatchCount, 0),
        ISNULL(WinMatchCnt, 0),
        ISNULL(LoseMatchCnt, 0),
        ISNULL(DisconMatchCnt, 0),
        ISNULL(KillCount, 0),
        ISNULL(DeathCount, 0),
        ISNULL(Headshot, 0),
        ISNULL(AssistCount, 0),
        ISNULL(PenaltyTime, '2000-01-01 00:00')
    FROM dbo.Mercenary
    WHERE UserID = @UserID;
END
GO

IF OBJECT_ID(N'dbo.usp_Mercenary_sel_PenaltyTime', N'P') IS NOT NULL DROP PROCEDURE dbo.usp_Mercenary_sel_PenaltyTime;
GO
CREATE PROCEDURE dbo.usp_Mercenary_sel_PenaltyTime
    @UserID BIGINT
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM dbo.Mercenary WHERE UserID = @UserID)
    BEGIN
        SELECT CAST('2000-01-01 00:00' AS SMALLDATETIME) AS PenaltyTime;
        RETURN;
    END
    SELECT ISNULL(PenaltyTime, '2000-01-01 00:00') AS PenaltyTime
    FROM dbo.Mercenary
    WHERE UserID = @UserID;
END
GO

IF OBJECT_ID(N'dbo.usp_Mercenary_upd_Disconnect', N'P') IS NOT NULL DROP PROCEDURE dbo.usp_Mercenary_upd_Disconnect;
GO
CREATE PROCEDURE dbo.usp_Mercenary_upd_Disconnect
    @UserID      BIGINT,
    @PenaltyTime SMALLDATETIME
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE dbo.Mercenary
    SET DisconMatchCnt = ISNULL(DisconMatchCnt, 0) + 1,
        PenaltyTime    = @PenaltyTime
    WHERE UserID = @UserID;
END
GO

IF OBJECT_ID(N'dbo.usp_Mercenary_upd_Record_Assist', N'P') IS NOT NULL DROP PROCEDURE dbo.usp_Mercenary_upd_Record_Assist;
GO
CREATE PROCEDURE dbo.usp_Mercenary_upd_Record_Assist
    @UserID  BIGINT,
    @Rank    INT,
    @IsWin   TINYINT,
    @Kill    TINYINT,
    @Death   TINYINT,
    @Head    TINYINT,
    @Assist  TINYINT
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE dbo.Mercenary
    SET Rank         = @Rank,
        MatchCount   = ISNULL(MatchCount, 0) + 1,
        WinMatchCnt  = ISNULL(WinMatchCnt, 0) + CASE WHEN @IsWin = 1 THEN 1 ELSE 0 END,
        LoseMatchCnt = ISNULL(LoseMatchCnt, 0) + CASE WHEN @IsWin = 0 THEN 1 ELSE 0 END,
        KillCount    = ISNULL(KillCount, 0) + @Kill,
        DeathCount   = ISNULL(DeathCount, 0) + @Death,
        Headshot     = ISNULL(Headshot, 0) + @Head,
        AssistCount  = ISNULL(AssistCount, 0) + @Assist
    WHERE UserID = @UserID;
    SELECT 1;
END
GO

PRINT N'PBClan compatibility patch applied successfully.';
GO
