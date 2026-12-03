




CREATE VIEW dbo.ZURI_RI_Attachments
AS
SELECT     
	RIMANU AS [Master Number], 
	RIMASE AS [Master Sequence], 
	RIRIAQ AS [RI Attachment Sequence], 
	RIRIGN AS [RI Narrative Group], 
	RIRIF1 AS [RI FLag 1], 
	RIRIF2 AS [RI FLag 2], 
	RICLSQ AS [Calculation Sequence], 
	RIRKRS AS [Section Sequence], 
	RISDSQ AS [Section Detail Sequence],
	RICVSQ AS [Coverage Sequence], 
	RIRIMN AS [RI Master Number], 
	RIRIMS AS [RI Master Sequence], 
	RIRISS AS [RI Section Sequence], 
	RIRIEN AS [RI Attachment Endmt No.], 
	RIRICP AS [Cession Percentage], 
	RIRIDT AS [RI Attachment Start Date], 
	RIRIED AS [RI Attachment End Date], 
	RIRIMI AS [Manual Intervention Flag], 
	[Manual Intervention Flag Desc] = 
		case RIRIMI
		when 'Y' then 'Yes'
		when 'N' then 'No'
		when 'C' then 'Yes for Claims Only'
		when 'N' then 'Yes for Premium Only'
		else '!!Unknown Manual Intervention Flag!!'
		end,
	RIRIFC AS [RI Internal Master Flag], 
	[RI Internal Master  Desc] = 
		case RIRIFC
		when 'F' then 'FacPpn'
		when 'G' then 'FacNon-Ppn'
		when 'T' then 'Treaty Ppn'
		when 'U' then 'Non Treaty Ppn'
		when 'D' then 'Direct (Old Value)'
		when 'V' then 'PpnPrem,XLClaim'
		else '!!Unknown RI Internal Master !!'
		end,
	RIRICQ AS [Net of Calc Sequence], 
	RIRINS AS [Sequence Number]
FROM         AWAC_Staging.dbo.ZURIDF00_RIAttachment









