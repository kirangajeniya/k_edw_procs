
--------------------------------------------------------------------------------
-- View: dbo.VW_LEGALENTITY_ADDRESS
--------------------------------------------------------------------------------
-- 2022-08-28 ststeedman SD-133359 Add Branch address to EDW Consolidated Invoice Header - ETL Required
--------------------------------------------------------------------------------
CREATE VIEW dbo.VW_LEGALENTITY_ADDRESS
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
        LegalEntity_Name,
        LegalEntity_Address_Line_1,
        LegalEntity_Address_Line_2,
        LegalEntity_Address_Line_3,
        LegalEntity_Address_City,
        LegalEntity_Address_State,
        LegalEntity_Address_Zip,
        LegalEntity_Country,
        LegalEntity_Telephone_No,
        LegalEntity_Fax_No,
        LegalEntity_Email
    ----------------------------------------------------------------------------
    -- EnterDateTime,
    -- EnterUserName,
    -- EnterVersionNumber,
    -- LastChgDateTime,
    -- LastChgUserName,
    -- LastChgVersionNumber,
    -- ValidationStatus
    --------------------------------------------------------------------------------
    FROM MDS.mdm.LegalEntity_Address
--------------------------------------------------------------------------------

