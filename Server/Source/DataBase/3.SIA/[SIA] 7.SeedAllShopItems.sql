USE [ShopInventoryAgent];
GO

/* ============================================================================
   Dev Shop Seeder for ShopInventoryAgent (3.SIA)
   - Marks all valid items in PB_BT_SShopItem permanent (AuthType = 3)
   - Seeds missing rows in PB_BT_SShopGoods, PB_GT_SShopGoodsPrice (500 Point),
     and PB_BT_SShopMatching so all items are buyable in the in-game Shop
   - Bumps PB_BT_SOper_VersionControl so Trans reloads and syncs to Game
   - Safe to re-run (idempotent)
   ============================================================================ */

SET NOCOUNT ON;
BEGIN TRAN;

-- 1. Make non-quest-card items in PB_BT_SShopItem permanent (AuthType=3), delete-on-expire (1), auto-start (1), and unrestricted
UPDATE dbo.PB_BT_SShopItem
SET AuthType = 3,
    AuthExpireType = 1,
    Expire = 0,
    AutoStart = 1,
    Restriction = 0,
    RestrictionType = 0,
    Condition = 0
WHERE ItemID > 0
  AND ItemID NOT BETWEEN 2600000 AND 2699999;

-- 1b. Keep Quest Cards (ITEM_TYPE_QUESTCARD = 26) as manual-auth count-based consumables (AuthType=1, AuthExpireType=1, AutoStart=2)
--     so GameServer AuthSendAuthItem consumes/deletes the purchased card row and allows repeated Mission Card purchases
UPDATE dbo.PB_BT_SShopItem
SET AuthType = 1,
    AuthExpireType = 1,
    Expire = 0,
    AutoStart = 2,
    Restriction = 0,
    RestrictionType = 0,
    Condition = 0
WHERE ItemID BETWEEN 2600000 AND 2699999;

-- 2. Insert missing Goods (GoodsID = ItemID * 100, Enable = 1, SaleType = 2 [Buy])
INSERT INTO dbo.PB_BT_SShopGoods (GoodsID, Enable, SaleType, Name, Description)
SELECT i.ItemID * 100,
       1,
       2,
       LEFT(ISNULL(i.Name, N''), 31),
       ISNULL(i.Description, N'')
FROM dbo.PB_BT_SShopItem i
WHERE i.ItemID > 0
  AND NOT EXISTS (
      SELECT 1 FROM dbo.PB_BT_SShopGoods g WHERE g.GoodsID = i.ItemID * 100
  );

-- 3. Insert missing Prices (PriceType = 0 [SHOP_REAL], 500 Point; mark classic rifles as NEW so default NEW/HOT tab isn't empty)
INSERT INTO dbo.PB_GT_SShopGoodsPrice (GoodsID, PriceType, Point, Cash, Coin, Mark)
SELECT i.ItemID * 100,
       0,
       500,
       0,
       0,
       CASE WHEN i.ItemID BETWEEN 103001 AND 103020 THEN 1 ELSE 0 END
FROM dbo.PB_BT_SShopItem i
WHERE i.ItemID > 0
  AND NOT EXISTS (
      SELECT 1 FROM dbo.PB_GT_SShopGoodsPrice p WHERE p.GoodsID = i.ItemID * 100 AND p.PriceType = 0
  );

-- 4. Insert missing Matchings (GoodsID = ItemID * 100 -> ItemID, ItemArg = 1, BonusArg = 0)
INSERT INTO dbo.PB_BT_SShopMatching (GoodsID, ItemID, ItemArg, BonusArg)
SELECT i.ItemID * 100,
       i.ItemID,
       1,
       0
FROM dbo.PB_BT_SShopItem i
WHERE i.ItemID > 0
  AND NOT EXISTS (
      SELECT 1 FROM dbo.PB_BT_SShopMatching m WHERE m.GoodsID = i.ItemID * 100 AND m.ItemID = i.ItemID
  );

-- 5. Bump Shop version so Trans reloads and syncs to Game automatically
INSERT INTO dbo.PB_BT_SOper_VersionControl ([Date], Command, ID)
VALUES (NULL, N'AddAllShopItemsPermanent', N'Admin');

COMMIT TRAN;
GO

-- Verify counts
SELECT 'PB_BT_SShopItem (active)' AS TableName, COUNT(*) AS TotalRows FROM dbo.PB_BT_SShopItem WHERE AuthType > 0 AND AuthExpireType > 0 AND AutoStart > 0
UNION ALL
SELECT 'PB_BT_SShopGoods (enabled)', COUNT(*) FROM dbo.PB_BT_SShopGoods WHERE Enable = 1
UNION ALL
SELECT 'PB_GT_SShopGoodsPrice', COUNT(*) FROM dbo.PB_GT_SShopGoodsPrice
UNION ALL
SELECT 'PB_BT_SShopMatching', COUNT(*) FROM dbo.PB_BT_SShopMatching
UNION ALL
SELECT 'ShopVersion (MAX Idx)', MAX(Idx) FROM dbo.PB_BT_SOper_VersionControl;
GO
