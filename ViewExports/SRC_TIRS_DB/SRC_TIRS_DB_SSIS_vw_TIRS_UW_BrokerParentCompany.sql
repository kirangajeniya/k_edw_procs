
/****** Object:  View [SSIS].[vw_TIRS_UW_Division]    Script Date: 06/11/2009 09:00:38 ******/



CREATE VIEW [SSIS].[vw_TIRS_UW_BrokerParentCompany]
AS


SELECT DISTINCT CONVERT(VARCHAR(200),parent_key) AS PARENT_COMPANY_CD, ISNULL(NULLIF(LTRIM(RTRIM(full_nm)),''),'Uncoded') AS PARENT_COMPANY_NAME,
ISNULL(NULLIF(LTRIM(RTRIM(prod_no)),''),'Uncoded') AS PARENT_PROD_NBR
FROM         SRC_TIRS_DB.dbo.VW_PRODUCER PROD_PARENT
GROUP BY  ISNULL(NULLIF(LTRIM(RTRIM(full_nm)),''),'Uncoded'), parent_key, prod_key, ISNULL(NULLIF(LTRIM(RTRIM(prod_no)),''),'Uncoded')
HAVING      (prod_key = parent_key)


UNION

SELECT '-9999' AS PARENT_COMPANY_CD,
'Uncoded' AS PARENT_COMPANY_NAME,
'Uncoded' AS PARENT_PROD_NBR





