
CREATE VIEW [lkp].[COUNTRY]
AS

SELECT
[ISO Numeric] as COUNTRY_ISO_CODE,
[Name] collate Latin1_General_CI_AI as COUNTRY_NAME,
[ISO English Short Name] as COUNTRY_ISO_NAME,
[ISO Alpha-2 Code] as COUNTRY_ISO_ALPHA_2,
[ISO Alpha-3 Code] as COUNTRY_ISO_ALPHA_3,
[Lloyds Country Code] as LLOYDS_COUNTRY_CODE,
[AW Targeted_Name] as AW_TARGETED_FLAG
FROM 
[MDS].[mdm].[COUNTRY]
WHERE 
[ValidationStatus] = 'Validation Succeeded'



