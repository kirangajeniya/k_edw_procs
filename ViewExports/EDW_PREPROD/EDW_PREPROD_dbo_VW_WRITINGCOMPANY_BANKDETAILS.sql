
--------------------------------------------------------------------------------
-- View: dbo.VW_WRITINGCOMPANY_BANKDETAILS
--------------------------------------------------------------------------------
-- 2022-08-28 ststeedman SD-133359 Add Branch address to EDW Consolidated Invoice Header - ETL Required
--------------------------------------------------------------------------------
CREATE VIEW dbo.VW_WRITINGCOMPANY_BANKDETAILS
AS
    --------------------------------------------------------------------------------
    SELECT
        ----------------------------------------------------------------------------
        --  ID
        --       ,MUID
        --       ,VersionName
        --       ,VersionNumber
        --       ,Version_ID
        --       ,VersionFlag
        [Name],
        Code,
        --       ,ChangeTrackingMask
        --       ,
        ----------------------------------------------------------------------------
        WritingCompany_Footer
    ----------------------------------------------------------------------------
    -- EnterDateTime,
    -- EnterUserName,
    -- EnterVersionNumber,
    -- LastChgDateTime,
    -- LastChgUserName,
    -- LastChgVersionNumber,
    -- ValidationStatus
    --------------------------------------------------------------------------------
    FROM MDS.mdm.WritingCompany_BankDetails
--------------------------------------------------------------------------------

