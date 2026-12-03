
--SELECT * FROM [kalido].[att_bill_company]
--SELECT BE_CD, COUNT(*) FROM [kalido].[att_bill_company] GROUP BY BE_CD HAVING COUNT(*) > 1 ORDER BY BE_CD

CREATE VIEW [kalido].[att_bill_company]
AS

--Openbox
SELECT
       CompanyCode COLLATE DATABASE_DEFAULT AS BE_CD
      ,CompanyName COLLATE DATABASE_DEFAULT AS BE_NAME
      ,AddressLine1 COLLATE DATABASE_DEFAULT AS BILL_ADDR_1
      ,AddressLine2 COLLATE DATABASE_DEFAULT AS BILL_ADDR_2
      ,AddressLine3 COLLATE DATABASE_DEFAULT AS BILL_ADDR_3
      ,City COLLATE DATABASE_DEFAULT AS BILL_CITY
      ,NAIC COLLATE DATABASE_DEFAULT AS BILL_NAIC
      ,PARENT_KEY COLLATE DATABASE_DEFAULT AS BILL_PARENT_KEY
      ,PROD_KEY COLLATE DATABASE_DEFAULT AS BILL_PROD_KEY
      ,PROD_NBR COLLATE DATABASE_DEFAULT AS BILL_PROD_NBR
      ,STATUS_FLG COLLATE DATABASE_DEFAULT AS BILL_STATUS_FLG
      ,TAX_ID COLLATE DATABASE_DEFAULT AS BILL_TAX_ID
      ,PhoneNumber COLLATE DATABASE_DEFAULT AS BILL_PHONE
      ,PostalCode COLLATE DATABASE_DEFAULT AS BILL_ZIP
FROM edw_staging.openbox.Company
WHERE RoleCode = 'BKR'
--WHERE RoleCode = 'BKR'  -- TIRS_STG_CBE_BillingCompany_LLYDS  -- same
          --WHERE RoleCode = 'ASD'  -- TIRS_STG_CBE_CedingCompany_LLYDS
          --WHERE RoleCode = 'BKR'  -- TIRS_STG_CBE_BrokerCompany_LLYDS  -- same
          --WHERE RoleCode = 'UWR'  -- TIRS_STG_CBE_CurrentUnderwriter_LLYDS  -- same
          --WHERE RoleCode = 'UWR'  -- TIRS_STG_CBE_OriginalUnderwriter_LLYDS  -- same


UNION

--TIRS
SELECT
CompanyCode AS BILL_COMPANY_CD  -- CompanyCode
, CompanyName AS BILL_COMPANY_NAME  -- CompanyName
, AddressLine1 AS BILL_ADDR_1  -- AddressLine1
, AddressLine2 AS BILL_ADDR_2  -- AddressLine2
, AddressLine3 AS BILL_ADDR_3  -- AddressLine3
, City AS BILL_CITY  -- City
, NAIC AS BILL_NAIC  -- NAIC
, ParentKey AS BILL_PARENT_KEY  -- ParentKey
, ProducerKey AS BILL_PROD_KEY  -- ProducerKey
, ProducerNumber AS BILL_PROD_NBR  -- ProducerNumber
, StatusFlag AS BILL_STATUS_FLG  -- StatusFlag
, TaxID AS BILL_TAX_ID  -- TaxID
, PhoneNumber AS BILL_PHONE  -- PhoneNumber
, PostalCode AS BILL_ZIP  -- PostalCode
--, RoleCode AS RoleCode
--, DomicileCountry AS BILL_COUNTRY  -- DomicileCountry
--, DomicileState AS BILL_STATE  -- DomicileState
FROM edw_staging.tirs.[company]
WHERE RoleCode = 'Billing'


