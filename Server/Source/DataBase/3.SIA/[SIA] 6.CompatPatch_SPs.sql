USE [ShopInventoryAgent]
GO

/* ============================================================================
   Compatibility Patch for ShopInventoryAgent (3.SIA)
   - Seeds initial shop version row if empty
   - Creates all Shop, FieldShop, WebGift, KickList, and PCCafe SPs expected
     by TransServer (PBTransDlg.exe) & SIAServer (PBSIADlg.exe)
   - Safe to re-run (idempotent)
   ============================================================================ */

-------------------------------------------------------------------------------
-- 1. Seed required version rows if empty
-------------------------------------------------------------------------------
IF NOT EXISTS (SELECT 1 FROM dbo.PB_BT_SOper_VersionControl)
BEGIN
    INSERT INTO dbo.PB_BT_SOper_VersionControl ([Date], [Command], [ID])
    VALUES (20261125, N'Init Shop Version', N'Zepetto');
END
GO

IF NOT EXISTS (SELECT 1 FROM dbo.PB_BT_SOper_FieldShopVersionControl)
BEGIN
    INSERT INTO dbo.PB_BT_SOper_FieldShopVersionControl (sdtDate, strID, strComment)
    VALUES (GETDATE(), N'Zepetto', N'Init FieldShop Version');
END
GO

-------------------------------------------------------------------------------
-- 2. Shop Loading Stored Procedures (TransServer -> ModuleDBShop_SP.cpp)
-------------------------------------------------------------------------------

-- 2.1 usp_ShopVersin_scan (note upstream spelling 'Versin')
IF OBJECT_ID(N'dbo.usp_ShopVersin_scan', N'P') IS NOT NULL DROP PROCEDURE dbo.usp_ShopVersin_scan;
GO
CREATE PROCEDURE dbo.usp_ShopVersin_scan
AS
BEGIN
    SET NOCOUNT ON;
    SELECT ISNULL(MAX(Idx), 1) AS ShopVersion
    FROM dbo.PB_BT_SOper_VersionControl;
END
GO

-- 2.2 usp_ShopItem_scan
IF OBJECT_ID(N'dbo.usp_ShopItem_scan', N'P') IS NOT NULL DROP PROCEDURE dbo.usp_ShopItem_scan;
GO
CREATE PROCEDURE dbo.usp_ShopItem_scan
AS
BEGIN
    SET NOCOUNT ON;
    SELECT
        ItemID,
        AuthType,
        AuthExpireType,
        Expire,
        AutoStart,
        [Name],
        Restriction,
        RestrictionType,
        Condition
    FROM dbo.PB_BT_SShopItem
    ORDER BY ItemID ASC;
END
GO

-- 2.3 usp_ShopTermAuth_scan
IF OBJECT_ID(N'dbo.usp_ShopTermAuth_scan', N'P') IS NOT NULL DROP PROCEDURE dbo.usp_ShopTermAuth_scan;
GO
CREATE PROCEDURE dbo.usp_ShopTermAuth_scan
AS
BEGIN
    SET NOCOUNT ON;
    SELECT ItemID, TermItemID, TermItemArg
    FROM dbo.PB_BT_SShopTermAuth;
END
GO

-- 2.4 usp_ShopItemRepair_scan
IF OBJECT_ID(N'dbo.usp_ShopItemRepair_scan', N'P') IS NOT NULL DROP PROCEDURE dbo.usp_ShopItemRepair_scan;
GO
CREATE PROCEDURE dbo.usp_ShopItemRepair_scan
AS
BEGIN
    SET NOCOUNT ON;
    SELECT ItemID, PricePoint, PriceCash, Durability
    FROM dbo.PB_BT_SShopItemRepair;
END
GO

-- 2.5 usp_ShopGoods_scan
IF OBJECT_ID(N'dbo.usp_ShopGoods_scan', N'P') IS NOT NULL DROP PROCEDURE dbo.usp_ShopGoods_scan;
GO
CREATE PROCEDURE dbo.usp_ShopGoods_scan
AS
BEGIN
    SET NOCOUNT ON;
    SELECT GoodsID, [Enable], SaleType, [Name]
    FROM dbo.PB_BT_SShopGoods
    ORDER BY GoodsID ASC;
END
GO

-- 2.6 usp_ShopGoodsPrice_scan
IF OBJECT_ID(N'dbo.usp_ShopGoodsPrice_scan', N'P') IS NOT NULL DROP PROCEDURE dbo.usp_ShopGoodsPrice_scan;
GO
CREATE PROCEDURE dbo.usp_ShopGoodsPrice_scan
AS
BEGIN
    SET NOCOUNT ON;
    SELECT GoodsID, PriceType, [Point], Cash, Coin, Mark
    FROM dbo.PB_GT_SShopGoodsPrice
    ORDER BY GoodsID ASC;
END
GO

-- 2.7 usp_ShopMatching_scan
IF OBJECT_ID(N'dbo.usp_ShopMatching_scan', N'P') IS NOT NULL DROP PROCEDURE dbo.usp_ShopMatching_scan;
GO
CREATE PROCEDURE dbo.usp_ShopMatching_scan
AS
BEGIN
    SET NOCOUNT ON;
    SELECT GoodsID, ItemID, ItemArg, BonusArg
    FROM dbo.PB_BT_SShopMatching
    ORDER BY GoodsID ASC;
END
GO

-- 2.8 usp_FieldShopVersion_scan & usp_FieldShopGoods_scan
IF OBJECT_ID(N'dbo.usp_FieldShopVersion_scan', N'P') IS NOT NULL DROP PROCEDURE dbo.usp_FieldShopVersion_scan;
GO
CREATE PROCEDURE dbo.usp_FieldShopVersion_scan
    @i32Version INT = 0
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @curVer INT;
    SELECT @curVer = ISNULL(MAX(i32Idx), 1) FROM dbo.PB_BT_SOper_FieldShopVersionControl;

    IF @curVer <= @i32Version
    BEGIN
        SELECT 1 AS Result, @curVer AS Ver, CAST(0 AS TINYINT) AS i8Idx, N'' AS strName;
        RETURN;
    END

    IF NOT EXISTS (SELECT 1 FROM dbo.PB_BT_SFieldShopCategory)
    BEGIN
        SELECT 1 AS Result, @curVer AS Ver, CAST(0 AS TINYINT) AS i8Idx, N'' AS strName;
        RETURN;
    END

    SELECT 2 AS Result, @curVer AS Ver, i8Idx, strName
    FROM dbo.PB_BT_SFieldShopCategory
    ORDER BY i8Idx ASC;
END
GO

IF OBJECT_ID(N'dbo.usp_FieldShopGoods_scan', N'P') IS NOT NULL DROP PROCEDURE dbo.usp_FieldShopGoods_scan;
GO
CREATE PROCEDURE dbo.usp_FieldShopGoods_scan
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM dbo.PB_BT_SFieldShopGoods)
    BEGIN
        SELECT 0 AS Result, CAST(0 AS TINYINT) AS i8Use, CAST(0 AS TINYINT) AS i8CategoryIdx,
               CAST(0 AS TINYINT) AS i8GoodsListIdx, CAST(0 AS TINYINT) AS i8GoodsDayList, 0 AS i32GoodsID;
        RETURN;
    END

    SELECT 1 AS Result, i8Use, i8CategoryIdx, i8GoodsListIdx, ISNULL(i8GoodsDayList, 1) AS i8GoodsDayList, i32GoodsID
    FROM dbo.PB_BT_SFieldShopGoods;
END
GO

-------------------------------------------------------------------------------
-- 3. WebGift, KickList & PCCafe Stored Procedures (PBLink)
-------------------------------------------------------------------------------
IF OBJECT_ID(N'dbo.usp_GiftDeliver_del', N'P') IS NOT NULL DROP PROCEDURE dbo.usp_GiftDeliver_del;
GO
CREATE PROCEDURE dbo.usp_GiftDeliver_del
    @dtDelete SMALLDATETIME = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SELECT 0 AS DeleteCount;
END
GO

IF OBJECT_ID(N'dbo.usp_GiftDeliver_sel_All', N'P') IS NOT NULL DROP PROCEDURE dbo.usp_GiftDeliver_sel_All;
GO
CREATE PROCEDURE dbo.usp_GiftDeliver_sel_All
    @ui8MaxCount TINYINT = 64
AS
BEGIN
    SET NOCOUNT ON;
    SELECT TOP 0
        0 AS Idx,
        CAST(0 AS BIGINT) AS UserUID,
        CAST(0 AS TINYINT) AS InsertType,
        0 AS GoodsID,
        N'' AS Message,
        0 AS BuyPrice;
END
GO

IF OBJECT_ID(N'dbo.usp_GiftDeliver_upd', N'P') IS NOT NULL DROP PROCEDURE dbo.usp_GiftDeliver_upd;
GO
CREATE PROCEDURE dbo.usp_GiftDeliver_upd
    @i32Idx     INT,
    @ui8State   TINYINT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT 1 AS Result;
END
GO

IF OBJECT_ID(N'dbo.usp_KickList_sel', N'P') IS NOT NULL DROP PROCEDURE dbo.usp_KickList_sel;
GO
CREATE PROCEDURE dbo.usp_KickList_sel
    @i32MaxCount INT = 64
AS
BEGIN
    SET NOCOUNT ON;
    SELECT TOP 0
        0 AS Idx,
        CAST(0 AS BIGINT) AS UserUID;
END
GO

IF OBJECT_ID(N'dbo.usp_KickList_upd', N'P') IS NOT NULL DROP PROCEDURE dbo.usp_KickList_upd;
GO
CREATE PROCEDURE dbo.usp_KickList_upd
    @i32Idx   INT,
    @ui8State TINYINT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT 1 AS Result;
END
GO

IF OBJECT_ID(N'dbo.usp_PCCafeVersion_sel', N'P') IS NOT NULL DROP PROCEDURE dbo.usp_PCCafeVersion_sel;
GO
CREATE PROCEDURE dbo.usp_PCCafeVersion_sel
AS
BEGIN
    SET NOCOUNT ON;
    SELECT 0 AS Version;
END
GO

IF OBJECT_ID(N'dbo.usp_PCCafe_scan', N'P') IS NOT NULL DROP PROCEDURE dbo.usp_PCCafe_scan;
GO
CREATE PROCEDURE dbo.usp_PCCafe_scan
AS
BEGIN
    SET NOCOUNT ON;
    SELECT TOP 0 CAST(0 AS BIGINT) AS StartIP, CAST(0 AS BIGINT) AS EndIP, CAST(0 AS TINYINT) AS Grade;
END
GO

PRINT N'ShopInventoryAgent (SIA) compatibility patch applied successfully.';
GO

-------------------------------------------------------------------------------
-- 4. User Inventory & GiftBox Tables and Stored Procedures (ModuleDBShop_SP)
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

PRINT N'ShopInventoryAgent (SIA) Inventory & GiftBox patch applied successfully.';
GO
