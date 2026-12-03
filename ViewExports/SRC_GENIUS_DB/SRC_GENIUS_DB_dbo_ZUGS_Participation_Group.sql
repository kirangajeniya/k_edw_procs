




CREATE VIEW dbo.ZUGS_Participation_Group
AS
SELECT     
	GSGSGN AS [Participation Group No.], 
	GSGPMT AS [Major Participation Type], 
	[Major Participation Type Desc] = 
		case GSGPMT
		when '1' then 'Inward'
		when '2' then 'Reinsurance'
		when '3' then 'Customer Group'
		when '4' then 'RI on RI'
		else '!!Unknown Major Participation Type!!'
		end,
	GSNRGU AS [Narrative Group Code], 
	GSPRCO AS [Product Code], 
	GSKPSQ AS [Product Sequence], 
	GSKQGQ AS [Product Part Group Seq], 
	GSKQMT AS [Product Major Partpn Type], 
	[Product Major Partpn Type Desc] = 
		case GSKQMT
		when '1' then 'Inward'
		when '2' then 'Reinsurance'
		when '3' then 'Customer Group'
		when '4' then 'RI on RI'
		else '!!Unknown Major Participation Type!!'
		end,
	GSMANU AS [Master Number], 
	GSMASE AS [Master Sequence], 
	GSGSGC AS [Participation Group Code], 
	GSGSGT AS [Participation Group Title]

FROM         AWAC_Staging.dbo.ZUGSDF00_ParticipationGroup








