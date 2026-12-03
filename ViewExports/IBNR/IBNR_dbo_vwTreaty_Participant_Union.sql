
CREATE VIEW dbo.vwTreaty_Participant_Union
AS
SELECT 
	treatylayerdesc collate database_default as CededPolicyNumber,
	REINSURERID_EDW collate database_default as ParticipantNameCode,
	REINSURERNAME collate database_default as ParticipantName,
	shareofwhole as ShareOfWholePct 
FROM  
	EDW_PREPROD.dbo.LOOKUP_DRAGON_TREATY_PARTICIPANTS
UNION
SELECT 
	PolicyNumber collate database_default as CededPolicyNumber, 
	ParticipantNameCode collate database_default as ParticipantNameCode,
	ParticipantName,(ShareOfWholePct /100.00000) as ShareOfWholePct
FROM 
	EDW_PREPROD.dbo.LOOKUP_PARTICIPATION 
where PolicyMasterNumber like 'RI%' and BrokerInsurer='INSURER'


