
--SELECT * FROM [kalido].[att_cedng_company]
--SELECT * FROM edw_preprod.dbo.[att_cedng_company]
--SELECT * FROM edw_preprod.dbo.att_cedng_company
--SELECT BE_CD, COUNT(*) FROM [kalido].[att_cedng_company] GROUP BY BE_CD HAVING COUNT(*) > 1 ORDER BY BE_CD

CREATE VIEW [kalido].[att_cedng_company]
AS

--Openbox
SELECT
       CompanyCode COLLATE DATABASE_DEFAULT AS BE_CD
      ,CompanyName COLLATE DATABASE_DEFAULT AS BE_NAME
      ,DomicileCountryName AS CEDING_COUNTRY
      ,DomicileStateName AS CEDING_STATE
      ,AddressLine1 COLLATE DATABASE_DEFAULT AS CEDNG_ADDR_1
      ,AddressLine2 COLLATE DATABASE_DEFAULT AS CEDNG_ADDR_2
      ,AddressLine3 COLLATE DATABASE_DEFAULT AS CEDNG_ADDR_3
      ,City COLLATE DATABASE_DEFAULT AS CEDNG_CITY
      ,NAIC COLLATE DATABASE_DEFAULT AS CEDNG_NAIC
      ,PARENT_KEY COLLATE DATABASE_DEFAULT AS CEDNG_PARENT_KEY
      ,PROD_KEY COLLATE DATABASE_DEFAULT AS CEDNG_PROD_KEY
      ,PROD_NBR COLLATE DATABASE_DEFAULT AS CEDNG_PROD_NBR
      ,STATUS_FLG COLLATE DATABASE_DEFAULT AS CEDNG_STATUS_FLG
      ,TAX_ID COLLATE DATABASE_DEFAULT AS CEDNG_TAX_ID
      ,PhoneNumber COLLATE DATABASE_DEFAULT AS CEDNG_PHONE
      ,PostalCode COLLATE DATABASE_DEFAULT AS CEDNG_ZIP
FROM edw_staging.openbox.Company
WHERE AssuredFlag = 'Y'
--WHERE RoleCode = 'BKR'
--WHERE RoleCode = 'ASD'  -- TIRS_STG_CBE_BillingCompany_LLYDS  -- same
          --WHERE RoleCode = 'ASD'  -- TIRS_STG_CBE_CedingCompany_LLYDS
          --WHERE RoleCode = 'BKR'  -- TIRS_STG_CBE_CEDNGCompany_LLYDS  -- same
          --WHERE RoleCode = 'UWR'  -- TIRS_STG_CBE_CurrentUnderwriter_LLYDS  -- same
          --WHERE RoleCode = 'UWR'  -- TIRS_STG_CBE_OriginalUnderwriter_LLYDS  -- same



UNION

--TIRS
SELECT
 CompanyCode COLLATE DATABASE_DEFAULT AS BE_CD
,CompanyName COLLATE DATABASE_DEFAULT AS BE_NAME
, DomicileCountry AS CEDING_COUNTRY  -- DomicileCountry
, DomicileState AS CEDING_STATE  -- DomicileState
, AddressLine1 AS CEDNG_ADDR_1  -- AddressLine1
, AddressLine2 AS CEDNG_ADDR_2  -- AddressLine2
, AddressLine3 AS CEDNG_ADDR_3  -- AddressLine3
, City AS CEDNG_CITY  -- City
, NAIC AS CEDNG_NAIC  -- NAIC
, ParentKey AS CEDNG_PARENT_KEY  -- ParentKey
, ProducerKey AS CEDNG_PROD_KEY  -- ProducerKey
, ProducerNumber AS CEDNG_PROD_NBR  -- ProducerNumber
, StatusFlag AS CEDNG_STATUS_FLG  -- StatusFlag
, TaxID AS CEDNG_TAX_ID  -- TaxID
, PhoneNumber AS CEDNG_PHONE  -- PhoneNumber
, PostalCode AS CEDNG_ZIP  -- PostalCode
--, RoleCode AS RoleCode
FROM edw_staging.tirs.[company]
WHERE RoleCode = 'Ceding'

--SELECT * FROM edw_staging.tirs.[company] WHERE RoleCode = 'Ceding'



