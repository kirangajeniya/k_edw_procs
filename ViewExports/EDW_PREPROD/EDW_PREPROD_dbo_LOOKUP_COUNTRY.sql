
CREATE VIEW [dbo].[LOOKUP_COUNTRY]
AS

SELECT  c.[ISO Numeric] AS COUNTRY_ISO_CODE ,
       l.code COLLATE Latin1_General_CI_AI AS COUNTRY_NAME ,
       c.[ISO English Short Name] AS COUNTRY_ISO_NAME ,
       c.[ISO Alpha-2 Code] AS COUNTRY_ISO_ALPHA_2 ,
       c.[ISO Alpha-3 Code] AS COUNTRY_ISO_ALPHA_3 ,
       c.[Lloyds Country Code] AS LLOYDS_COUNTRY_CODE ,
       c.[AW Targeted_Name] AS AW_TARGETED_FLAG
FROM    [MDS].[mdm].[COUNTRY] c
        LEFT OUTER JOIN MDS.mdm.Location l ON   l.Country_Code = c.Code
WHERE   l.ValidationStatus='Validation Succeeded' 
AND
        c.[ValidationStatus] = 'Validation Succeeded'



