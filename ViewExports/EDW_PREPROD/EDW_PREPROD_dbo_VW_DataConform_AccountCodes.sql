
--------------------------------------------------------------------------------
-- View: dbo.VW_DataConform_AccountCodes
--------------------------------------------------------------------------------
-- 2024-04-08 Robert Chamberlain Create view to store distinct Account Codes required for each measure in Data Conform project to be used in reporting
--			  Starting with OSLR, Account Codes will be added to union as project proceeds with additional measures	
--------------------------------------------------------------------------------  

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

UNION ALL

SELECT 'OSLR' AS MeasureType,* FROM accounting.admin.accountingtreatmentcontrol_v6
WHERE (AccountDescription like '%OSLR%'
OR AccountDescription like '% LAE%Reserve%'
OR AccountDescription like '%Reserve% LAE%')
AND AccountDescription NOT LIKE 'ICP%'
AND AccountingTreatmentID not in(100009,100084)

UNION ALL

SELECT 'UEPR_DAC' AS MeasureType,* FROM accounting.at.accountingtreatmentcontrol
WHERE (AccountDescription like '%UEPR%'
OR AccountDescription like '%DAC%')
AND AccountDescription NOT LIKE 'ICP%'
and AccountDescription NOT LIKE '%MGA%'
and AccountDescription NOT LIKE '%CHANGE%'

UNION ALL

SELECT 'UEPR_DAC' AS MeasureType,* FROM accounting.admin.accountingtreatmentcontrol_v6
WHERE (AccountDescription like '%UEPR%'
OR AccountDescription like '%DAC%')
AND AccountDescription NOT LIKE 'ICP%'
and AccountDescription NOT LIKE '%MGA%'
and AccountDescription NOT LIKE '%CHANGE%'


)A

