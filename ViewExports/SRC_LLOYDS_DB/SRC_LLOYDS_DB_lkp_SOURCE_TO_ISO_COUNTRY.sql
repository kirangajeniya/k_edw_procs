
CREATE VIEW [lkp].[SOURCE_TO_ISO_COUNTRY]
AS

select 
l.code collate Latin1_General_CI_AI as SOURCE_COUNTRY,
c.name collate Latin1_General_CI_AI as MAPPED_COUNTRY,
c.[ISO Standard_Name]as IS_MAPPED_COUNTRY_ISO_STANDARD,
c.[ISO Alpha-2 Code] as ISO_ALPHA_2_CODE, 
c.[ISO Alpha-3 Code]as ISO_ALPHA_3_CODE,
c.[ISO Numeric] as ISO_NUMERIC_CODE,
c.[ISO English Short Name] as ISO_ENGLISH_SHORT_NAME, 
c.[Lloyds Materiality_Name] as IS_LLOYDS_MATERIAL, 
c.[Lloyds Country Code] as LLOYDS_COUNTRY_CODE, 
c.[European Economic Area Member_Name] as IS_EUROPEAN_ECONOMIC_AREA,
c.[AW Targeted_Name] as IS_AW_TARGETED
FROM MDS.mdm.Location l 
inner join MDS.mdm.Country c on l.Country_Code = c.Code
where
l.ValidationStatus='Validation Succeeded' and
c.ValidationStatus='Validation Succeeded' 



