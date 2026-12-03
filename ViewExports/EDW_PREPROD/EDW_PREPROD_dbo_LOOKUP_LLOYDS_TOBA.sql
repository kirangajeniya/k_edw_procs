

CREATE VIEW [dbo].[LOOKUP_LLOYDS_TOBA]
AS

SELECT
b.Code collate Latin1_General_CI_AI as edw_broker_code,
b.Code as edw_broker_code_alt_coll,
b.[name] collate Latin1_General_CI_AI as edw_broker_name,
b.[Broker Group_Code] collate Latin1_General_CI_AI as broker_group_code,
b.[Broker Group_Name] collate Latin1_General_CI_AI as broker_group_name,
t.[name] collate Latin1_General_CI_AI as toba_broker_name,
t.[broker legal entity_name] collate Latin1_General_CI_AI as broker_legal_entity_name,
t.[aw legal entity_code] collate Latin1_General_CI_AI as aw_legal_entity_code,
t.[toba type_name] as toba_type_name,
t.[toba start date] as toba_start_date,
t.[toba end date] as toba_end_date,
t.[premium limit] as premium_limit,
t.comments as comments
FROM 
MDS.mdm.TOBA t inner join MDS.mdm.broker b on t.[broker legal entity_name]=b.[broker legal entity_name]
WHERE 
t.[ValidationStatus] = 'Validation Succeeded' and
b.[ValidationStatus] = 'Validation Succeeded'
