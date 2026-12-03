
--SELECT * FROM [kalido].[att_schdl_company]
--SELECT * FROM edw_preprod.dbo.[att_schdl_company]
--SELECT * FROM edw_preprod.dbo.att_schdl_company
--SELECT BE_CD, COUNT(*) FROM [kalido].[att_schdl_company] GROUP BY BE_CD HAVING COUNT(*) > 1 ORDER BY BE_CD

CREATE VIEW [kalido].[att_schdl_company]
AS

--Openbox
SELECT
       CompanyCode COLLATE DATABASE_DEFAULT AS BE_CD
      ,CompanyName COLLATE DATABASE_DEFAULT AS BE_NAME
      ,DomicileCountryName AS SCHDL_COUNTRY
      ,DomicileStateName AS SCHDL_STATE
      ,AddressLine1 COLLATE DATABASE_DEFAULT AS SCHDL_ADDR_1
      ,AddressLine2 COLLATE DATABASE_DEFAULT AS SCHDL_ADDR_2
      ,AddressLine3 COLLATE DATABASE_DEFAULT AS SCHDL_ADDR_3
      ,City COLLATE DATABASE_DEFAULT AS SCHDL_CITY
      ,NAIC COLLATE DATABASE_DEFAULT AS SCHDL_NAIC
      ,PARENT_KEY COLLATE DATABASE_DEFAULT AS SCHDL_PARENT_KEY
      ,PROD_KEY COLLATE DATABASE_DEFAULT AS SCHDL_PROD_KEY
      ,PROD_NBR COLLATE DATABASE_DEFAULT AS SCHDL_PROD_NBR
      ,STATUS_FLG COLLATE DATABASE_DEFAULT AS SCHDL_STATUS_FLG
      ,TAX_ID COLLATE DATABASE_DEFAULT AS SCHDL_TAX_ID
      ,PhoneNumber COLLATE DATABASE_DEFAULT AS SCHDL_PHONE
      ,PostalCode COLLATE DATABASE_DEFAULT AS SCHDL_ZIP
FROM edw_staging.openbox.Company
WHERE RoleCode = 'BKR'
--WHERE RoleCode = 'ASD'  -- TIRS_STG_CBE_BillingCompany_LLYDS  -- same
          --WHERE RoleCode = 'ASD'  -- TIRS_STG_CBE_SCHDLCompany_LLYDS
          --WHERE RoleCode = 'BKR'  -- TIRS_STG_CBE_SCHDLCompany_LLYDS  -- same
          --WHERE RoleCode = 'UWR'  -- TIRS_STG_CBE_CurrentUnderwriter_LLYDS  -- same
          --WHERE RoleCode = 'UWR'  -- TIRS_STG_CBE_OriginalUnderwriter_LLYDS  -- same


UNION

--TIRS
SELECT
 CompanyCode COLLATE DATABASE_DEFAULT AS BE_CD
,CompanyName COLLATE DATABASE_DEFAULT AS BE_NAME
, DomicileCountry AS SCHDL_COUNTRY  -- DomicileCountry
, DomicileState AS SCHDL_STATE  -- DomicileState
, AddressLine1 AS SCHDL_ADDR_1  -- AddressLine1
, AddressLine2 AS SCHDL_ADDR_2  -- AddressLine2
, AddressLine3 AS SCHDL_ADDR_3  -- AddressLine3
, City AS SCHDL_CITY  -- City
, NAIC AS SCHDL_NAIC  -- NAIC
, ParentKey AS SCHDL_PARENT_KEY  -- ParentKey
, ProducerKey AS SCHDL_PROD_KEY  -- ProducerKey
, ProducerNumber AS SCHDL_PROD_NBR  -- ProducerNumber
, StatusFlag AS SCHDL_STATUS_FLG  -- StatusFlag
, TaxID AS SCHDL_TAX_ID  -- TaxID
, PhoneNumber AS SCHDL_PHONE  -- PhoneNumber
, PostalCode AS SCHDL_ZIP  -- PostalCode
--, RoleCode AS RoleCode
FROM edw_staging.tirs.[company]
WHERE RoleCode = 'Schedule F'

--SELECT RoleCode, COUNT(*) FROM edw_staging.[phoenix].[company] GROUP BY RoleCode ORDER BY RoleCode




