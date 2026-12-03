
--SELECT * FROM [kalido].[att_mga_company]
--SELECT * FROM edw_preprod.dbo.[att_mga_company]
--SELECT * FROM edw_preprod.dbo.att_mga_company
--SELECT BE_CD, COUNT(*) FROM [kalido].[att_mga_company] GROUP BY BE_CD HAVING COUNT(*) > 1 ORDER BY BE_CD

CREATE VIEW [kalido].[att_mga_company]
AS

--TIRS
SELECT
 CompanyCode COLLATE DATABASE_DEFAULT AS BE_CD
,CompanyName COLLATE DATABASE_DEFAULT AS BE_NAME
, DomicileCountry AS MGA_COUNTRY  -- DomicileCountry
, DomicileState AS MGA_STATE  -- DomicileState
, AddressLine1 AS MGA_ADDR_1  -- AddressLine1
, AddressLine2 AS MGA_ADDR_2  -- AddressLine2
, AddressLine3 AS MGA_ADDR_3  -- AddressLine3
, City AS MGA_CITY  -- City
, NAIC AS MGA_NAIC  -- NAIC
, ParentKey AS MGA_PARENT_KEY  -- ParentKey
, ProducerKey AS MGA_PROD_KEY  -- ProducerKey
, ProducerNumber AS MGA_PROD_NBR  -- ProducerNumber
, StatusFlag AS MGA_STATUS_FLG  -- StatusFlag
, TaxID AS MGA_TAX_ID  -- TaxID
, PhoneNumber AS MGA_PHONE  -- PhoneNumber
, PostalCode AS MGA_ZIP  -- PostalCode
--, RoleCode AS RoleCode
FROM edw_staging.tirs.[company]
WHERE RoleCode = 'MGA'

--SELECT RoleCode, COUNT(*) FROM edw_staging.[phoenix].[company] GROUP BY RoleCode ORDER BY RoleCode


