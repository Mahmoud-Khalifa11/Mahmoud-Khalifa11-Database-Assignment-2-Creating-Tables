USE master;
GO
IF DB_ID(N'BidNile') IS NOT NULL
BEGIN
    ALTER DATABASE BidNile SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE BidNile;
END
GO
CREATE DATABASE BidNile;
GO
USE BidNile;
GO

CREATE SCHEMA Membership;
GO
CREATE SCHEMA Logistics;
GO
CREATE SCHEMA Catalog;
GO
CREATE SCHEMA Sales;
GO

/* ------------------------- Schema: Membership ------------------------- */

CREATE TABLE Membership.City
(
    CityId       INT IDENTITY(1,1)  NOT NULL,
    Name         NVARCHAR(60)       NOT NULL,
    CountryCode  CHAR(2)            NOT NULL,
    CONSTRAINT PK_City PRIMARY KEY (CityId),
    CONSTRAINT UQ_City_CountryCode_Name UNIQUE (CountryCode, Name),     
    CONSTRAINT CK_City_CountryCode CHECK (CountryCode IN ('EG', 'SA', 'AE'))   
);
GO

CREATE TABLE Membership.Member
(
    MemberId     UNIQUEIDENTIFIER   NOT NULL
                 CONSTRAINT DF_Member_MemberId DEFAULT NEWID(),        
    FullName     NVARCHAR(100)      NOT NULL,
    Email        VARCHAR(254)       NOT NULL,
    Mobile       VARCHAR(16)        NOT NULL,
    NationalId   VARCHAR(20)        NOT NULL,
    BirthDate    DATE               NOT NULL,
    IsVerified   BIT                NOT NULL
                 CONSTRAINT DF_Member_IsVerified DEFAULT 0,
    CreatedAt    DATETIME2(3)       NOT NULL
                 CONSTRAINT DF_Member_CreatedAt DEFAULT SYSDATETIME(),  
    CityId       INT                NOT NULL,                            
    InvitedById  UNIQUEIDENTIFIER   NULL,                                
    CONSTRAINT PK_Member PRIMARY KEY (MemberId),
    CONSTRAINT UQ_Member_Email UNIQUE (Email),                          
    CONSTRAINT UQ_Member_NationalId UNIQUE (NationalId),
    CONSTRAINT CK_Member_NationalId CHECK (NationalId NOT LIKE '%[^A-Za-z0-9]%'),
    CONSTRAINT CK_Member_Mobile CHECK (Mobile LIKE '+%'),
    CONSTRAINT CK_Member_BirthDate CHECK (BirthDate <= DATEADD(YEAR, -18, CAST(GETDATE() AS DATE)))  -- 18+
);
GO

CREATE TABLE Membership.Wallet
(
    MemberId     UNIQUEIDENTIFIER   NOT NULL,                            
    Balance      DECIMAL(12,2)      NOT NULL
                 CONSTRAINT DF_Wallet_Balance DEFAULT 0,
    HeldAmount   DECIMAL(12,2)      NOT NULL
                 CONSTRAINT DF_Wallet_HeldAmount DEFAULT 0,
    Currency     CHAR(3)            NOT NULL
                 CONSTRAINT DF_Wallet_Currency DEFAULT 'EGP',           
    UpdatedAt    DATETIME2(3)       NOT NULL
                 CONSTRAINT DF_Wallet_UpdatedAt DEFAULT SYSDATETIME(),
    CONSTRAINT PK_Wallet PRIMARY KEY (MemberId),
    CONSTRAINT CK_Wallet_Balance CHECK (Balance >= 0),                   
    CONSTRAINT CK_Wallet_HeldAmount CHECK (HeldAmount >= 0),
    CONSTRAINT CK_Wallet_Held_LE_Balance CHECK (HeldAmount <= Balance)   
);
GO

/* ------------------------- Schema: Logistics -------------------------- */

CREATE TABLE Logistics.Warehouse
(
    WarehouseId   INT IDENTITY(1,1) NOT NULL,
    Name          NVARCHAR(80)      NOT NULL,
    Capacity      INT               NOT NULL,                           
    Latitude      FLOAT             NOT NULL,
    Longitude     FLOAT             NOT NULL,
    CityId        INT               NOT NULL,                            
    ManagerId     UNIQUEIDENTIFIER  NULL,                             
    ManagerSince  DATE              NULL,
    CONSTRAINT PK_Warehouse PRIMARY KEY (WarehouseId),
    CONSTRAINT UQ_Warehouse_Name UNIQUE (Name),
    CONSTRAINT CK_Warehouse_Capacity CHECK (Capacity > 0),
    CONSTRAINT CK_Warehouse_Latitude CHECK (Latitude BETWEEN -90 AND 90),
    CONSTRAINT CK_Warehouse_Longitude CHECK (Longitude BETWEEN -180 AND 180)
);
GO
CREATE UNIQUE INDEX UQ_Warehouse_ManagerId
    ON Logistics.Warehouse (ManagerId) WHERE ManagerId IS NOT NULL;
GO

CREATE TABLE Logistics.Employee
(
    MemberId      UNIQUEIDENTIFIER  NOT NULL,                         
    WarehouseId   INT               NOT NULL,                           
    CONSTRAINT PK_Employee PRIMARY KEY (MemberId)
);
GO

/* -------------------------- Schema: Catalog --------------------------- */

CREATE TABLE Catalog.Category
(
    CategoryCode  INT               NOT NULL,                   
    NameEn        VARCHAR(50)       NOT NULL,
    NameAr        NVARCHAR(50)      NULL,
    CommissionPct DECIMAL(4,2)      NOT NULL,
    ParentCode    INT               NULL,                            
    CONSTRAINT PK_Category PRIMARY KEY (CategoryCode),
    CONSTRAINT UQ_Category_NameEn UNIQUE (NameEn),
    CONSTRAINT CK_Category_CommissionPct CHECK (CommissionPct BETWEEN 0 AND 30)
);
GO

CREATE TABLE Catalog.Item
(
    ItemId          INT IDENTITY(1,1) NOT NULL,
    Title           NVARCHAR(150)     NOT NULL,
    Description     NVARCHAR(MAX)     NULL,
    ConditionScore  TINYINT           NOT NULL,
    Specs           NVARCHAR(MAX)     NOT NULL,                       
    ListedAt        DATETIME2(3)      NOT NULL
                    CONSTRAINT DF_Item_ListedAt DEFAULT SYSDATETIME(),
    SellerId        UNIQUEIDENTIFIER  NOT NULL,                      
    InspectorId     UNIQUEIDENTIFIER  NULL,                              
    CategoryCode    INT               NOT NULL,                          
    WarehouseId     INT               NULL,                              
    CONSTRAINT PK_Item PRIMARY KEY (ItemId),
    CONSTRAINT CK_Item_ConditionScore CHECK (ConditionScore BETWEEN 1 AND 10),
    CONSTRAINT CK_Item_Specs CHECK (ISJSON(Specs) = 1),
    CONSTRAINT CK_Item_Seller_NE_Inspector CHECK (SellerId <> InspectorId)
);
GO

CREATE TABLE Catalog.ItemPhoto                                         
(
    ItemId     INT           NOT NULL,                                  
    PhotoNo    TINYINT       NOT NULL,
    Url        VARCHAR(500)  NOT NULL,
    IsMain     BIT           NOT NULL
               CONSTRAINT DF_ItemPhoto_IsMain DEFAULT 0,
    CONSTRAINT PK_ItemPhoto PRIMARY KEY (ItemId, PhotoNo),              
    CONSTRAINT CK_ItemPhoto_PhotoNo CHECK (PhotoNo BETWEEN 1 AND 20)
);
GO

/* --------------------------- Schema: Sales ---------------------------- */

CREATE TABLE Sales.Auction
(
    AuctionId     INT IDENTITY(1,1) NOT NULL,
    StartPrice    DECIMAL(12,2)     NOT NULL,
    ReservePrice  DECIMAL(12,2)     NULL,
    BidIncrement  DECIMAL(12,2)     NOT NULL
                  CONSTRAINT DF_Auction_BidIncrement DEFAULT 50.00,
    StartsAt      DATETIMEOFFSET    NOT NULL,
    EndsAt        DATETIMEOFFSET    NOT NULL,
    Status        VARCHAR(20)       NOT NULL
                  CONSTRAINT DF_Auction_Status DEFAULT 'Draft',
    ItemId        INT               NOT NULL,                           
    CONSTRAINT PK_Auction PRIMARY KEY (AuctionId),
    CONSTRAINT CK_Auction_StartPrice CHECK (StartPrice > 0),
    CONSTRAINT CK_Auction_ReservePrice CHECK (ReservePrice >= StartPrice),
    CONSTRAINT CK_Auction_BidIncrement CHECK (BidIncrement > 0),
    CONSTRAINT CK_Auction_Dates CHECK (EndsAt > StartsAt),
    CONSTRAINT CK_Auction_Status CHECK (Status IN ('Draft', 'Live', 'Ended', 'Cancelled'))
);
GO

CREATE TABLE Sales.Bid
(
    BidId       BIGINT IDENTITY(1,1) NOT NULL,                           
    Amount      DECIMAL(12,2)        NOT NULL,
    PlacedAt    DATETIME2(3)         NOT NULL
                CONSTRAINT DF_Bid_PlacedAt DEFAULT SYSDATETIME(),
    IpAddress   VARCHAR(45)          NOT NULL,                           
    AuctionId   INT                  NOT NULL,                          
    MemberId    UNIQUEIDENTIFIER     NOT NULL,                           
    CONSTRAINT PK_Bid PRIMARY KEY (BidId),
    CONSTRAINT UQ_Bid_AuctionId_Amount UNIQUE (AuctionId, Amount),
    CONSTRAINT CK_Bid_Amount CHECK (Amount > 0)
);
GO

CREATE TABLE Sales.AuctionFollow
(
    MemberId    UNIQUEIDENTIFIER  NOT NULL,                             
    AuctionId   INT               NOT NULL,                              
    FollowedAt  DATETIME2(3)      NOT NULL
                CONSTRAINT DF_AuctionFollow_FollowedAt DEFAULT SYSDATETIME(),
    CONSTRAINT PK_AuctionFollow PRIMARY KEY (MemberId, AuctionId)       
);
GO


-- 3.1  Membership
ALTER TABLE Membership.Member
    ADD CONSTRAINT FK_Member_City FOREIGN KEY (CityId)
        REFERENCES Membership.City (CityId);
GO
-- 3.1  recursive: who invited whom
ALTER TABLE Membership.Member
    ADD CONSTRAINT FK_Member_Member_InvitedBy FOREIGN KEY (InvitedById)
        REFERENCES Membership.Member (MemberId);
GO
-- 3.1  1:1 wallet
ALTER TABLE Membership.Wallet
    ADD CONSTRAINT FK_Wallet_Member FOREIGN KEY (MemberId)
        REFERENCES Membership.Member (MemberId);
GO

-- 3.1  Logistics
ALTER TABLE Logistics.Warehouse
    ADD CONSTRAINT FK_Warehouse_City FOREIGN KEY (CityId)
        REFERENCES Membership.City (CityId);
GO
ALTER TABLE Logistics.Employee
    ADD CONSTRAINT FK_Employee_Member FOREIGN KEY (MemberId)
        REFERENCES Membership.Member (MemberId);
GO
-- 3.1  
ALTER TABLE Logistics.Employee
    ADD CONSTRAINT FK_Employee_Warehouse FOREIGN KEY (WarehouseId)
        REFERENCES Logistics.Warehouse (WarehouseId);
GO
ALTER TABLE Logistics.Warehouse
    ADD CONSTRAINT FK_Warehouse_Employee_Manager FOREIGN KEY (ManagerId)
        REFERENCES Logistics.Employee (MemberId);
GO

-- 3.1  Catalog
ALTER TABLE Catalog.Category
    ADD CONSTRAINT FK_Category_Category_Parent FOREIGN KEY (ParentCode)
        REFERENCES Catalog.Category (CategoryCode);
GO
ALTER TABLE Catalog.Item
    ADD CONSTRAINT FK_Item_Member_Seller FOREIGN KEY (SellerId)
        REFERENCES Membership.Member (MemberId);
GO
ALTER TABLE Catalog.Item
    ADD CONSTRAINT FK_Item_Member_Inspector FOREIGN KEY (InspectorId)
        REFERENCES Membership.Member (MemberId);
GO
ALTER TABLE Catalog.Item
    ADD CONSTRAINT FK_Item_Category FOREIGN KEY (CategoryCode)
        REFERENCES Catalog.Category (CategoryCode);
GO
ALTER TABLE Catalog.Item
    ADD CONSTRAINT FK_Item_Warehouse FOREIGN KEY (WarehouseId)
        REFERENCES Logistics.Warehouse (WarehouseId);
GO
-- 3.1 
ALTER TABLE Catalog.ItemPhoto
    ADD CONSTRAINT FK_ItemPhoto_Item FOREIGN KEY (ItemId)
        REFERENCES Catalog.Item (ItemId)
        ON DELETE CASCADE;
GO

-- 3.1  Sales
ALTER TABLE Sales.Auction
    ADD CONSTRAINT FK_Auction_Item FOREIGN KEY (ItemId)
        REFERENCES Catalog.Item (ItemId);
GO
ALTER TABLE Sales.Bid
    ADD CONSTRAINT FK_Bid_Auction FOREIGN KEY (AuctionId)
        REFERENCES Sales.Auction (AuctionId);
GO
ALTER TABLE Sales.Bid
    ADD CONSTRAINT FK_Bid_Member FOREIGN KEY (MemberId)
        REFERENCES Membership.Member (MemberId);
GO
ALTER TABLE Sales.AuctionFollow
    ADD CONSTRAINT FK_AuctionFollow_Member FOREIGN KEY (MemberId)
        REFERENCES Membership.Member (MemberId);
GO
ALTER TABLE Sales.AuctionFollow
    ADD CONSTRAINT FK_AuctionFollow_Auction FOREIGN KEY (AuctionId)
        REFERENCES Sales.Auction (AuctionId);
GO


-- 3.2

ALTER TABLE Membership.Member
    ADD Applanguage CHAR(2) NOT NULL
        CONSTRAINT DF_Member_AppLanguage DEFAULT 'ar'
        CONSTRAINT CK_Member_AppLanguage CHECK (AppLanguage IN ('ar' , 'en'));
GO


-- 3.3

ALTER TABLE Catalog.Item
    ADD IsFeatured BIT NOT NULL
        CONSTRAINT DF_Item_IsFeatured DEFAULT 0;
GO


/*SELECT TOP 5 * FROM Membership.Member;
SELECT TOP 5 * FROM Catalog.Item*/



--3.4
EXEC sp_rename 'Sales.Bid.IpAddress', 'DeviceIp', 'COLUMN';
GO
-- 3.4  
ALTER TABLE Logistics.Warehouse
    DROP CONSTRAINT CK_Warehouse_Capacity;
GO
-- 3.4
EXEC sp_rename 'Logistics.Warehouse.Capacity', 'MaxItems', 'COLUMN';
GO
-- 3.4
ALTER TABLE Logistics.Warehouse
    ADD CONSTRAINT CK_Warehouse_MaxItems CHECK (MaxItems > 0);
GO


-- 3.5
ALTER TABLE Membership.Member
    ALTER COLUMN FullName NVARCHAR(150) NOT NULL;
GO


-- 3.6
ALTER TABLE Logistics.Warehouse
    DROP CONSTRAINT CK_Warehouse_MaxItems;
GO
-- 3.6
ALTER TABLE Logistics.Warehouse
    ALTER COLUMN MaxItems SMALLINT NOT NULL;
GO
-- 3.6
ALTER TABLE Logistics.Warehouse
    ADD CONSTRAINT CK_Warehouse_MaxItems CHECK (MaxItems > 0 AND MaxItems <= 30000);
GO



-- 3.7
ALTER TABLE Catalog.Category
    DROP CONSTRAINT CK_Category_CommissionPct;
GO
-- 3.7
ALTER TABLE Catalog.Category
    ADD CONSTRAINT CK_Category_CommissionPct CHECK (CommissionPct BETWEEN 0 AND 25);
GO


-- 3.8
ALTER TABLE Sales.Auction
    DROP CONSTRAINT CK_Auction_Status, DF_Auction_Status;
GO
-- 3.8
ALTER TABLE Sales.Auction
    ADD CONSTRAINT CK_Auction_Status
        CHECK (Status IN ('Draft', 'PendingReview', 'Live', 'Ended', 'Cancelled'));
GO
-- 3.8
ALTER TABLE Sales.Auction
    ADD CONSTRAINT DF_Auction_Status DEFAULT 'PendingReview' FOR Status;
GO


-- 3.9
ALTER TABLE Sales.Auction
    ADD BuyNowPrice DECIMAL(12,2) NULL;
GO
-- 3.9
ALTER TABLE Sales.Auction WITH CHECK
    ADD CONSTRAINT CK_Auction_BuyNowPrice CHECK (BuyNowPrice > StartPrice);
GO


-- 3.10
ALTER TABLE Membership.Member
    ADD CONSTRAINT UQ_Member_Mobile UNIQUE (Mobile);
GO


-- 3.11
ALTER TABLE Membership.Member
    ADD VerifiedAt DATETIME2(3) NULL;
GO
-- 3.11
ALTER TABLE Membership.Member
    DROP CONSTRAINT DF_Member_IsVerified;
GO
-- 3.11
ALTER TABLE Membership.Member
    DROP COLUMN IsVerified;
GO


-- 3.12
CREATE SCHEMA Marketing;
GO
-- 3.12
ALTER SCHEMA Marketing TRANSFER Sales.AuctionFollow;
GO
