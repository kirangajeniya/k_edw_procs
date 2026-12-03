
--SELECT * FROM [kalido].[att_brkr_company]
--SELECT * FROM edw_preprod.dbo.[att_brkr_company]
--SELECT * FROM edw_preprod.dbo.att_brkr_company
--SELECT BE_CD, COUNT(*) FROM [kalido].[att_brkr_company] GROUP BY BE_CD HAVING COUNT(*) > 1 ORDER BY BE_CD

CREATE VIEW [kalido].[att_brkr_company]
AS

--Openbox
SELECT
       CompanyCode COLLATE DATABASE_DEFAULT AS BE_CD
      ,CompanyName COLLATE DATABASE_DEFAULT AS BE_NAME
      ,DomicileCountryName AS BRKR_COUNTRY
      ,DomicileStateName AS BRKR_STATE
      ,AddressLine1 COLLATE DATABASE_DEFAULT AS BRKR_ADDR_1
      ,AddressLine2 COLLATE DATABASE_DEFAULT AS BRKR_ADDR_2
      ,AddressLine3 COLLATE DATABASE_DEFAULT AS BRKR_ADDR_3
      ,City COLLATE DATABASE_DEFAULT AS BRKR_CITY
      ,NAIC COLLATE DATABASE_DEFAULT AS BRKR_NAIC
      ,PARENT_KEY COLLATE DATABASE_DEFAULT AS BRKR_PARENT_KEY
      ,PROD_KEY COLLATE DATABASE_DEFAULT AS BRKR_PROD_KEY
      ,PROD_NBR COLLATE DATABASE_DEFAULT AS BRKR_PROD_NBR
      ,STATUS_FLG COLLATE DATABASE_DEFAULT AS BRKR_STATUS_FLG
      ,TAX_ID COLLATE DATABASE_DEFAULT AS BRKR_TAX_ID
      ,PhoneNumber COLLATE DATABASE_DEFAULT AS BRKR_PHONE
      ,PostalCode COLLATE DATABASE_DEFAULT AS BRKR_ZIP
FROM edw_staging.openbox.Company
WHERE RoleCode = 'BKR'  -- TIRS_STG_CBE_BillingCompany_LLYDS  -- same
          --WHERE RoleCode = 'ASD'  -- TIRS_STG_CBE_CedingCompany_LLYDS
          --WHERE RoleCode = 'BKR'  -- TIRS_STG_CBE_BrokerCompany_LLYDS  -- same
          --WHERE RoleCode = 'UWR'  -- TIRS_STG_CBE_CurrentUnderwriter_LLYDS  -- same
          --WHERE RoleCode = 'UWR'  -- TIRS_STG_CBE_OriginalUnderwriter_LLYDS  -- same


UNION

--TIRS
SELECT
 CompanyCode COLLATE DATABASE_DEFAULT AS BE_CD
,CompanyName COLLATE DATABASE_DEFAULT AS BE_NAME
, DomicileCountry AS BRKR_COUNTRY  -- DomicileCountry
, DomicileState AS BRKR_STATE  -- DomicileState
, AddressLine1 AS BRKR_ADDR_1  -- AddressLine1
, AddressLine2 AS BRKR_ADDR_2  -- AddressLine2
, AddressLine3 AS BRKR_ADDR_3  -- AddressLine3
, City AS BRKR_CITY  -- City
, NAIC AS BRKR_NAIC  -- NAIC
, ParentKey AS BRKR_PARENT_KEY  -- ParentKey
, ProducerKey AS BRKR_PROD_KEY  -- ProducerKey
, ProducerNumber AS BRKR_PROD_NBR  -- ProducerNumber
, StatusFlag AS BRKR_STATUS_FLG  -- StatusFlag
, TaxID AS BRKR_TAX_ID  -- TaxID
, PhoneNumber AS BRKR_PHONE  -- PhoneNumber
, PostalCode AS BRKR_ZIP  -- PostalCode
--, RoleCode AS RoleCode
FROM edw_staging.tirs.[company]
WHERE RoleCode = 'Broker'

