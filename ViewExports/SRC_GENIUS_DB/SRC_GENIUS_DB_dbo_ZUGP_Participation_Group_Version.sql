




CREATE VIEW dbo.ZUGP_Participation_Group_Version
AS
SELECT    
	GPGSGN AS [Participation Group No.], 
	GPGPMT AS [Major Participation Type], 
	[Major Participation Type Desc] = 
		case GPGPMT
		when '1' then 'Inward'
		when '2' then 'Reinsurance'
		when '3' then 'Customer Group'
		when '4' then 'RI on RI'
		else '!!Unknown Major Participation Type!!'
		end,
	GPGPSQ AS [Participation Group Seq], 
	GPGPSD AS [Part Group Start Date], 
	GPGPED AS [Part Group End Date], 
	GPGPMS AS [Part Group Maint Status], 
	GPMANU AS [Master Number], 
	GPMASE AS [Master Sequence], 
	GPGPEN AS [Part Group Endmt No.], 
	GPPCRD AS [Part Group Vers Create Date], 
	GPA676 AS [Lead/Follow], 
	GPA677 AS [Administer Premiums?], 
	GPA668 AS [Administer Claims?], 
	GPA671 AS [Product Polciy Documents?], 
	GPA678 AS [Report 100% Coinsurance?], 
	GPA679 AS [Clean  Cut/Run Off], 
	GPA680 AS [Incl Coins on Statemments?], 
	GPA681 AS [Part Group Flag 1], 
	GPA682 AS [Part Group Flag 2], 
	GPA683 AS [Part Group Flag 3], 
	GPA684 AS [Part Group Flag 4], 
	GPA685 AS [Part Group Flag 5], 
	GPA686 AS [Part Group Flag 6], 
	GPA687 AS [Part Group Flag 7], 
	GPA688 AS [Part Group Flag 8]
FROM         AWAC_Staging.dbo.ZUGPDF00_ParticipationGroupVers










