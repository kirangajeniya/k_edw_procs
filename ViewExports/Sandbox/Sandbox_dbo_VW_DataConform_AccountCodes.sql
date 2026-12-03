

--drop view Vw_DataConform_AccountCodes
CREATE VIEW [dbo].[VW_DataConform_AccountCodes]
AS

SELECT DISTINCT MeasureType,Accountcode,AccountDescription
FROM(

SELECT 'OSLR' AS MeasureType,* FROM accounting.at.accountingtreatmentcontrol
WHERE (AccountDescription like '%OSLR%'
OR AccountDescription like '% LAE%Reserve%'
OR AccountDescription like '%Reserve% LAE%')
AND AccountDescription NOT LIKE 'ICP%'
--AND AccountDescription NOT LIKE '%ALAE%'
--order by accountcode

UNION ALL

SELECT 'OSLR' AS MeasureType,* FROM accounting.admin.accountingtreatmentcontrol_v6
WHERE (AccountDescription like '%OSLR%'
OR AccountDescription like '% LAE%Reserve%'
OR AccountDescription like '%Reserve% LAE%')
AND AccountDescription NOT LIKE 'ICP%'
AND AccountingTreatmentID not in(100009,100084)
--AND AccountDescription NOT LIKE '%ALAE%'
)A

