

CREATE VIEW [lkp].[LLOYDS_BROKER_8000_CODES]
AS

SELECT
code as BROKER_CODE,
[name] as BROKER_NAME,
[Lloyds 8000 Code] as LLOYDS_8000_CODE
FROM 
[MDS].[mdm].[broker]
WHERE 
[ValidationStatus] = 'Validation Succeeded' and [Lloyds 8000 Code] is not null
