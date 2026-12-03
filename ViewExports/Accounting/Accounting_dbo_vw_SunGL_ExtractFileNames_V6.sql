

CREATE  VIEW [dbo].[vw_SunGL_ExtractFileNames_V6]

AS 

--Treatments where legalentity is MBU in customizations
SELECT distinct 
at.[AccountingTreatmentID],
[SubjectArea],
[FileSuffix],
[Treatment],
[JournalType],
[JournalTypeYE],
[JournalSource],
[LegalEntity],
[Frequency],
SOURCESYSTEM,
(LEGALENTITY+'_'+FILESUFFIX + 
CASE WHEN SOURCESYSTEM = 'AR' THEN ''
WHEN LTRIM(RTRIM(SOURCESYSTEM)) = 'IVOS' THEN 'D'
WHEN SOURCESYSTEM NOT IN ('IVOS','AR') THEN LEFT(SOURCESYSTEM,1) END +
CASE
WHEN ( [JournalType] IN ('ZSTAT','ZSTTA') OR [JournalTypeYE] IN ('ZSTAT','ZSTTA') ) THEN 'ZST' ELSE '' END +
CASE
WHEN FREQUENCY = 2 THEN ''  
WHEN FREQUENCY = 3 THEN '2'  
WHEN FREQUENCY = 7 THEN 'Q' END ) AS EXTRACT_FILE_NAME

FROM [admin].[AccountingTreatment_V6] at 
       
INNER JOIN

[admin].[AccountingTreatmentCustomizations_V6] cs
on at.AccountingTreatmentID = cs.AccountingTreatmentID

INNER JOIN [dbo].[MBU_LegalEntity_Map_V6] MAP
ON [MBU_CODE] = LEGALENTITY

AND FREQUENCY <> 1 AND SUBJECTAREA <> 'CASH'
AND ACTIVE = 1 
AND LEGALENTITY <> 'XHC'

UNION ALL

--Treatments where legalentity is L01 in customizations
SELECT distinct 
at.[AccountingTreatmentID],
[SubjectArea],
[FileSuffix],
[Treatment],
[JournalType],
[JournalTypeYE],
[JournalSource],
[LegalEntity],
[Frequency],
SOURCESYSTEM,
(MAP.[MBU_CODE]+'_'+FILESUFFIX + 
CASE WHEN SOURCESYSTEM = 'AR' THEN ''
WHEN LTRIM(RTRIM(SOURCESYSTEM)) = 'IVOS' THEN 'D'
WHEN SOURCESYSTEM NOT IN ('IVOS','AR') THEN LEFT(SOURCESYSTEM,1) END +
CASE
WHEN ( [JournalType] IN ('ZSTAT','ZSTTA') OR [JournalTypeYE] IN ('ZSTAT','ZSTTA') ) THEN 'ZST' ELSE '' END +
CASE
WHEN FREQUENCY = 2 THEN ''  
WHEN FREQUENCY = 3 THEN '2'  
WHEN FREQUENCY = 7 THEN 'Q' END ) AS EXTRACT_FILE_NAME

FROM [admin].[AccountingTreatment_V6] at 
       
INNER JOIN

[admin].[AccountingTreatmentCustomizations_V6] cs
on at.AccountingTreatmentID = cs.AccountingTreatmentID

INNER JOIN [dbo].[MBU_LegalEntity_Map_V6] MAP
ON [L01_ENTITY] = LEGALENTITY

AND FREQUENCY <> 1 AND SUBJECTAREA <> 'CASH'
AND ACTIVE = 1
AND LEGALENTITY <> 'XHC'

UNION ALL

---extract file names for PRP Files

SELECT distinct 
at.[AccountingTreatmentID],
[SubjectArea],
[FileSuffix],
[Treatment],
[JournalType],
[JournalTypeYE],
[JournalSource],
MAP.[MBU_CODE],
[Frequency],
SOURCESYSTEM,
(MAP.[MBU_CODE] +'_'+FILESUFFIX + 'P'
) AS EXTRACT_FILE_NAME

FROM [admin].[AccountingTreatment_V6] at 
       
INNER JOIN

[admin].[AccountingTreatmentCustomizations_V6] cs
on at.AccountingTreatmentID = cs.AccountingTreatmentID

INNER JOIN [dbo].[MBU_LegalEntity_Map_V6] MAP
ON [L01_ENTITY] = LEGALENTITY

AND FREQUENCY <> 1 AND SUBJECTAREA = 'CASH'

AND ACTIVE = 1

AND LEGALENTITY <> 'XHC'


UNION ALL

--FOR TREATMENT 100005

SELECT distinct 
at.[AccountingTreatmentID],
[SubjectArea],
[FileSuffix],
[Treatment],
[JournalType],
[JournalTypeYE],
[JournalSource],
[LegalEntity],
[Frequency],
SOURCESYSTEM,
(LEGALENTITY+'_'+FILESUFFIX + 'YYYYMMDD') AS EXTRACT_FILE_NAME


FROM [admin].[AccountingTreatment_V6] at 
       
INNER JOIN

[admin].[AccountingTreatmentCustomizations_V6] cs
on at.AccountingTreatmentID = cs.AccountingTreatmentID

INNER JOIN [dbo].[MBU_LegalEntity_Map_V6] MAP
ON [MBU_CODE] = LEGALENTITY

AND FREQUENCY = 1 
AND ACTIVE = 1
AND LEGALENTITY <> 'XHC'

UNION ALL

--FOR TREATMENT 100523

SELECT distinct 
at.[AccountingTreatmentID],
[SubjectArea],
[FileSuffix],
[Treatment],
[JournalType],
[JournalTypeYE],
[JournalSource],
[LegalEntity],
[Frequency],
SOURCESYSTEM,
('XXX'+'_'+FILESUFFIX+'G' ) AS EXTRACT_FILE_NAME


FROM [admin].[AccountingTreatment_V6] at 
       
INNER JOIN

[admin].[AccountingTreatmentCustomizations_V6] cs
on at.AccountingTreatmentID = cs.AccountingTreatmentID

WHERE AT.ACCOUNTINGTREATMENTID = 100523

UNION ALL

--FOR TREATMENT 100253
--HARDCODED AS L01 'AWL' IS A V4 LEGALENTITY CORRESPONDING VALUE FOR WHICH IS ELO

SELECT distinct 
at.[AccountingTreatmentID],
[SubjectArea],
[FileSuffix],
[Treatment],
[JournalType],
[JournalTypeYE],
[JournalSource],
[LegalEntity],
[Frequency],
SOURCESYSTEM,
('EUC'+'_'+'AR') AS EXTRACT_FILE_NAME


FROM [admin].[AccountingTreatment_V6] at 
       
INNER JOIN

[admin].[AccountingTreatmentCustomizations_V6] cs
on at.AccountingTreatmentID = cs.AccountingTreatmentID

WHERE AT.ACCOUNTINGTREATMENTID = 100253



