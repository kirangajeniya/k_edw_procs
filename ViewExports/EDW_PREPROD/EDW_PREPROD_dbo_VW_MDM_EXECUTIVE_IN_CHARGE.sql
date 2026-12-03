
CREATE VIEW [dbo].[VW_MDM_EXECUTIVE_IN_CHARGE]
AS 
SELECT --*--
 [Premium_Broker_Agent]COLLATE Latin1_General_CI_AI AS Premium_Broker_Agent,
 [Executive_in_charge] Executive_in_charge
FROM MDS.mdm.executive_in_charge
WHERE ValidationStatus = 'Validation Succeeded'

